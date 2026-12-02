class_name SessionLogic
extends RefCounted

signal state_changed(new_state: int)
signal session_finished

enum Mode { FREE, TEST }
enum State { IDLE, READY, RUNNING, INTERRUPTED, FINISHED }

const DEFAULT_DURATION := 60.0
# Contoh sementara: ganti dengan daftar kalimat dari rancangan Aila.
# Huruf kecil, tanpa angka dan tanda baca.
const PHRASES := [
	"selamat pagi",
	"terima kasih banyak",
	"saya sedang belajar",
	"kita makan siang",
]

var duration: float = DEFAULT_DURATION
var mode: int = Mode.FREE
var state: int = State.IDLE
var reference_text: String = ""
var phrase_index: int = 0
var was_interrupted: bool = false
var interruption_count: int = 0
var keystroke_count: int = 0

var _elapsed_before: float = 0.0
var _segment_start: float = 0.0
var _first_input: float = -1.0
var _last_input: float = -1.0

## Menyiapkan sesi baru. Mode tes memilih kalimat acuan dari daftar (berputar).
func begin(p_mode: int, p_phrase_index: int = 0) -> void:
	mode = p_mode
	was_interrupted = false
	interruption_count = 0
	keystroke_count = 0
	_elapsed_before = 0.0
	_segment_start = 0.0
	_first_input = -1.0
	_last_input = -1.0
	if mode == Mode.TEST:
		phrase_index = posmod(p_phrase_index, PHRASES.size())
		var p: String = PHRASES[phrase_index]
		reference_text = p
	else:
		reference_text = ""
	_set_state(State.READY)

## Dipanggil setiap ketukan karakter. Ketukan pertama memulai timer.
func note_input(now: float) -> void:
	if state == State.READY:
		_first_input = now
		_segment_start = now
		_set_state(State.RUNNING)
	if state == State.RUNNING:
		_last_input = now
		keystroke_count += 1

## Waktu yang sudah berjalan (detik), tidak termasuk saat timer berhenti.
func elapsed(now: float) -> float:
	if state == State.RUNNING:
		return _elapsed_before + maxf(0.0, now - _segment_start)
	return _elapsed_before

## Sisa waktu (detik). -1.0 pada mode bebas (tanpa timer).
func remaining(now: float) -> float:
	if mode != Mode.TEST:
		return -1.0
	if state == State.READY or state == State.IDLE:
		return duration
	return maxf(0.0, duration - elapsed(now))

## Dipanggil berkala. Mengakhiri sesi tes otomatis saat waktu habis.
func update(now: float) -> void:
	if state == State.RUNNING and mode == Mode.TEST and elapsed(now) >= duration:
		_elapsed_before = duration
		_set_state(State.FINISHED)
		session_finished.emit()

## Pelacakan hilang: timer berhenti dan sesi ditandai terganggu (mode tes saja).
func interrupt(now: float) -> void:
	if mode != Mode.TEST or state != State.RUNNING:
		return
	_elapsed_before += maxf(0.0, now - _segment_start)
	was_interrupted = true
	interruption_count += 1
	_set_state(State.INTERRUPTED)

## Pelacakan pulih: timer dilanjutkan.
func resume(now: float) -> void:
	if state != State.INTERRUPTED:
		return
	_segment_start = now
	_set_state(State.RUNNING)

## Mengakhiri sesi secara manual.
func finish(now: float) -> void:
	if state == State.FINISHED or state == State.IDLE:
		return
	if state == State.RUNNING:
		_elapsed_before += maxf(0.0, now - _segment_start)
	_set_state(State.FINISHED)
	session_finished.emit()

## Ringkasan sesi untuk perhitungan metrik dan pencatatan.
func build_summary(typed_text: String) -> Dictionary:
	var active: float = 0.0
	if _first_input >= 0.0 and _last_input > _first_input:
		active = _last_input - _first_input
	var mode_name: String = "TEST" if mode == Mode.TEST else "FREE"
	return {
		"mode": mode_name,
		"reference_text": reference_text,
		"typed_text": typed_text,
		"timer_seconds": _elapsed_before,
		"active_seconds": active,
		"interrupted": was_interrupted,
		"interruption_count": interruption_count,
		"keystrokes": keystroke_count,
	}

func _set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(new_state)
