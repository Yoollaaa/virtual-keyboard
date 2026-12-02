extends GutTest

# Tangan buatan: pergelangan (0,0), pangkal tengah (0,1) -> ukuran tangan = 1.0
# Titik lain dijauhkan ke (5,5) supaya tidak mengganggu.
func _points(thumb: Vector2, idx: int, target: Vector2) -> Array:
	var p: Array = []
	for i in 21:
		p.append(Vector2(5, 5))
	p[0] = Vector2(0, 0)
	p[9] = Vector2(0, 1)
	p[4] = thumb
	p[idx] = target
	return p

func test_hand_size():
	var p = _points(Vector2(0, 0), 8, Vector2(0, 0))
	assert_almost_eq(CollisionDetector.hand_size(p), 1.0, 0.0001)

func test_distance_normalized_by_hand_size():
	var p = _points(Vector2(1, 0), 8, Vector2(1.1, 0))
	assert_almost_eq(CollisionDetector.normalized_distance(p, 8), 0.1, 0.0001)

func test_touch_detected():
	assert_true(CollisionDetector.is_touching(0.10, 0.20))

func test_touch_not_detected():
	assert_false(CollisionDetector.is_touching(0.30, 0.20))

func test_boundary_equal_is_false():
	assert_false(CollisionDetector.is_touching(0.20, 0.20))

func test_different_thresholds_per_finger():
	var d := 0.22
	assert_false(CollisionDetector.is_touching(d, 0.20))
	assert_true(CollisionDetector.is_touching(d, 0.25))

func test_invalid_distance_is_not_touch():
	assert_false(CollisionDetector.is_touching(-1.0, 0.20))

func test_zero_hand_size_returns_minus_one():
	var p: Array = []
	for i in 21:
		p.append(Vector2(0, 0))
	assert_eq(CollisionDetector.normalized_distance(p, 8), -1.0)

func test_incomplete_points_returns_minus_one():
	assert_eq(CollisionDetector.normalized_distance([Vector2(0, 0)], 8), -1.0)

func test_hysteresis_enter():
	assert_true(CollisionDetector.update_touch(false, 0.15, 0.20, 0.30))

func test_hysteresis_stays_touching_between_thresholds():
	assert_true(CollisionDetector.update_touch(true, 0.25, 0.20, 0.30))

func test_hysteresis_not_entering_between_thresholds():
	assert_false(CollisionDetector.update_touch(false, 0.25, 0.20, 0.30))

func test_hysteresis_release():
	assert_false(CollisionDetector.update_touch(true, 0.35, 0.20, 0.30))

func test_hysteresis_invalid_distance_releases():
	assert_false(CollisionDetector.update_touch(true, -1.0, 0.20, 0.30))
	
func test_distance_to_segment_midpoint():
	var p: Array = []
	for i in 21:
		p.append(Vector2(5, 5))
	p[0] = Vector2(0, 0)
	p[9] = Vector2(0, 1)       # ukuran tangan 1.0
	p[4] = Vector2(1, 0)       # ujung ibu jari
	p[7] = Vector2(1.0, 0.1)
	p[8] = Vector2(1.0, 0.3)   # titik tengah = (1.0, 0.2)
	assert_almost_eq(CollisionDetector.normalized_distance_to_segment(p, 7, 8), 0.2, 0.0001)

func test_segment_distance_invalid_returns_minus_one():
	assert_eq(CollisionDetector.normalized_distance_to_segment([Vector2(0, 0)], 7, 8), -1.0)
