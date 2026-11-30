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

# SEMENTARA: titik landmark yang mewakili tiap zona (indeks MediaPipe).
# atas = ujung jari, tengah = sendi tengah, bawah = sendi pangkal.
# Belum dikonfirmasi dengan rancangan P3, jadi sengaja dipisah di sini.
const LANDMARK_INDEX := {
	"telunjuk_atas": 8, "telunjuk_tengah": 7, "telunjuk_bawah": 6,
	"tengah_atas": 12, "tengah_tengah": 11, "tengah_bawah": 10,
	"manis_atas": 16, "manis_tengah": 15, "manis_bawah": 14,
	"kelingking_atas": 20, "kelingking_tengah": 19, "kelingking_bawah": 18,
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

## Mengembalikan indeks landmark untuk zona, atau -1 jika tidak dikenal.
static func get_landmark_index(zone_id: String) -> int:
	if LANDMARK_INDEX.has(zone_id):
		return LANDMARK_INDEX[zone_id]
	return -1

static func all_zone_ids() -> Array:
	return ZONES.keys()
