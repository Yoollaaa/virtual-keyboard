extends GutTest

var t: TextInputLogic

func before_each():
	t = TextInputLogic.new()

# 5a. Ketukan berulang
func test_one_tap_gives_a():
	t.tap("abc", 0.0)
	assert_eq(t.get_pending(), "a")

func test_two_taps_give_b():
	t.tap("abc", 0.0)
	t.tap("abc", 0.2)
	assert_eq(t.get_pending(), "b")

# 5b. Wrap-around
func test_four_taps_wrap_to_a():
	for i in 4:
		t.tap("abc", i * 0.1)
	assert_eq(t.get_pending(), "a")

func test_four_letters_zone_pqrs():
	for i in 4:
		t.tap("pqrs", i * 0.1)
	assert_eq(t.get_pending(), "s")

# 5c. Timeout
func test_timeout_confirms_and_starts_new_char():
	t.tap("abc", 0.0)
	t.tap("abc", 2.0)
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "a")

func test_tick_confirms_after_timeout():
	t.tap("abc", 0.0)
	t.tick(0.5)
	assert_eq(t.get_text(), "")
	t.tick(1.5)
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "")

func test_exactly_at_timeout_is_not_confirmed():
	t.tap("abc", 0.0)
	t.tick(1.0)
	assert_eq(t.get_text(), "")

# 5d. Pindah zona
func test_switch_zone_confirms_previous_once():
	t.tap("abc", 0.0)
	t.tap("def", 0.2)
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "d")

# 5e. SPACE
func test_space_confirms_then_adds_space():
	t.tap("abc", 0.0)
	t.tap("SPACE", 0.2)
	assert_eq(t.get_text(), "a ")
	assert_eq(t.get_pending(), "")

# 5f. DELETE
func test_delete_cancels_pending_first():
	t.tap("abc", 0.0)
	t.tap("def", 0.2)     # buffer "a", pending "d"
	t.tap("DELETE", 0.3)
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "")

func test_delete_removes_last_char_when_no_pending():
	t.tap("abc", 0.0)
	t.tap("def", 0.2)
	t.tap("DELETE", 0.3)  # batalkan "d"
	t.tap("DELETE", 0.4)  # hapus "a"
	assert_eq(t.get_text(), "")

# 5g. Edge case
func test_delete_on_empty_buffer_is_safe():
	t.tap("DELETE", 0.0)
	assert_eq(t.get_text(), "")

# 5h. CLEAR
func test_clear_empties_buffer_and_pending():
	t.tap("abc", 0.0)
	t.tap("def", 0.2)
	t.tap("CLEAR", 0.3)
	assert_eq(t.get_text(), "")
	assert_eq(t.get_pending(), "")

# 5i. ENTER
func test_enter_free_mode_adds_newline():
	t.mode = TextInputLogic.Mode.FREE
	t.tap("abc", 0.0)
	t.tap("ENTER", 0.2)
	assert_eq(t.get_text(), "a\n")

func test_enter_test_mode_does_not_change_buffer():
	t.mode = TextInputLogic.Mode.TEST
	t.tap("abc", 0.0)
	t.tap("SPACE", 0.2)
	t.tap("ENTER", 0.4)
	assert_eq(t.get_text(), "a ")

# 5j. Kata utuh: "halo"
func test_whole_word_halo():
	t.tap("ghi", 0.0)
	t.tap("ghi", 0.1)     # h
	t.tap("abc", 0.2)     # a
	t.tap("jkl", 0.3)
	t.tap("jkl", 0.4)
	t.tap("jkl", 0.5)     # l
	t.tap("mno", 0.6)
	t.tap("mno", 0.7)
	t.tap("mno", 0.8)     # o
	t.tick(2.0)           # konfirmasi huruf terakhir
	assert_eq(t.get_text(), "halo")

# Pembatalan karakter sementara (untuk koneksi terputus)
func test_cancel_pending_keeps_confirmed_text():
	t.tap("abc", 0.0)
	t.tap("def", 0.2)
	t.cancel_pending()
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "")

func test_enter_test_mode_is_ignored_even_with_pending():
	t.mode = TextInputLogic.Mode.TEST
	t.tap("abc", 0.0)
	t.tap("ENTER", 0.2)
	assert_eq(t.get_text(), "")
	assert_eq(t.get_pending(), "a")

func test_finalize_confirms_pending():
	t.tap("abc", 0.0)
	t.finalize()
	assert_eq(t.get_text(), "a")
	assert_eq(t.get_pending(), "")
