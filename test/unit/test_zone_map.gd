extends GutTest

func test_letter_group_tengah_atas():
	assert_eq(ZoneMap.get_label("tengah_atas"), "abc")

func test_all_letter_groups():
	assert_eq(ZoneMap.get_label("telunjuk_atas"), "def")
	assert_eq(ZoneMap.get_label("manis_tengah"), "ghi")
	assert_eq(ZoneMap.get_label("tengah_tengah"), "jkl")
	assert_eq(ZoneMap.get_label("telunjuk_tengah"), "mno")
	assert_eq(ZoneMap.get_label("manis_bawah"), "pqrs")
	assert_eq(ZoneMap.get_label("tengah_bawah"), "tuv")
	assert_eq(ZoneMap.get_label("telunjuk_bawah"), "wxyz")

func test_commands():
	assert_eq(ZoneMap.get_label("manis_atas"), "ENTER")
	assert_eq(ZoneMap.get_label("kelingking_atas"), "SPACE")
	assert_eq(ZoneMap.get_label("kelingking_tengah"), "DELETE")
	assert_eq(ZoneMap.get_label("kelingking_bawah"), "CLEAR")

func test_unknown_zone_returns_null():
	assert_null(ZoneMap.get_label("tidak_ada"))

func test_empty_zone_returns_null():
	assert_null(ZoneMap.get_label(""))

func test_total_zones_is_12():
	assert_eq(ZoneMap.all_zone_ids().size(), 12)

func test_is_command():
	assert_true(ZoneMap.is_command("SPACE"))
	assert_false(ZoneMap.is_command("abc"))

func test_is_letter_group():
	assert_true(ZoneMap.is_letter_group("wxyz"))
	assert_false(ZoneMap.is_letter_group("CLEAR"))

func test_every_zone_has_segment_of_adjacent_landmarks():
	for z in ZoneMap.all_zone_ids():
		var seg: Array = ZoneMap.get_segment(z)
		assert_eq(seg.size(), 2, "segmen salah: " + str(z))
		assert_eq(seg[1] - seg[0], 1, "bukan landmark bersebelahan: " + str(z))
		assert_true(seg[0] >= 5 and seg[1] <= 20, "indeks di luar jari: " + str(z))

func test_telunjuk_segments():
	assert_eq(ZoneMap.get_segment("telunjuk_atas"), [7, 8])
	assert_eq(ZoneMap.get_segment("telunjuk_tengah"), [6, 7])
	assert_eq(ZoneMap.get_segment("telunjuk_bawah"), [5, 6])

func test_unknown_zone_segment_is_empty():
	assert_eq(ZoneMap.get_segment("tidak_ada").size(), 0)
