extends GutTest

const PATH := "user://test_sessions_tmp.csv"

func _cleanup() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func before_each():
	_cleanup()

func after_each():
	_cleanup()

func _rec(id: String) -> Dictionary:
	return SessionRecord.build({"mode": "TEST", "reference_text": "hale",
		"typed_text": "halo", "timer_seconds": 10.0, "active_seconds": 3.0,
		"keystrokes": 7, "interrupted": false, "interruption_count": 0},
		id, "2026-12-02T13:00:00")

func _lines() -> PackedStringArray:
	return FileAccess.get_file_as_string(PATH).strip_edges().split("\n")

func test_first_append_creates_file_with_header_and_row():
	assert_true(SessionStore.append_csv(PATH, _rec("A")))
	var lines: PackedStringArray = _lines()
	assert_eq(lines.size(), 2)
	assert_eq(lines[0], SessionRecord.csv_header())

func test_second_append_adds_row_without_new_header():
	SessionStore.append_csv(PATH, _rec("A"))
	SessionStore.append_csv(PATH, _rec("B"))
	var lines: PackedStringArray = _lines()
	assert_eq(lines.size(), 3)
	assert_true(lines[1].contains("\"A\""))
	assert_true(lines[2].contains("\"B\""))

func test_invalid_path_returns_false():
	assert_false(SessionStore.append_csv("user://folder_tidak_ada/x.csv", _rec("A")))
