class_name ZoneMap

# ID zona = "<jari>_<posisi>", posisi: atas / tengah / bawah
# Sesuai Tabel 3.8 (tangan kanan). Huruf kecil, tanpa angka.
const ZONES := {
	"manis_atas": "ENTER",
	"manis_tengah": "ghi",
	"manis_bawah": "pqrs",
	"tengah_atas": "abc",
	"tengah_tengah": "jkl",
	"tengah_bawah": "tuv",
	"telunjuk_atas": "def",
	"telunjuk_tengah": "mno",
	"telunjuk_bawah": "wxyz",
	"kelingking_atas": "SPACE",
	"kelingking_tengah": "DELETE",
	"kelingking_bawah": "CLEAR",
}

const COMMANDS := ["ENTER", "SPACE", "DELETE", "CLEAR"]

# Zona = ruas jari = segmen di antara dua landmark (indeks MediaPipe).
# atas = ruas ujung, tengah = ruas tengah, bawah = ruas pangkal.
const SEGMENTS := {
	"telunjuk_atas": [7, 8], "telunjuk_tengah": [6, 7], "telunjuk_bawah": [5, 6],
	"tengah_atas": [11, 12], "tengah_tengah": [10, 11], "tengah_bawah": [9, 10],
	"manis_atas": [15, 16], "manis_tengah": [14, 15], "manis_bawah": [13, 14],
	"kelingking_atas": [19, 20], "kelingking_tengah": [18, 19], "kelingking_bawah": [17, 18],
}

## Mengembalikan kelompok huruf (mis. "abc") atau nama perintah (mis. "ENTER").
## Mengembalikan null jika ID zona tidak dikenal.
static func get_label(zone_id: String) -> Variant:
	if ZONES.has(zone_id):
		return ZONES[zone_id]
	return null

static func is_command(label: String) -> bool:
	return COMMANDS.has(label)

static func is_letter_group(label: String) -> bool:
	return not is_command(label) and label.length() > 0

## Mengembalikan [landmark_a, landmark_b] untuk zona, atau [] jika tidak dikenal.
static func get_segment(zone_id: String) -> Array:
	if SEGMENTS.has(zone_id):
		return SEGMENTS[zone_id]
	return []

static func all_zone_ids() -> Array:
	return ZONES.keys()
