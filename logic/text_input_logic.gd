class_name TextInputLogic
extends RefCounted

enum Mode { FREE, TEST }

var mode: Mode = Mode.FREE
var timeout_duration: float = 1.0   # detik, bisa diubah (rentang 1-2 detik)

var _buffer: String = ""            # teks yang sudah dikonfirmasi
var _pending: String = ""           # karakter sementara
var _pending_label: String = ""     # zona yang sedang dipilih, mis. "abc"
var _tap_count: int = 0
var _last_tap_time: float = 0.0

func get_text() -> String:
	return _buffer

func get_pending() -> String:
	return _pending

## Teks yang ditampilkan ke pengguna: terkonfirmasi + sementara.
func get_display_text() -> String:
	return _buffer + _pending

## Dipanggil saat ibu jari mulai menyentuh sebuah zona.
## label = hasil ZoneMap.get_label(), now = waktu dalam detik.
func tap(label: String, now: float) -> void:
	tick(now)
	match label:
		"SPACE":
			_confirm_pending()
			_buffer += " "
		"ENTER":
			if mode == Mode.FREE:
				_confirm_pending()
				_buffer += "\n"
		"DELETE":
			if _pending != "":
				_clear_pending()
			elif _buffer.length() > 0:
				_buffer = _buffer.substr(0, _buffer.length() - 1)
		"CLEAR":
			_clear_pending()
			_buffer = ""
		_:
			if ZoneMap.is_letter_group(label):
				_tap_letter(label, now)

## Dipanggil berkala (atau saat tap) untuk memeriksa timeout.
func tick(now: float) -> void:
	if _pending != "" and now - _last_tap_time > timeout_duration:
		_confirm_pending()

## Membatalkan karakter sementara (mis. saat koneksi atau tracking hilang).
func cancel_pending() -> void:
	_clear_pending()

func reset() -> void:
	_buffer = ""
	_clear_pending()

func _tap_letter(label: String, now: float) -> void:
	if _pending != "" and _pending_label == label:
		_tap_count += 1
	else:
		_confirm_pending()
		_pending_label = label
		_tap_count = 1
	_pending = label[(_tap_count - 1) % label.length()]
	_last_tap_time = now

func _confirm_pending() -> void:
	if _pending != "":
		_buffer += _pending
	_clear_pending()

func _clear_pending() -> void:
	_pending = ""
	_pending_label = ""
	_tap_count = 0
	
func finalize() -> void:
	_confirm_pending()
