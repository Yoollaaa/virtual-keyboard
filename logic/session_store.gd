class_name SessionStore

## Menambah satu baris sesi ke file CSV. Header ditulis saat file baru dibuat.
## Mengembalikan false jika file tidak bisa dibuka atau ditulis.
static func append_csv(path: String, record: Dictionary) -> bool:
	var existed: bool = FileAccess.file_exists(path)
	var f: FileAccess = null
	if existed:
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f == null:
			return false
		f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return false
		f.store_line(SessionRecord.csv_header())
	f.store_line(SessionRecord.csv_row(record))
	f.close()
	return true
