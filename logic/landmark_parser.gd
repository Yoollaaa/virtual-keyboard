class_name LandmarkParser

const KEYPOINT_COUNT := 21
const DEFAULT_WIDTH := 1920.0
const DEFAULT_HEIGHT := 1080.0

static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT

## Mengubah satu pesan JSON dari server menjadi Dictionary, atau null jika tidak valid.
## keypoints dikembalikan dalam PIKSEL (x * lebar, y * tinggi) sebagai Array[Vector2].
static func parse(json_string: String) -> Variant:
	if json_string.strip_edges().is_empty():
		return null
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return null
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = data

	if not d.has("valid_detection") or typeof(d["valid_detection"]) != TYPE_BOOL:
		return null
	var valid: bool = d["valid_detection"]

	var width: float = DEFAULT_WIDTH
	var height: float = DEFAULT_HEIGHT
	if d.has("image_size") and typeof(d["image_size"]) == TYPE_DICTIONARY:
		var img: Dictionary = d["image_size"]
		if img.has("width") and img.has("height") \
				and _is_number(img["width"]) and _is_number(img["height"]):
			width = float(img["width"])
			height = float(img["height"])
	if width <= 0.0 or height <= 0.0:
		return null

	var points: Array[Vector2] = []
	var raw: Variant = d.get("keypoints", null)
	if raw != null:
		if typeof(raw) != TYPE_ARRAY:
			return null
		var arr: Array = raw
		if arr.size() != 0 and arr.size() != KEYPOINT_COUNT:
			return null
		for item in arr:
			if typeof(item) != TYPE_DICTIONARY:
				return null
			var p: Dictionary = item
			if not p.has("x") or not p.has("y"):
				return null
			if not _is_number(p["x"]) or not _is_number(p["y"]):
				return null
			points.append(Vector2(float(p["x"]) * width, float(p["y"]) * height))
	if valid and points.size() != KEYPOINT_COUNT:
		return null

	var handedness: String = ""
	if typeof(d.get("handedness", null)) == TYPE_STRING:
		handedness = d["handedness"]

	var lost: bool = bool(d.get("tracking_loss", not valid))

	return {
		"frame_id": int(d.get("frame_id", -1)),
		"timestamp": float(d.get("timestamp", 0.0)),
		"library": str(d.get("library", "")),
		"valid_detection": valid,
		"tracking_loss": lost,
		"handedness": handedness,
		"image_size": Vector2(width, height),
		"keypoints": points,
	}
