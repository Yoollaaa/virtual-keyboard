class_name TextMetrics

## WPM = (|T| - 1) / S x 60 x 1/5   (MacKenzie)
## typed_length = jumlah karakter yang diketik (termasuk spasi)
## seconds = durasi dari input pertama sampai terakhir
## Mengembalikan 0.0 jika durasi <= 0 atau karakter kurang dari 2.
static func wpm(typed_length: int, seconds: float) -> float:
	if seconds <= 0.0 or typed_length < 2:
		return 0.0
	return (float(typed_length - 1) / seconds) * 60.0 * (1.0 / 5.0)

## Jarak Levenshtein (Minimum String Distance): jumlah minimum
## penyisipan, penghapusan, atau substitusi untuk mengubah a menjadi b.
static func msd(a: String, b: String) -> int:
	var n := a.length()
	var m := b.length()
	if n == 0:
		return m
	if m == 0:
		return n
	var prev: Array = []
	for j in m + 1:
		prev.append(j)
	for i in range(1, n + 1):
		var curr: Array = [i]
		for j in range(1, m + 1):
			var cost := 0 if a[i - 1] == b[j - 1] else 1
			curr.append(min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost))
		prev = curr
	return prev[m]

## TER = MSD(P, T) / max(|P|, |T|)
## target = teks referensi (P), typed = hasil ketikan (T).
## Mengembalikan 0.0 jika keduanya kosong.
static func ter(target: String, typed: String) -> float:
	var longest: int = maxi(target.length(), typed.length())
	if longest == 0:
		return 0.0
	return float(msd(target, typed)) / float(longest)
