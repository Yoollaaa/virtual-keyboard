class_name LandmarkParser

const KEYPOINT_COUNT := 21

## Mengembalikan Dictionary hasil parse, atau null jika pesan tidak valid.
## Asumsi format (menunggu konfirmasi Jihan): keypoints = [[x, y], ...] 21 pasang,
## atau null saat tidak ada deteksi.
static func parse(json_string: String) -> Variant:
	if json_string.strip_edges().is_empty():
		return null
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return null
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return null
	if not data.has("keypoints") or not data.has("valid_detection"):
		return null
	if typeof(data["valid_detection"]) != TYPE_BOOL:
		return null

	var points: Array[Vector2] = []
	var raw = data["keypoints"]
	if raw != null:
		if typeof(raw) != TYPE_ARRAY or raw.size() != KEYPOINT_COUNT:
			return null
		for item in raw:
			if typeof(item) != TYPE_ARRAY or item.size() < 2:
				return null
			for v in [item[0], item[1]]:
				if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
					return null
			points.append(Vector2(item[0], item[1]))
	elif data["valid_detection"]:
		return null  # klaim valid tetapi tanpa titik: tidak konsisten

	return {
		"frame_id": int(data.get("frame_id", -1)),
		"timestamp": float(data.get("timestamp", 0.0)),
		"library": str(data.get("library", "")),
		"valid_detection": data["valid_detection"],
		"handedness": str(data.get("handedness", "")),
		"keypoints": points,
	}
