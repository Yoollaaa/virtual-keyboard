extends GutTest

var c: InputController

func before_each():
	c = InputController.new()

# Tangan buatan: pergelangan (0,0), pangkal tengah (0,1) -> ukuran tangan 1.0,
# ujung ibu jari (1,0). touches = {indeks_landmark: jarak_dari_ibu_jari}.
func _frame(touches: Dictionary = {}, valid := true) -> Dictionary:
	var pts: Array = []
	for i in 21:
		pts.append(Vector2(5, 5))
	pts[0] = Vector2(0, 0)
	pts[9] = Vector2(0, 1)
	pts[4] = Vector2(1, 0)
	for idx in touches:
		pts[idx] = Vector2(1.0 + touches[idx], 0)
	return {"frame_id": 0, "timestamp": 0.0, "library": "x",
		"valid_detection": valid, "handedness": "Right", "keypoints": pts}

func _connect_clean() -> void:
	c.process_frame(_frame(), 0.0)

func test_null_frame_is_safe():
	assert_eq(c.process_frame(null, 0.0), "")

func test_touch_triggers_tap():
	_connect_clean()
	assert_eq(c.process_frame(_frame({8: 0.05}), 0.1), "telunjuk_atas")
	assert_eq(c.text_logic.get_pending(), "d")

func test_holding_touch_does_not_repeat():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	assert_eq(c.process_frame(_frame({8: 0.05}), 0.2), "")
	assert_eq(c.text_logic.get_pending(), "d")

func test_release_and_touch_again_is_multitap():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	c.process_frame(_frame(), 0.2)
	c.process_frame(_frame({8: 0.05}), 0.3)
	assert_eq(c.text_logic.get_pending(), "e")

func test_nearest_zone_wins():
	_connect_clean()
	var r := c.process_frame(_frame({8: 0.05, 7: 0.10}), 0.1)
	assert_eq(r, "telunjuk_atas")

func test_threshold_differs_per_finger():
	_connect_clean()
	assert_eq(c.process_frame(_frame({8: 0.22}), 0.1), "")      # telunjuk 0.20
	assert_eq(c.process_frame(_frame({12: 0.22}), 0.2), "tengah_atas")  # tengah 0.25

func test_hysteresis_keeps_touch_between_thresholds():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	assert_eq(c.process_frame(_frame({8: 0.22}), 0.2), "")   # masih menyentuh
	c.process_frame(_frame({8: 0.40}), 0.3)                  # lepas
	c.process_frame(_frame({8: 0.05}), 0.4)                  # sentuh lagi
	assert_eq(c.text_logic.get_pending(), "e")

func test_first_frame_contact_is_ignored_until_release():
	assert_eq(c.process_frame(_frame({8: 0.05}), 0.0), "")
	assert_eq(c.text_logic.get_pending(), "")
	c.process_frame(_frame(), 0.1)
	assert_eq(c.process_frame(_frame({8: 0.05}), 0.2), "telunjuk_atas")

func test_command_zone_adds_space():
	_connect_clean()
	c.process_frame(_frame({20: 0.05}), 0.1)   # kelingking_atas = SPACE
	assert_eq(c.text_logic.get_text(), " ")

func test_invalid_frame_returns_empty_and_keeps_text():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	assert_eq(c.process_frame(_frame({8: 0.05}, false), 0.2), "")
	assert_eq(c.text_logic.get_pending(), "d")

func test_disconnect_cancels_pending():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	c.tick(5.0)    # data berhenti > stale_timeout
	assert_eq(c.text_logic.get_pending(), "")
	assert_eq(c.text_logic.get_text(), "")

func test_leftover_contact_after_recovery_is_ignored():
	_connect_clean()
	c.process_frame(_frame({8: 0.05}), 0.1)
	c.on_connection_closed()
	assert_eq(c.process_frame(_frame({8: 0.05}), 1.0), "")   # pulih, kontak tertinggal
	c.process_frame(_frame(), 1.1)                           # dilepas
	assert_eq(c.process_frame(_frame({8: 0.05}), 1.2), "telunjuk_atas")

func test_signal_emitted_on_tap():
	watch_signals(c)
	_connect_clean()
	c.process_frame(_frame({12: 0.05}), 0.1)
	assert_signal_emitted(c, "zone_tapped")
