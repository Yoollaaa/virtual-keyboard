extends GutTest

var m: ConnectionMonitor

func before_each():
	m = ConnectionMonitor.new()

# Membuat kondisi "sudah terhubung dan tidak ada kontak"
func _connect_clean(now: float) -> void:
	m.on_data(now, true)
	m.filter_touch(false)

# 6a. Terputus
func test_initial_state_is_disconnected():
	assert_eq(m.get_state(), ConnectionMonitor.State.DISCONNECTED)

func test_valid_data_connects():
	m.on_data(0.0, true)
	assert_eq(m.get_state(), ConnectionMonitor.State.CONNECTED)

func test_stale_timeout_disconnects():
	m.on_data(0.0, true)
	m.tick(0.5)
	assert_eq(m.get_state(), ConnectionMonitor.State.CONNECTED)
	m.tick(1.5)
	assert_eq(m.get_state(), ConnectionMonitor.State.DISCONNECTED)

func test_exactly_at_timeout_still_connected():
	m.on_data(0.0, true)
	m.tick(1.0)
	assert_eq(m.get_state(), ConnectionMonitor.State.CONNECTED)

func test_closed_connection_disconnects():
	m.on_data(0.0, true)
	m.on_closed()
	assert_eq(m.get_state(), ConnectionMonitor.State.DISCONNECTED)

func test_invalid_data_does_not_keep_alive():
	m.on_data(0.0, true)
	m.on_data(1.0, false)
	m.tick(1.5)
	assert_eq(m.get_state(), ConnectionMonitor.State.DISCONNECTED)

func test_disconnected_signal_emitted():
	watch_signals(m)
	m.on_data(0.0, true)
	m.tick(2.0)
	assert_signal_emitted(m, "disconnected")

# 6b. Masukan diabaikan saat terputus
func test_input_ignored_when_disconnected():
	var t := TextInputLogic.new()
	m.disconnected.connect(t.cancel_pending)
	_connect_clean(0.0)
	t.tap("abc", 0.1)
	t.tap("def", 0.2)     # buffer "a", sementara "d"
	m.tick(2.0)           # terputus -> karakter sementara dibatalkan
	if m.is_input_allowed():
		t.tap("ghi", 2.1)
	assert_false(m.filter_touch(true))
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "")

# 6c. Percobaan ulang (backoff naik)
func test_backoff_sequence_rises():
	assert_eq(m.backoff_delay(0), 1.0)
	assert_eq(m.backoff_delay(1), 2.0)
	assert_eq(m.backoff_delay(2), 4.0)

func test_next_retry_delay_follows_attempts():
	m.on_data(0.0, true)
	m.on_closed()
	assert_eq(m.next_retry_delay(), 1.0)
	m.register_failed_attempt()
	assert_eq(m.next_retry_delay(), 2.0)

# 6d. Gagal total
func test_two_failures_still_disconnected():
	m.on_data(0.0, true)
	m.on_closed()
	m.register_failed_attempt()
	m.register_failed_attempt()
	assert_eq(m.get_state(), ConnectionMonitor.State.DISCONNECTED)
	assert_false(m.has_error())

func test_three_failures_set_failed_and_error():
	watch_signals(m)
	m.on_data(0.0, true)
	m.on_closed()
	for i in 3:
		m.register_failed_attempt()
	assert_eq(m.get_state(), ConnectionMonitor.State.FAILED)
	assert_true(m.has_error())
	assert_string_contains(m.get_status_text(), "gagal")
	assert_signal_emitted(m, "failed")

# 6e. Pemulihan
func test_recovery_after_valid_data():
	m.on_data(0.0, true)
	m.on_closed()
	m.register_failed_attempt()
	m.on_data(5.0, true)
	assert_eq(m.get_state(), ConnectionMonitor.State.CONNECTED)
	assert_true(m.is_input_allowed())
	assert_eq(m.get_retry_count(), 0)

func test_recovery_from_failed_state():
	m.on_data(0.0, true)
	m.on_closed()
	for i in 3:
		m.register_failed_attempt()
	m.on_data(9.0, true)
	assert_true(m.is_input_allowed())
	assert_false(m.has_error())

# 6f. Kontak tertinggal setelah pulih
func test_leftover_contact_ignored_until_released():
	_connect_clean(0.0)
	m.on_closed()
	m.on_data(5.0, true)               # pulih
	assert_false(m.filter_touch(true)) # masih menempel -> diabaikan
	assert_false(m.filter_touch(true))
	assert_false(m.filter_touch(false)) # dilepas
	assert_true(m.filter_touch(true))   # sentuhan baru dihitung

func test_normal_touch_passes_when_connected():
	_connect_clean(0.0)
	assert_true(m.filter_touch(true))
	assert_false(m.filter_touch(false))
