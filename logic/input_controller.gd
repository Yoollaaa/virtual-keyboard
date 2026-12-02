class_name InputController
extends RefCounted

signal zone_tapped(zone_id: String, label: String)

var text_logic: TextInputLogic
var monitor: ConnectionMonitor

# Ambang masuk per jari (rasio terhadap ukuran tangan). Nilai sementara.
var enter_thresholds: Dictionary = CollisionDetector.DEFAULT_THRESHOLDS.duplicate()
# Ambang lepas = ambang masuk x faktor ini (hysteresis).
var exit_factor: float = 1.3
# Zona terdekat harus sama selama sekian frame berturut-turut sebelum diketuk.
var confirm_frames: int = 3
# Zona lain baru boleh mengambil alih kandidat jika lebih dekat minimal sekian.
var switch_margin: float = 0.03
var input_enabled: bool = true

var _touch_state: Dictionary = {}
var _candidate_zone: String = ""
var _candidate_frames: int = 0
var _fired: bool = false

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
	var dists: Dictionary = {}
	for zone_id in ZoneMap.all_zone_ids():
		var seg: Array = ZoneMap.get_segment(zone_id)
		var dist: float = -1.0
		if seg.size() == 2:
			dist = CollisionDetector.normalized_distance_to_segment(points, seg[0], seg[1])
		dists[zone_id] = dist
		var finger: String = str(zone_id).split("_")[0]
		var enter_th: float = enter_thresholds.get(finger, 0.2)
		var was: bool = _touch_state.get(zone_id, false)
		var is_on := CollisionDetector.update_touch(was, dist, enter_th, enter_th * exit_factor)
		_touch_state[zone_id] = is_on
		if is_on and dist < best_dist:
			best_dist = dist
			best_zone = zone_id

	# Kandidat yang sedang berjalan dipertahankan kecuali pesaing jelas lebih dekat.
	if best_zone != "" and _candidate_zone != "" and best_zone != _candidate_zone and not _fired:
		if _touch_state.get(_candidate_zone, false):
			var cand_dist: float = dists.get(_candidate_zone, -1.0)
			if cand_dist >= 0.0 and cand_dist - best_dist < switch_margin:
				best_zone = _candidate_zone

	# Satu kali per frame: menyaring sentuhan saat terputus / kontak tertinggal.
	if not monitor.filter_touch(best_zone != ""):
		best_zone = ""

	var tapped := ""
	if best_zone == "":
		# Ibu jari lepas: siap untuk ketukan berikutnya.
		_candidate_zone = ""
		_candidate_frames = 0
		_fired = false
	elif not _fired:
		if best_zone == _candidate_zone:
			_candidate_frames += 1
		else:
			_candidate_zone = best_zone
			_candidate_frames = 1
		if _candidate_frames >= confirm_frames:
			var label: String = ZoneMap.get_label(best_zone)
			if input_enabled:
				text_logic.tap(label, now)
				zone_tapped.emit(best_zone, label)
			tapped = best_zone
			_fired = true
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
	_candidate_zone = ""
	_candidate_frames = 0
	_fired = false
