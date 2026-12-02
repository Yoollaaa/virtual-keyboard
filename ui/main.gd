extends Control
const SESSIONS_FILE := "user://sessions.csv"

var client: WsClient
var controller: InputController
var session: SessionLogic

var reference_label: Label
var text_label: Label
var timer_label: Label
var status_label: Label
var result_label: Label
var debug_label: Label

var _last_frame: Variant = null
var _frame_count: int = 0
var _phrase_counter: int = 0
var _session_counter: int = 0

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _make_label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	add_child(l)
	return l

func _make_button(caption: String, pos: Vector2, handler: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = Vector2(140, 36)
	b.pressed.connect(handler)
	add_child(b)
	return b

func _ready() -> void:
	_make_button("Mode Bebas", Vector2(20, 10), _on_free_pressed)
	_make_button("Mode Tes", Vector2(170, 10), _on_test_pressed)
	_make_button("Selesai", Vector2(320, 10), _on_finish_pressed)
	_make_button("Debug", Vector2(470, 10), _on_debug_pressed)

	reference_label = _make_label(Vector2(20, 60), 24)
	text_label = _make_label(Vector2(20, 105), 32)
	timer_label = _make_label(Vector2(20, 165), 20)
	status_label = _make_label(Vector2(20, 195), 18)
	result_label = _make_label(Vector2(20, 225), 20)
	debug_label = _make_label(Vector2(20, 330), 16)

	controller = InputController.new()
	controller.zone_tapped.connect(_on_zone_tapped)
	controller.monitor.disconnected.connect(_on_tracking_lost)
	controller.monitor.recovered.connect(_on_tracking_back)

	session = SessionLogic.new()
	session.session_finished.connect(_on_session_finished)
	_start_session(SessionLogic.Mode.FREE)
	print("File sesi: ", ProjectSettings.globalize_path(SESSIONS_FILE))

	client = WsClient.new()
	add_child(client)
	client.message_received.connect(_on_message)
	client.connection_closed.connect(_on_closed)
	client.connect_to_server("ws://127.0.0.1:8765")

func _start_session(p_mode: int) -> void:
	controller.text_logic.reset()
	if p_mode == SessionLogic.Mode.TEST:
		controller.text_logic.mode = TextInputLogic.Mode.TEST
	else:
		controller.text_logic.mode = TextInputLogic.Mode.FREE
	controller.input_enabled = true
	session.begin(p_mode, _phrase_counter)
	if p_mode == SessionLogic.Mode.TEST:
		_phrase_counter += 1
	result_label.text = ""

func _process(_delta: float) -> void:
	var now: float = _now()
	controller.tick(now)
	session.update(now)
	if session.mode == SessionLogic.Mode.TEST:
		reference_label.text = "Ketik: " + session.reference_text
	else:
		reference_label.text = "Mode Bebas: ketik apa saja"
	text_label.text = controller.text_logic.get_display_text() + "|"
	timer_label.text = _timer_text(now)
	status_label.text = controller.monitor.get_status_text()
	if debug_label.visible:
		debug_label.text = _debug_text()

func _timer_text(now: float) -> String:
	if session.mode != SessionLogic.Mode.TEST:
		if session.state == SessionLogic.State.FINISHED:
			return "Sesi bebas selesai"
		return "Mode Bebas: tekan Selesai untuk mengakhiri"
	match session.state:
		SessionLogic.State.READY:
			return "Waktu: %.0f detik (mulai saat ketukan pertama)" % session.duration
		SessionLogic.State.RUNNING:
			return "Sisa waktu: %.1f detik" % session.remaining(now)
		SessionLogic.State.INTERRUPTED:
			return "TERGANGGU: pelacakan hilang, timer berhenti (sisa %.1f detik)" % session.remaining(now)
		SessionLogic.State.FINISHED:
			return "Waktu habis"
	return ""

func _on_message(text: String) -> void:
	var frame: Variant = LandmarkParser.parse(text)
	_last_frame = frame
	_frame_count += 1
	controller.process_frame(frame, _now())

func _on_closed() -> void:
	controller.on_connection_closed()

func _on_zone_tapped(zone_id: String, label: String) -> void:
	print("Ketuk: ", zone_id, " -> ", label)
	session.note_input(_now())

func _on_tracking_lost() -> void:
	# Kehilangan terdeteksi setelah stale_timeout, jadi mundurkan waktu henti.
	session.interrupt(_now() - controller.monitor.stale_timeout)

func _on_tracking_back() -> void:
	session.resume(_now())

func _on_session_finished() -> void:
	controller.input_enabled = false
	controller.text_logic.finalize()
	_session_counter += 1
	var summary: Dictionary = session.build_summary(controller.text_logic.get_text())
	var session_id: String = "%d-%d" % [int(Time.get_unix_time_from_system()), _session_counter]
	var record: Dictionary = SessionRecord.build(summary, session_id, Time.get_datetime_string_from_system())
	var saved: bool = SessionStore.append_csv(SESSIONS_FILE, record)
	var sent: bool = false
	if record["mode"] == "TEST" and client.is_open():
		client.send_text(SessionRecord.server_message(record))
		sent = true
	result_label.text = _result_text(record, saved, sent)
	print(record)

func _result_text(record: Dictionary, saved: bool, sent: bool) -> String:
	var t: String = "SESI SELESAI (%s)\nhasil ketikan: \"%s\"" % [record["mode"], record["typed_text"]]
	if record["mode"] == "TEST":
		t += "\nacuan: \"%s\"" % record["reference_text"]
		t += "\nWPM: %.1f | TER: %.1f%%" % [record["wpm"], record["ter_percent"]]
	else:
		t += "\nWPM: %.1f" % record["wpm"]
	t += " | ketukan: %d" % record["keystrokes"]
	if record["interrupted"]:
		t += "\n(ditandai TERGANGGU: %d kali)" % record["interruption_count"]
	t += "\ndisimpan ke file: " + ("ya" if saved else "GAGAL")
	if record["mode"] == "TEST":
		t += " | dikirim ke server: " + ("ya" if sent else "tidak (server tidak terhubung)")
	return t

func _on_free_pressed() -> void:
	_start_session(SessionLogic.Mode.FREE)

func _on_test_pressed() -> void:
	_start_session(SessionLogic.Mode.TEST)

func _on_finish_pressed() -> void:
	session.finish(_now())

func _on_debug_pressed() -> void:
	debug_label.visible = not debug_label.visible

func _debug_text() -> String:
	if _last_frame == null:
		return "Belum ada frame valid dari server"
	var frame: Dictionary = _last_frame
	var size: Vector2 = frame["image_size"]
	var head: String = "Frame ke-%d | citra %dx%d\n" % [_frame_count, int(size.x), int(size.y)]
	if not frame["valid_detection"]:
		return head + "TANGAN TIDAK TERDETEKSI"
	var pts: Array = frame["keypoints"]
	var rows: Array = []
	for zone_id in ZoneMap.all_zone_ids():
		var seg: Array = ZoneMap.get_segment(zone_id)
		var d: float = CollisionDetector.normalized_distance_to_segment(pts, seg[0], seg[1])
		rows.append([d, str(zone_id)])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	var text: String = head + "ukuran tangan %d px\n" % int(CollisionDetector.hand_size(pts))
	for i in 5:
		var r: Array = rows[i]
		var finger: String = str(r[1]).split("_")[0]
		var th: float = controller.enter_thresholds.get(finger, 0.2)
		var mark: String = "  <-- MENYENTUH" if r[0] >= 0.0 and r[0] < th else ""
		text += str(r[1]).rpad(20) + " %.3f%s\n" % [r[0], mark]
	return text
