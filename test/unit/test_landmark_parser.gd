extends GutTest

func _msg(count: int, valid := true, extra := {}) -> String:
	var pts := []
	for i in count:
		pts.append({"x": i * 0.01, "y": i * 0.02})
	var d := {
		"frame_id": 7, "timestamp": 1.5, "library": "MediaPipe Hands",
		"coordinate_unit": "normalized",
		"image_size": {"width": 1920, "height": 1080},
		"mirrored": false, "detected": valid, "valid_detection": valid,
		"tracking_loss": not valid, "handedness": "Right",
		"confidence": {"type": "handedness_score", "score": 0.98},
		"keypoints": pts}
	d.merge(extra, true)
	return JSON.stringify(d)

func test_valid_21_points_converted_to_pixels():
	var r = LandmarkParser.parse(_msg(21))
	assert_eq(r["keypoints"].size(), 21)
	assert_almost_eq(r["keypoints"][2].x, 0.02 * 1920.0, 0.01)
	assert_almost_eq(r["keypoints"][2].y, 0.04 * 1080.0, 0.01)
	assert_eq(r["frame_id"], 7)
	assert_true(r["valid_detection"])
	assert_false(r["tracking_loss"])

func test_image_size_is_returned():
	var r = LandmarkParser.parse(_msg(21))
	assert_eq(r["image_size"], Vector2(1920, 1080))

func test_missing_image_size_uses_default():
	var s := JSON.stringify({"valid_detection": false, "keypoints": []})
	var r = LandmarkParser.parse(s)
	assert_eq(r["image_size"], Vector2(1920, 1080))

func test_zero_image_size_returns_null():
	assert_null(LandmarkParser.parse(_msg(21, true, {"image_size": {"width": 0, "height": 1080}})))

func test_empty_string_returns_null():
	assert_null(LandmarkParser.parse(""))

func test_invalid_json_returns_null():
	assert_null(LandmarkParser.parse("{bukan json"))

func test_less_than_21_returns_null():
	assert_null(LandmarkParser.parse(_msg(20)))

func test_more_than_21_returns_null():
	assert_null(LandmarkParser.parse(_msg(22)))

func test_valid_flag_with_empty_keypoints_returns_null():
	assert_null(LandmarkParser.parse(_msg(0, true)))

func test_missing_valid_detection_returns_null():
	assert_null(LandmarkParser.parse('{"keypoints": []}'))

func test_tracking_loss_with_empty_keypoints():
	var r = LandmarkParser.parse(_msg(0, false))
	assert_not_null(r)
	assert_false(r["valid_detection"])
	assert_true(r["tracking_loss"])
	assert_eq(r["keypoints"].size(), 0)

func test_tracking_loss_with_null_keypoints():
	var r = LandmarkParser.parse(_msg(0, false, {"keypoints": null}))
	assert_not_null(r)
	assert_eq(r["keypoints"].size(), 0)

func test_null_handedness_is_safe():
	var r = LandmarkParser.parse(_msg(21, true, {"handedness": null}))
	assert_not_null(r)
	assert_eq(r["handedness"], "")

func test_null_confidence_is_safe():
	var r = LandmarkParser.parse(_msg(21, true, {"confidence": null}))
	assert_not_null(r)

func test_old_pair_format_returns_null():
	var pts := []
	for i in 21:
		pts.append([0.1, 0.2])
	assert_null(LandmarkParser.parse(JSON.stringify({"valid_detection": true, "keypoints": pts})))

func test_missing_coordinate_returns_null():
	var pts := []
	for i in 21:
		pts.append({"x": 0.1})
	assert_null(LandmarkParser.parse(JSON.stringify({"valid_detection": true, "keypoints": pts})))

func test_non_numeric_coordinate_returns_null():
	var pts := []
	for i in 21:
		pts.append({"x": "a", "y": 0.0})
	assert_null(LandmarkParser.parse(JSON.stringify({"valid_detection": true, "keypoints": pts})))
