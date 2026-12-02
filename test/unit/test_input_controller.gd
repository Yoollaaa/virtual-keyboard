extends GutTest

const FAR := Vector2(50, 50)
const FINGER_BASE := {"telunjuk": 5, "tengah": 9, "manis": 13, "kelingking": 17}
const FINGER_X := {"telunjuk": -3.0, "tengah": 0.0, "manis": 3.0, "kelingking": 6.0}
const J_MID := {"atas": 2.5, "tengah": 1.5, "bawah": 0.5}

var c: InputController

func before_each():
	c = InputController.new()
	c.confirm_frames = 1

# Tangan buatan: pergelangan (0,0), pangkal jari tengah (0,1) -> ukuran tangan 1.0.
# Tiap jari berdiri pada x tersendiri, landmark berjarak 'spacing' ke arah y.
func _hand(thumb: Vector2, spacing: float = 2.0, valid: bool = true) -> Dictionary:
	var pts: Array = []
	for i in 21:
		pts.append(Vector2(20, 20))
	pts[0] = Vector2(0, 0)
	for f in FINGER_BASE:
		for j in 4:
			pts[FINGER_BASE[f] + j] = Vector2(FINGER_X[f], 1.0 + spacing * j)
	pts[4] = thumb
	return {"frame_id": 0, "timestamp": 0.0, "library": "x",
		"valid_detection": valid, "handedness": "Right", "keypoints": pts}

# Ibu jari tepat 'dist' (satuan ukuran tangan) di sebelah titik tengah ruas zona.
func _touch(zone_id: String, dist: float = 0.05, valid: bool = true) -> Dictionary:
	var parts := zone_id.split("_")
	var mid := Vector2(FINGER_X[parts[0]], 1.0 + 2.0 * J_MID[parts[1]])
	return _hand(mid + Vector2(dist, 0.0), 2.0, valid)

func _connect_clean() -> void:
	c.process_frame(_hand(FAR), 0.0)

func test_null_frame_is_safe():
	assert_eq(c.process_frame(null, 0.0), "")

func test_every_zone_can_be_touched_at_segment_midpoint():
	for z in ZoneMap.all_zone_ids():
		var cc := InputController.new()
		cc.confirm_frames = 1
		cc.process_frame(_hand(FAR), 0.0)
		assert_eq(cc.process_frame(_touch(z, 0.03), 0.1), z, "zona " + str(z))

func test_touch_triggers_tap():
	_connect_clean()
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.1), "telunjuk_atas")
	assert_eq(c.text_logic.get_pending(), "d")

func test_holding_touch_does_not_repeat():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.2), "")
	assert_eq(c.text_logic.get_pending(), "d")

func test_release_and_touch_again_is_multitap():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	c.process_frame(_hand(FAR), 0.2)
	c.process_frame(_touch("telunjuk_atas"), 0.3)
	assert_eq(c.text_logic.get_pending(), "e")

func test_threshold_differs_per_finger():
	c.enter_thresholds = {"telunjuk": 0.20, "tengah": 0.25, "manis": 0.25, "kelingking": 0.25}
	_connect_clean()
	assert_eq(c.process_frame(_touch("telunjuk_atas", 0.22), 0.1), "")
	assert_eq(c.process_frame(_touch("tengah_atas", 0.22), 0.2), "tengah_atas")

func test_hysteresis_keeps_touch_between_thresholds():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas", 0.05), 0.1)
	assert_eq(c.process_frame(_touch("telunjuk_atas", 0.18), 0.2), "")
	c.process_frame(_touch("telunjuk_atas", 0.40), 0.3)
	c.process_frame(_touch("telunjuk_atas", 0.05), 0.4)
	assert_eq(c.text_logic.get_pending(), "e")

func test_first_frame_contact_is_ignored_until_release():
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.0), "")
	assert_eq(c.text_logic.get_pending(), "")
	c.process_frame(_hand(FAR), 0.1)
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.2), "telunjuk_atas")

func test_command_zone_adds_space():
	_connect_clean()
	c.process_frame(_touch("kelingking_atas"), 0.1)
	assert_eq(c.text_logic.get_text(), " ")

func test_invalid_frame_returns_empty_and_keeps_pending():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	assert_eq(c.process_frame(_touch("telunjuk_atas", 0.05, false), 0.2), "")
	assert_eq(c.text_logic.get_pending(), "d")

func test_disconnect_cancels_pending():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	c.tick(5.0)
	assert_eq(c.text_logic.get_pending(), "")
	assert_eq(c.text_logic.get_text(), "")

func test_leftover_contact_after_recovery_is_ignored():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	c.on_connection_closed()
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 1.0), "")
	c.process_frame(_hand(FAR), 1.1)
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 1.2), "telunjuk_atas")

func test_signal_emitted_on_tap():
	watch_signals(c)
	_connect_clean()
	c.process_frame(_touch("tengah_atas"), 0.1)
	assert_signal_emitted(c, "zone_tapped")

func test_confirm_frames_requires_stable_zone():
	c.confirm_frames = 3
	_connect_clean()
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.1), "")
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.2), "")
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.3), "telunjuk_atas")

func test_flickering_zone_does_not_fire():
	c.confirm_frames = 3
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	c.process_frame(_touch("telunjuk_tengah"), 0.2)
	c.process_frame(_touch("telunjuk_atas"), 0.3)
	assert_eq(c.text_logic.get_pending(), "")

func test_brief_touch_shorter_than_confirm_is_ignored():
	c.confirm_frames = 3
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	c.process_frame(_hand(FAR), 0.2)
	c.process_frame(_touch("telunjuk_atas"), 0.3)
	assert_eq(c.text_logic.get_pending(), "")

func test_switching_zone_while_holding_does_not_fire_again():
	_connect_clean()
	c.process_frame(_touch("telunjuk_atas"), 0.1)
	assert_eq(c.process_frame(_touch("telunjuk_tengah"), 0.2), "")
	assert_eq(c.text_logic.get_pending(), "d")

# Tangan rapat (spacing 0.1): titik tengah ruas telunjuk di y = 1.25 (atas), 1.15 (tengah), 1.05 (bawah).
func test_close_competitor_does_not_steal_candidate():
	c.confirm_frames = 3
	_connect_clean()
	c.process_frame(_hand(Vector2(-2.95, 1.22), 0.1), 0.1)
	c.process_frame(_hand(Vector2(-2.95, 1.18), 0.1), 0.2)
	assert_eq(c.process_frame(_hand(Vector2(-2.95, 1.18), 0.1), 0.3), "telunjuk_atas")

func test_clear_winner_switches_candidate():
	c.confirm_frames = 2
	_connect_clean()
	c.process_frame(_hand(Vector2(-2.95, 1.24), 0.1), 0.1)
	c.process_frame(_hand(Vector2(-2.95, 1.14), 0.1), 0.2)
	assert_eq(c.process_frame(_hand(Vector2(-2.95, 1.14), 0.1), 0.3), "telunjuk_tengah")

func test_input_disabled_blocks_typing():
	_connect_clean()
	c.input_enabled = false
	assert_eq(c.process_frame(_touch("telunjuk_atas"), 0.1), "telunjuk_atas")
	assert_eq(c.text_logic.get_pending(), "")
