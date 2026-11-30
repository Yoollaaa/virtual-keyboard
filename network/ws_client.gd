class_name WsClient
extends Node

signal connection_opened
signal connection_closed
signal message_received(text: String)

var url: String = "ws://127.0.0.1:8765"

var _peer := WebSocketPeer.new()
var _was_open: bool = false
var _active: bool = false

func connect_to_server(p_url: String = "") -> void:
	if p_url != "":
		url = p_url
	_peer = WebSocketPeer.new()
	_was_open = false
	_active = true
	var err: int = _peer.connect_to_url(url)
	if err != OK:
		push_warning("Gagal memulai koneksi ke " + url)

func is_open() -> bool:
	return _peer.get_ready_state() == WebSocketPeer.STATE_OPEN

func send_text(text: String) -> void:
	if is_open():
		_peer.send_text(text)

func _process(_delta: float) -> void:
	if not _active:
		return
	_peer.poll()
	var state: int = _peer.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			connection_opened.emit()
		while _peer.get_available_packet_count() > 0:
			var text: String = _peer.get_packet().get_string_from_utf8()
			message_received.emit(text)
	elif state == WebSocketPeer.STATE_CLOSED:
		if _was_open:
			_was_open = false
			connection_closed.emit()
