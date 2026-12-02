class_name SessionRecord

const CSV_COLUMNS := [
	"session_id", "datetime", "mode", "reference_text", "typed_text",
	"wpm", "ter_percent", "active_seconds", "timer_seconds",
	"keystrokes", "interrupted", "interruption_count",
]

## Membuat rekaman sesi dari ringkasan SessionLogic.build_summary().
## ter_percent bernilai null pada mode bebas (tidak ada teks acuan).
static func build(summary: Dictionary, session_id: String, datetime: String) -> Dictionary:
	var typed: String = summary.get("typed_text", "")
	var ref: String = summary.get("reference_text", "")
	var active: float = summary.get("active_seconds", 0.0)
	var mode_name: String = summary.get("mode", "FREE")
	var ter_pct: Variant = null
	if mode_name == "TEST":
		ter_pct = TextMetrics.ter(ref, typed) * 100.0
	return {
		"session_id": session_id,
		"datetime": datetime,
		"mode": mode_name,
		"reference_text": ref,
		"typed_text": typed,
		"wpm": TextMetrics.wpm(typed.length(), active),
		"ter_percent": ter_pct,
		"active_seconds": active,
		"timer_seconds": summary.get("timer_seconds", 0.0),
		"keystrokes": summary.get("keystrokes", 0),
		"interrupted": summary.get("interrupted", false),
		"interruption_count": summary.get("interruption_count", 0),
	}

static func csv_header() -> String:
	return ",".join(PackedStringArray(CSV_COLUMNS))

static func csv_row(record: Dictionary) -> String:
	var cells: PackedStringArray = []
	cells.append(_q(str(record["session_id"])))
	cells.append(_q(str(record["datetime"])))
	cells.append(_q(str(record["mode"])))
	cells.append(_q(str(record["reference_text"])))
	cells.append(_q(str(record["typed_text"])))
	cells.append("%.2f" % record["wpm"])
	cells.append("" if record["ter_percent"] == null else "%.2f" % record["ter_percent"])
	cells.append("%.2f" % record["active_seconds"])
	cells.append("%.2f" % record["timer_seconds"])
	cells.append(str(record["keystrokes"]))
	cells.append("true" if record["interrupted"] else "false")
	cells.append(str(record["interruption_count"]))
	return ",".join(cells)

## Pesan JSON untuk server Jihan (format TEXT_ENTRY_LOG, ter dalam persen).
## button_accuracy dan correct_keystrokes null sampai definisinya disepakati.
static func server_message(record: Dictionary) -> String:
	var ter_out: Variant = null
	if record["ter_percent"] != null:
		ter_out = snappedf(record["ter_percent"], 0.01)
	var msg: Dictionary = {
		"cmd": "TEXT_ENTRY_LOG",
		"target_text": record["reference_text"],
		"transcribed_text": record["typed_text"],
		"button_accuracy": null,
		"wpm": snappedf(record["wpm"], 0.01),
		"ter": ter_out,
		"total_keystrokes": record["keystrokes"],
		"correct_keystrokes": null,
		"mode": record["mode"],
		"interrupted": record["interrupted"],
		"active_seconds": snappedf(record["active_seconds"], 0.01),
	}
	return JSON.stringify(msg)

static func _q(s: String) -> String:
	return "\"" + s.replace("\"", "\"\"").replace("\n", "\\n") + "\""
