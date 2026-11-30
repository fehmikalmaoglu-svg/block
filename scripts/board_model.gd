class_name BoardModel
extends RefCounted
## 8x8 tahtanın saf mantığı. Görselden bağımsızdır; testler bunu doğrudan kullanır.
## Hücre değeri: -1 boş, 0..6 blok rengi.

const SIZE := 8
const EMPTY := -1

var cells := PackedInt32Array()


func _init() -> void:
	reset()


func reset() -> void:
	cells.resize(SIZE * SIZE)
	cells.fill(EMPTY)


static func index(p: Vector2i) -> int:
	return p.y * SIZE + p.x


func get_at(p: Vector2i) -> int:
	return cells[index(p)]


func can_place(shape: Array, origin: Vector2i) -> bool:
	for c: Vector2i in shape:
		var p := origin + c
		if p.x < 0 or p.y < 0 or p.x >= SIZE or p.y >= SIZE:
			return false
		if cells[index(p)] != EMPTY:
			return false
	return true


func place(shape: Array, origin: Vector2i, color: int) -> void:
	for c: Vector2i in shape:
		cells[index(origin + c)] = color


## Dolu satır ve sütunlar: {"rows": [y...], "cols": [x...]}
func full_lines() -> Dictionary:
	var rows: Array[int] = []
	var cols: Array[int] = []
	for i in SIZE:
		var row_full := true
		var col_full := true
		for j in SIZE:
			if cells[i * SIZE + j] == EMPTY:
				row_full = false
			if cells[j * SIZE + i] == EMPTY:
				col_full = false
		if row_full:
			rows.append(i)
		if col_full:
			cols.append(i)
	return {"rows": rows, "cols": cols}


## Parça buraya konsaydı hangi çizgiler dolardı? Tahtayı değiştirmez.
func lines_if_placed(shape: Array, origin: Vector2i) -> Dictionary:
	var saved := cells.duplicate()
	place(shape, origin, 0)
	var result := full_lines()
	cells = saved
	return result


static func line_count(lines: Dictionary) -> int:
	return lines.rows.size() + lines.cols.size()


## Çizgilerdeki benzersiz hücreler (satır-sütun kesişimi bir kez sayılır).
func cells_of_lines(lines: Dictionary) -> Array[Vector2i]:
	var seen := {}
	var out: Array[Vector2i] = []
	for y: int in lines.rows:
		for x in SIZE:
			var p := Vector2i(x, y)
			if not seen.has(p):
				seen[p] = true
				out.append(p)
	for x: int in lines.cols:
		for y in SIZE:
			var p := Vector2i(x, y)
			if not seen.has(p):
				seen[p] = true
				out.append(p)
	return out


## Çizgileri siler, silinen hücreleri döndürür.
func clear_lines(lines: Dictionary) -> Array[Vector2i]:
	var cleared := cells_of_lines(lines)
	for p in cleared:
		cells[index(p)] = EMPTY
	return cleared


func can_fit_anywhere(shape: Array) -> bool:
	for y in SIZE:
		for x in SIZE:
			if can_place(shape, Vector2i(x, y)):
				return true
	return false


func is_empty_board() -> bool:
	for v in cells:
		if v != EMPTY:
			return false
	return true


## Çizgi puanı: 1 çizgi 10, 2 çizgi 30, 3 çizgi 60 ... (10 * n(n+1)/2)
## Seri (art arda silme) her adımda çizgi başına +10 ekler.
static func line_points(lines: int, streak: int) -> int:
	if lines <= 0:
		return 0
	return lines * (lines + 1) * 5 + 10 * lines * maxi(streak - 1, 0)


const CLEAR_BOARD_BONUS := 300
