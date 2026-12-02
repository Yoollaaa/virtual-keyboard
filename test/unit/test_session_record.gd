extends GutTest

func _make_summary(mode: String = "TEST", typed: String = "halo",
		ref: String = "hale", active: float = 3.0) -> Dictionary:
	return {"mode": mode, "reference_text": ref, "typed_text": typed,
		"timer_seconds": 10.0, "active_seconds": active, "keystrokes": 7,
		"interrupted": false, "interruption_count": 0}

func _make_rec(mode: String = "TEST", typed: String = "halo",
		ref: String = "hale", active: float = 3.0) -> Dictionary:
	return SessionRecord.build(_make_summary(mode, typed, ref, active), "S1", "2026-12-02T13:00:00")

func test_wpm_from_active_time():
	# (4-1)/3 x 60 / 5 = 12
	assert_almost_eq(_make_rec()["wpm"], 12.0, 0.0001)

func test_ter_percent_in_test_mode():
	# halo vs hale: 1 kesalahan dari 4 = 25 persen
	assert_almost_eq(_make_rec()["ter_percent"], 25.0, 0.0001)

func test_free_mode_has_no_ter():
	assert_null(_make_rec("FREE", "halo", "")["ter_percent"])

func test_zero_active_time_gives_zero_wpm():
	assert_eq(_make_rec("TEST", "halo", "hale", 0.0)["wpm"], 0.0)

func test_perfect_typing_has_zero_ter():
	assert_almost_eq(_make_rec("TEST", "halo", "halo")["ter_percent"], 0.0, 0.0001)

func test_csv_header_and_row_have_same_column_count():
	var cols: int = SessionRecord.csv_header().split(",").size()
	assert_eq(cols, SessionRecord.CSV_COLUMNS.size())
	assert_eq(SessionRecord.csv_row(_make_rec()).split(",").size(), cols)

func test_csv_quotes_and_newlines_are_escaped():
	var row: String = SessionRecord.csv_row(_make_rec("FREE", "a\"b\nc", ""))
	assert_false(row.contains("\n"))
	assert_true(row.contains("a\"\"b"))
	assert_true(row.contains("\\n"))

func test_csv_free_mode_ter_cell_is_empty():
	var row: String = SessionRecord.csv_row(_make_rec("FREE", "halo", ""))
	assert_true(row.contains(",,"))

func test_server_message_fields():
	var d: Dictionary = JSON.parse_string(SessionRecord.server_message(_make_rec()))
	assert_eq(d["cmd"], "TEXT_ENTRY_LOG")
	assert_eq(d["target_text"], "hale")
	assert_eq(d["transcribed_text"], "halo")
	assert_almost_eq(d["wpm"], 12.0, 0.01)
	assert_almost_eq(d["ter"], 25.0, 0.01)
	assert_almost_eq(d["total_keystrokes"], 7.0, 0.001)
	assert_null(d["button_accuracy"])
	assert_null(d["correct_keystrokes"])
	assert_eq(d["mode"], "TEST")

func test_server_message_free_mode_ter_is_null():
	var d: Dictionary = JSON.parse_string(SessionRecord.server_message(_make_rec("FREE", "halo", "")))
	assert_null(d["ter"])
