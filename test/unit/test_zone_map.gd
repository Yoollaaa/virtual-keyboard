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

func test_every_zone_has_landmark_index():
	for z in ZoneMap.all_zone_ids():
		var idx := ZoneMap.get_landmark_index(z)
		assert_true(idx >= 5 and idx <= 20, "indeks salah untuk " + z)

func test_unknown_zone_landmark_is_minus_one():
	assert_eq(ZoneMap.get_landmark_index("tidak_ada"), -1)
