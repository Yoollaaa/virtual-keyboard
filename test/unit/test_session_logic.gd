extends GutTest

var s: SessionLogic

func before_each():
	s = SessionLogic.new()

func test_begin_free_mode():
	s.begin(SessionLogic.Mode.FREE)
	assert_eq(s.state, SessionLogic.State.READY)
	assert_eq(s.reference_text, "")
	assert_eq(s.remaining(0.0), -1.0)

func test_begin_test_mode_has_reference_and_full_time():
	s.begin(SessionLogic.Mode.TEST, 0)
	assert_eq(s.state, SessionLogic.State.READY)
	assert_eq(s.reference_text, SessionLogic.PHRASES[0])
	assert_almost_eq(s.remaining(0.0), 60.0, 0.0001)

func test_phrase_index_wraps():
	s.begin(SessionLogic.Mode.TEST, 5)
	assert_eq(s.phrase_index, 1)
	s.begin(SessionLogic.Mode.TEST, -1)
	assert_eq(s.phrase_index, 3)

func test_first_input_starts_timer():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(10.0)
	assert_eq(s.state, SessionLogic.State.RUNNING)
	assert_almost_eq(s.remaining(40.0), 30.0, 0.0001)

func test_timer_not_started_before_first_input():
	s.begin(SessionLogic.Mode.TEST)
	s.update(500.0)
	assert_eq(s.state, SessionLogic.State.READY)

func test_auto_finish_at_duration():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(10.0)
	s.update(69.9)
	assert_eq(s.state, SessionLogic.State.RUNNING)
	s.update(70.0)
	assert_eq(s.state, SessionLogic.State.FINISHED)

func test_finish_signal_emitted_once():
	watch_signals(s)
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.update(61.0)
	s.update(62.0)
	assert_signal_emit_count(s, "session_finished", 1)

func test_free_mode_never_auto_finishes():
	s.begin(SessionLogic.Mode.FREE)
	s.note_input(0.0)
	s.update(1000.0)
	assert_eq(s.state, SessionLogic.State.RUNNING)

func test_manual_finish_free_mode():
	watch_signals(s)
	s.begin(SessionLogic.Mode.FREE)
	s.note_input(0.0)
	s.finish(5.0)
	assert_eq(s.state, SessionLogic.State.FINISHED)
	assert_signal_emitted(s, "session_finished")

func test_interrupt_pauses_timer():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.interrupt(20.0)
	assert_eq(s.state, SessionLogic.State.INTERRUPTED)
	s.update(100.0)
	assert_eq(s.state, SessionLogic.State.INTERRUPTED)
	assert_almost_eq(s.remaining(100.0), 40.0, 0.0001)

func test_resume_continues_from_paused_time():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.interrupt(20.0)
	s.resume(100.0)
	assert_eq(s.state, SessionLogic.State.RUNNING)
	assert_almost_eq(s.remaining(110.0), 30.0, 0.0001)
	s.update(139.9)
	assert_eq(s.state, SessionLogic.State.RUNNING)
	s.update(140.0)
	assert_eq(s.state, SessionLogic.State.FINISHED)

func test_interrupt_ignored_in_free_mode():
	s.begin(SessionLogic.Mode.FREE)
	s.note_input(0.0)
	s.interrupt(5.0)
	assert_eq(s.state, SessionLogic.State.RUNNING)

func test_interrupt_ignored_before_start():
	s.begin(SessionLogic.Mode.TEST)
	s.interrupt(5.0)
	assert_eq(s.state, SessionLogic.State.READY)

func test_interrupt_time_before_segment_start_is_clamped():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(10.0)
	s.interrupt(5.0)
	assert_almost_eq(s.remaining(5.0), 60.0, 0.0001)

func test_summary_contents():
	s.begin(SessionLogic.Mode.TEST, 0)
	s.note_input(5.0)
	s.note_input(9.0)
	s.finish(20.0)
	var r: Dictionary = s.build_summary("abc")
	assert_eq(r["mode"], "TEST")
	assert_eq(r["typed_text"], "abc")
	assert_eq(r["reference_text"], SessionLogic.PHRASES[0])
	assert_almost_eq(r["timer_seconds"], 15.0, 0.0001)
	assert_almost_eq(r["active_seconds"], 4.0, 0.0001)
	assert_false(r["interrupted"])

func test_summary_marks_interrupted():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.interrupt(10.0)
	s.resume(12.0)
	s.finish(30.0)
	var r: Dictionary = s.build_summary("x")
	assert_true(r["interrupted"])
	assert_eq(r["interruption_count"], 1)

func test_input_after_finish_is_ignored():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.finish(10.0)
	s.note_input(50.0)
	assert_eq(s.state, SessionLogic.State.FINISHED)
	assert_eq(s.build_summary("")["active_seconds"], 0.0)

func test_keystroke_count_only_while_running():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.note_input(1.0)
	s.note_input(2.0)
	s.finish(5.0)
	s.note_input(9.0)
	assert_eq(s.keystroke_count, 3)
	assert_eq(s.build_summary("abc")["keystrokes"], 3)

func test_keystroke_count_resets_on_begin():
	s.begin(SessionLogic.Mode.TEST)
	s.note_input(0.0)
	s.begin(SessionLogic.Mode.TEST)
	assert_eq(s.keystroke_count, 0)
