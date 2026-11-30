extends Control

var client: WsClient
var controller: InputController
var text_label: Label
var status_label: Label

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

	controller = InputController.new()
	controller.zone_tapped.connect(_on_zone_tapped)

	client = WsClient.new()
	add_child(client)
	client.message_received.connect(_on_message)
	client.connection_closed.connect(_on_closed)
	client.connect_to_server("ws://127.0.0.1:8765")

func _process(_delta: float) -> void:
	var now: float = _now()
	controller.tick(now)
	text_label.text = controller.text_logic.get_display_text() + "|"
	status_label.text = controller.monitor.get_status_text()

func _on_message(text: String) -> void:
	var frame: Variant = LandmarkParser.parse(text)
	controller.process_frame(frame, _now())

func _on_closed() -> void:
	controller.on_connection_closed()

func _on_zone_tapped(zone_id: String, label: String) -> void:
	print("Ketuk: ", zone_id, " -> ", label)
