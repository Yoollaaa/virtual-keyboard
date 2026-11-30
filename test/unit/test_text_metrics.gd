extends GutTest

# WPM
func test_wpm_basic():
	# (6-1)/5 x 60 / 5 = 12
	assert_almost_eq(TextMetrics.wpm(6, 5.0), 12.0, 0.0001)

func test_wpm_another_value():
	# (11-1)/6 x 60 / 5 = 20
	assert_almost_eq(TextMetrics.wpm(11, 6.0), 20.0, 0.0001)

func test_wpm_zero_duration_is_zero():
	assert_eq(TextMetrics.wpm(10, 0.0), 0.0)

func test_wpm_negative_duration_is_zero():
	assert_eq(TextMetrics.wpm(10, -1.0), 0.0)

func test_wpm_less_than_two_chars_is_zero():
	assert_eq(TextMetrics.wpm(1, 5.0), 0.0)
	assert_eq(TextMetrics.wpm(0, 5.0), 0.0)

# MSD
func test_msd_identical_is_zero():
	assert_eq(TextMetrics.msd("halo", "halo"), 0)

func test_msd_classic_kitten_sitting():
	assert_eq(TextMetrics.msd("kitten", "sitting"), 3)

func test_msd_deletion():
	assert_eq(TextMetrics.msd("halo", "hal"), 1)

func test_msd_insertion():
	assert_eq(TextMetrics.msd("hal", "halo"), 1)

func test_msd_substitution():
	assert_eq(TextMetrics.msd("halo", "hale"), 1)

func test_msd_empty_cases():
	assert_eq(TextMetrics.msd("", "abc"), 3)
	assert_eq(TextMetrics.msd("abc", ""), 3)
	assert_eq(TextMetrics.msd("", ""), 0)

# TER
func test_ter_identical_is_zero():
	assert_eq(TextMetrics.ter("halo", "halo"), 0.0)

func test_ter_one_error_of_four():
	assert_almost_eq(TextMetrics.ter("halo", "hal"), 0.25, 0.0001)

func test_ter_kitten_sitting():
	assert_almost_eq(TextMetrics.ter("kitten", "sitting"), 3.0 / 7.0, 0.0001)

func test_ter_nothing_typed_is_one():
	assert_almost_eq(TextMetrics.ter("abc", ""), 1.0, 0.0001)

func test_ter_both_empty_is_zero():
	assert_eq(TextMetrics.ter("", ""), 0.0)

func test_ter_is_case_sensitive():
	assert_almost_eq(TextMetrics.ter("halo", "Halo"), 0.25, 0.0001)
