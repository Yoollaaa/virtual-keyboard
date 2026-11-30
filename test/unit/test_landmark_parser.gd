extends GutTest

func _msg(count: int, valid := true) -> String:
	var pts := []
	for i in count:
		pts.append([i * 0.01, i * 0.02])
	return JSON.stringify({
		"frame_id": 7, "timestamp": 1.5, "library": "MediaPipe Hands",
		"valid_detection": valid, "handedness": "Right", "keypoints": pts})

func test_valid_21_points():
	var r = LandmarkParser.parse(_msg(21))
	assert_eq(r["keypoints"].size(), 21)
	assert_almost_eq(r["keypoints"][2].x, 0.02, 0.0001)
	assert_almost_eq(r["keypoints"][2].y, 0.04, 0.0001)
	assert_eq(r["frame_id"], 7)
	assert_true(r["valid_detection"])

func test_empty_string_returns_null():
	assert_null(LandmarkParser.parse(""))

func test_invalid_json_returns_null():
	assert_null(LandmarkParser.parse("{bukan json"))

func test_less_than_21_returns_null():
	assert_null(LandmarkParser.parse(_msg(20)))

func test_more_than_21_returns_null():
	assert_null(LandmarkParser.parse(_msg(22)))

func test_missing_keypoints_returns_null():
	assert_null(LandmarkParser.parse('{"valid_detection": true}'))

func test_non_numeric_coordinate_returns_null():
	var pts := []
	for i in 21:
		pts.append(["a", 0.0])
	var s := JSON.stringify({"valid_detection": true, "keypoints": pts})
	assert_null(LandmarkParser.parse(s))

func test_no_detection_returns_empty_keypoints():
	var s := JSON.stringify({"valid_detection": false, "keypoints": null})
	var r = LandmarkParser.parse(s)
	assert_not_null(r)
	assert_false(r["valid_detection"])
	assert_eq(r["keypoints"].size(), 0)

func test_valid_flag_without_points_returns_null():
	var s := JSON.stringify({"valid_detection": true, "keypoints": null})
	assert_null(LandmarkParser.parse(s))
