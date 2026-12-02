class_name CollisionDetector

# Indeks titik tangan (urutan MediaPipe)
const WRIST := 0
const MIDDLE_MCP := 9
const THUMB_TIP := 4
const MIN_HAND_SIZE := 0.0001

# Ambang awal (rasio terhadap ukuran tangan). Ini nilai sementara,
# akan disetel lewat percobaan dengan data nyata.
const DEFAULT_THRESHOLDS := {
	"telunjuk": 0.20,
	"tengah": 0.20,
	"manis": 0.20,
	"kelingking": 0.20,
}

## Ukuran tangan = jarak 2D pergelangan ke pangkal jari tengah.
## Mengembalikan 0.0 jika data tidak lengkap.
static func hand_size(points: Array) -> float:
	if points.size() != 21:
		return 0.0
	return points[WRIST].distance_to(points[MIDDLE_MCP])

## Jarak 2D ujung ibu jari ke satu landmark, dibagi ukuran tangan.
## Mengembalikan -1.0 jika tidak bisa dihitung.
static func normalized_distance(points: Array, zone_index: int) -> float:
	if points.size() != 21 or zone_index < 0 or zone_index > 20:
		return -1.0
	var size := hand_size(points)
	if size < MIN_HAND_SIZE:
		return -1.0
	return points[THUMB_TIP].distance_to(points[zone_index]) / size

## Jarak 2D ujung ibu jari ke titik tengah ruas (segmen a-b), dibagi ukuran tangan.
## Mengembalikan -1.0 jika tidak bisa dihitung.
static func normalized_distance_to_segment(points: Array, a: int, b: int) -> float:
	if points.size() != 21 or a < 0 or a > 20 or b < 0 or b > 20:
		return -1.0
	var size := hand_size(points)
	if size < MIN_HAND_SIZE:
		return -1.0
	var mid: Vector2 = (points[a] + points[b]) / 2.0
	return points[THUMB_TIP].distance_to(mid) / size

## Sentuhan jika jarak valid dan KURANG DARI ambang (batas tepat = false).
static func is_touching(distance: float, threshold: float) -> bool:
	return distance >= 0.0 and distance < threshold

## Dengan hysteresis: masuk saat jarak < enter_threshold,
## baru lepas saat jarak >= exit_threshold.
static func update_touch(was_touching: bool, distance: float,
		enter_threshold: float, exit_threshold: float) -> bool:
	if distance < 0.0:
		return false
	if was_touching:
		return distance < exit_threshold
	return distance < enter_threshold
