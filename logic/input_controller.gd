class_name InputController
extends RefCounted

signal zone_tapped(zone_id: String, label: String)

var text_logic: TextInputLogic
var monitor: ConnectionMonitor

# Ambang masuk per jari (rasio terhadap ukuran tangan). Nilai sementara.
var enter_thresholds: Dictionary = CollisionDetector.DEFAULT_THRESHOLDS.duplicate()
# Ambang lepas = ambang masuk x faktor ini (hysteresis).
var exit_factor: float = 1.3

var _touch_state: Dictionary = {}   # zone_id -> bool
var _current_zone: String = ""

func _init(p_text_logic: TextInputLogic = null, p_monitor: ConnectionMonitor = null) -> void:
	text_logic = p_text_logic if p_text_logic != null else TextInputLogic.new()
	monitor = p_monitor if p_monitor != null else ConnectionMonitor.new()
	monitor.disconnected.connect(_on_disconnected)

## Memproses satu frame hasil LandmarkParser.parse() (Dictionary atau null).
## now = waktu lokal dalam detik. Mengembalikan ID zona yang baru diketuk, atau "".
func process_frame(frame: Variant, now: float) -> String:
	if frame == null:
		tick(now)
		return ""

	var points: Array = frame["keypoints"]
	var usable: bool = frame["valid_detection"] and points.size() == 21
	monitor.on_data(now, usable)
	tick(now)

	if not usable:
		_reset_touch()
		return ""

	var best_zone := ""
	var best_dist := INF
	for zone_id in ZoneMap.all_zone_ids():
		var idx := ZoneMap.get_landmark_index(zone_id)
		var dist := CollisionDetector.normalized_distance(points, idx)
		var finger: String = str(zone_id).split("_")[0]
		var enter_th: float = enter_thresholds.get(finger, 0.2)
		var was: bool = _touch_state.get(zone_id, false)
		var is_on := CollisionDetector.update_touch(was, dist, enter_th, enter_th * exit_factor)
		_touch_state[zone_id] = is_on
		if is_on and dist < best_dist:
			best_dist = dist
			best_zone = zone_id

	# Satu kali per frame: menyaring sentuhan saat terputus / kontak tertinggal.
	if not monitor.filter_touch(best_zone != ""):
		best_zone = ""

	var tapped := ""
	if best_zone != "" and best_zone != _current_zone:
		var label: String = ZoneMap.get_label(best_zone)
		text_logic.tap(label, now)
		zone_tapped.emit(best_zone, label)
		tapped = best_zone
	_current_zone = best_zone
	return tapped

## Dipanggil berkala (mis. dari _process) agar timeout tetap diperiksa
## walaupun tidak ada frame yang masuk.
func tick(now: float) -> void:
	monitor.tick(now)
	text_logic.tick(now)

func on_connection_closed() -> void:
	monitor.on_closed()

func _on_disconnected() -> void:
	text_logic.cancel_pending()
	_reset_touch()

func _reset_touch() -> void:
	_touch_state.clear()
	_current_zone = ""
