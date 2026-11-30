class_name ConnectionMonitor
extends RefCounted

signal disconnected
signal recovered
signal failed

enum State { DISCONNECTED, CONNECTED, FAILED }

var stale_timeout: float = 1.0   # detik tanpa data valid -> dianggap terputus
var max_retries: int = 3
var initial_delay: float = 1.0   # jeda awal percobaan ulang (detik)

var _state: State = State.DISCONNECTED
var _last_data_time: float = 0.0
var _retry_count: int = 0
var _must_release: bool = false

func get_state() -> State:
	return _state

func get_retry_count() -> int:
	return _retry_count

func is_input_allowed() -> bool:
	return _state == State.CONNECTED

func has_error() -> bool:
	return _state == State.FAILED

func get_status_text() -> String:
	match _state:
		State.CONNECTED:
			return "Terhubung"
		State.DISCONNECTED:
			return "Terputus, mencoba menyambung ulang"
		_:
			return "Koneksi gagal setelah %d percobaan" % max_retries

## Dipanggil setiap pesan diterima. Hanya data valid yang dianggap hidup.
func on_data(now: float, valid: bool) -> void:
	if not valid:
		return
	_last_data_time = now
	if _state != State.CONNECTED:
		_state = State.CONNECTED
		_retry_count = 0
		_must_release = true   # kontak yang masih terbaca harus dilepas dulu
		recovered.emit()

## Dipanggil saat koneksi WebSocket ditutup.
func on_closed() -> void:
	if _state == State.CONNECTED:
		_go_disconnected()

## Dipanggil berkala untuk memeriksa apakah data berhenti datang.
func tick(now: float) -> void:
	if _state == State.CONNECTED and now - _last_data_time > stale_timeout:
		_go_disconnected()

## Dipanggil setiap satu percobaan sambung ulang gagal.
func register_failed_attempt() -> void:
	if _state != State.DISCONNECTED:
		return
	_retry_count += 1
	if _retry_count >= max_retries:
		_state = State.FAILED
		failed.emit()

## Jeda sebelum percobaan ke-(attempt_index + 1): 1, 2, 4, ... detik.
func backoff_delay(attempt_index: int) -> float:
	return initial_delay * pow(2.0, attempt_index)

func next_retry_delay() -> float:
	return backoff_delay(_retry_count)

## Menyaring status sentuhan: mengabaikan sentuhan saat terputus, dan
## setelah pulih, menunggu ibu jari dilepas dulu sebelum sentuhan dihitung.
func filter_touch(touching: bool) -> bool:
	if _state != State.CONNECTED:
		return false
	if _must_release:
		if not touching:
			_must_release = false
		return false
	return touching

func _go_disconnected() -> void:
	_state = State.DISCONNECTED
	_retry_count = 0
	disconnected.emit()
