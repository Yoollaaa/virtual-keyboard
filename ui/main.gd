extends Control

var client: WsClient
var controller: InputController
var text_label: Label
var status_label: Label
var debug_label: Label
var _last_frame: Variant = null
var _frame_count: int = 0

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _ready() -> void:
	text_label = Label.new()
	text_label.position = Vector2(20, 20)
	text_label.add_theme_font_size_override("font_size", 32)
	add_child(text_label)

	status_label = Label.new()
	status_label.position = Vector2(20, 100)
	add_child(status_label)

	debug_label = Label.new()
	debug_label.position = Vector2(20, 160)
	debug_label.add_theme_font_size_override("font_size", 20)
	add_child(debug_label)

	controller = InputController.new()
	controller.zone_tapped.connect(_on_zone_tapped)

	client = WsClient.new()
	add_child(client)
	client.message_received.connect(_on_message)
	client.connection_closed.connect(_on_closed)
	client.connect_to_server("ws://127.0.0.1:8765")

func _process(_delta: float) -> void:
	controller.tick(_now())
	text_label.text = controller.text_logic.get_display_text() + "|"
	status_label.text = controller.monitor.get_status_text()
	debug_label.text = _debug_text()

func _on_message(text: String) -> void:
	var frame: Variant = LandmarkParser.parse(text)
	_last_frame = frame
	_frame_count += 1
	controller.process_frame(frame, _now())

func _on_closed() -> void:
	controller.on_connection_closed()

func _on_zone_tapped(zone_id: String, label: String) -> void:
	print("Ketuk: ", zone_id, " -> ", label)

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
	for r in rows:
		var finger: String = str(r[1]).split("_")[0]
		var th: float = controller.enter_thresholds.get(finger, 0.2)
		var mark: String = "  <-- MENYENTUH" if r[0] >= 0.0 and r[0] < th else ""
		text += str(r[1]).rpad(20) + " %.3f%s\n" % [r[0], mark]
	return text
