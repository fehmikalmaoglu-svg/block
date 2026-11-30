class_name PieceShapes
extends RefCounted
## Parça şekilleri ve dağıtım. Şekiller hücre listesidir (Vector2i, sol üst 0,0).
## Döndürmeler ve aynalar otomatik üretilir; aile ağırlığı varyasyonlara bölünür.

const COLOR_COUNT := 7

# [ağırlık, aynası da eklensin mi, hücreler]
const BASES := [
	[2.0, false, [Vector2i(0, 0)]],
	[3.0, false, [Vector2i(0, 0), Vector2i(1, 0)]],
	[3.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]],
	[2.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]],
	[1.5, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]],
	[3.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]],
	[1.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]],
	[1.5, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]],
	[3.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]],
	[4.0, true, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]],
	[2.0, false, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]],
	[2.0, true, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]],
	[1.5, false, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]],
]

static var pool: Array = []  # [{shape: Array[Vector2i], weight: float}]
static var _total := 0.0


static func _ensure_pool() -> void:
	if not pool.is_empty():
		return
	for base: Array in BASES:
		var forms: Array = [base[2]]
		if base[1]:
			forms.append(_mirror(base[2]))
		var variants: Array = []
		for f: Array in forms:
			var s := f
			for r in 4:
				var n := normalize(s)
				if not variants.has(n):
					variants.append(n)
				s = _rotate(s)
		var w: float = base[0] / variants.size()
		for v in variants:
			pool.append({"shape": v, "weight": w})
			_total += w


static func normalize(shape: Array) -> Array:
	var mn := Vector2i(1000, 1000)
	for c: Vector2i in shape:
		mn = mn.min(c)
	var out: Array = []
	for c: Vector2i in shape:
		out.append(c - mn)
	out.sort()
	return out


static func _rotate(shape: Array) -> Array:
	return shape.map(func(c: Vector2i) -> Vector2i: return Vector2i(-c.y, c.x))


static func _mirror(shape: Array) -> Array:
	return shape.map(func(c: Vector2i) -> Vector2i: return Vector2i(-c.x, c.y))


static func size_of(shape: Array) -> Vector2i:
	var mx := Vector2i.ZERO
	for c: Vector2i in shape:
		mx = mx.max(c)
	return mx + Vector2i.ONE


static func random_shape(rng: RandomNumberGenerator) -> Array:
	_ensure_pool()
	var r := rng.randf() * _total
	for e: Dictionary in pool:
		r -= e.weight
		if r <= 0.0:
			return e.shape
	return pool.back().shape


## 3 parçalık el dağıtır: [{shape, color}]. Renkler elde birbirinden farklıdır.
## Kurallar (oyun "uygun şekil gelmiyor" diye erken bitmesin):
##  1) Her parça GELDİĞİ ANDA tahtaya tek başına sığar (başka parçanın silmesine güvenilmez)
##     ve elin üç parçası da bir sırayla konabilir.
##  2) Parçalar tahtaya göre seçilir: satır tamamlayan ya da boşluğa tam oturan şekillerin
##     gelme olasılığı daha yüksektir (bkz. analyze).
##  3) Tahta doldukça ve uzun süre silme yapılmadıkça satır tamamlayan "kurtarıcı" olasılığı artar;
##     tahta yarıdan doluysa elde en az bir kurtarıcı garanti edilir.
##  4) İlk iki elde dev parçalar (3x3, 1x5, 2x3, büyük L) gelmez; elde aynı şekil iki kez olmaz,
##     önceki elin dev parçası hemen tekrar etmez.
## ctx (isteğe bağlı): {hand_no: kaçıncı el (0'dan), dry: son silmeden beri hamle, last: önceki elin şekilleri}
static func deal(rng: RandomNumberGenerator, board: BoardModel, ctx := {}) -> Array:
	_ensure_pool()
	var fill := board_fill(board)
	var dry: int = ctx.get("dry", 0)
	var help_chance := minf(HELP_MIN + (HELP_MAX - HELP_MIN) * fill + DRY_BONUS * maxi(dry - 2, 0), HELP_CAP)
	var gentle: bool = ctx.get("hand_no", 99) < GENTLE_HANDS
	var last_big: Array = (ctx.get("last", []) as Array).filter(func(sh: Array) -> bool: return sh.size() >= BIG)
	var fitting := analyze(board)  # yalnız şu an sığan şekiller, tahtaya uyum ağırlığıyla
	if fitting.is_empty():
		return _colored(rng, [random_shape(rng), random_shape(rng), random_shape(rng)])  # tahta dolu: oyun biter
	var helpers: Array = fitting.filter(func(e: Dictionary) -> bool: return e.clears)
	var must_help := fill >= MUST_HELP_FILL and not helpers.is_empty()
	var shapes: Array = []
	var budget := [DEAL_BUDGET]  # bütün denemelerin ortak arama bütçesi (telefonda takılma olmasın)
	for attempt in DEAL_ATTEMPTS:
		if budget[0] <= 0:
			break
		shapes.clear()
		var relaxed := attempt >= DEAL_ATTEMPTS * 3 / 4  # son denemelerde çeşitlilik kuralları gevşer
		for i in 3:
			if not helpers.is_empty() and (rng.randf() < help_chance or (must_help and i == 0)):
				shapes.append(_weighted(rng, helpers))
			else:
				shapes.append(_weighted(rng, fitting))
		if not relaxed:
			if gentle and shapes.any(func(sh: Array) -> bool: return sh.size() >= GENTLE_MAX):
				continue
			if _has_duplicate(shapes):
				continue
			if shapes.any(func(sh: Array) -> bool: return sh.size() >= BIG and last_big.has(sh)):
				continue
		if can_place_all(board, shapes, budget):
			_shuffle(rng, shapes)  # kurtarıcı hep ilk yuvada durmasın
			return _colored(rng, shapes)
	# Yedek: en küçük sığan parçalardan el (her biri yine tek başına sığar).
	fitting.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.shape.size() < y.shape.size())
	shapes.clear()
	for i in 3:
		shapes.append(fitting[mini(i, fitting.size() - 1)].shape)
	return _colored(rng, shapes)


## Şu an tahtaya sığan şekiller: [{shape, weight, fit, clears}].
## fit: şeklin tahtadaki en iyi yerinin uyumu. Çizgi tamamlıyorsa 1 + 0.5 × çizgi;
## yoksa çevresinin ne kadarının dolu hücre ya da duvar olduğu (0..1, boşluğa tam oturan = 1).
## weight: temel ağırlık × (FIT_BASE + FIT_GAIN × fit²) — tahtaya uyan şekil daha sık gelir.
static func analyze(board: BoardModel) -> Array:
	_ensure_pool()
	_ensure_masks()
	var bits := board_bits(board)
	var out: Array = []
	for e: Dictionary in pool:
		var shape: Array = e.shape
		var masks := _placements(shape)
		var info: Array = _borders(shape)
		var borders: PackedInt64Array = info[0]
		var walls: PackedInt32Array = info[1]
		var best := -1.0
		var clears := false
		for k in masks.size():
			var m: int = masks[k]
			if bits & m != 0:
				continue
			var nb := bits | m
			var lines := 0
			for lm in _line_masks:
				if nb & lm == lm:
					lines += 1
			var q: float
			if lines > 0:
				clears = true
				q = 1.0 + 0.5 * lines
			else:
				var perim := _popcount(borders[k]) + walls[k]
				q = float(_popcount(borders[k] & bits) + walls[k]) / maxf(perim, 1.0)
			best = maxf(best, q)
		if best >= 0.0:
			out.append({"shape": shape, "fit": best, "clears": clears,
				"weight": e.weight * (FIT_BASE + FIT_GAIN * best * best)})
	return out


## Her konum için: parçanın çevresindeki tahta içi hücreler (maske) ve duvara değen kenar sayısı.
static var _border_cache := {}


static func _borders(shape: Array) -> Array:
	if _border_cache.has(shape):
		return _border_cache[shape]
	var n := BoardModel.SIZE
	var sz := size_of(shape)
	var own := {}
	for c: Vector2i in shape:
		own[c] = true
	var borders := PackedInt64Array()
	var walls := PackedInt32Array()
	for y in n - sz.y + 1:
		for x in n - sz.x + 1:
			var m := 0
			var w := 0
			for c: Vector2i in shape:
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = c + d
					if own.has(q):
						continue
					var g := Vector2i(x, y) + q
					if g.x < 0 or g.y < 0 or g.x >= n or g.y >= n:
						w += 1
					else:
						m |= 1 << (g.y * n + g.x)
			borders.append(m)
			walls.append(w)
	_border_cache[shape] = [borders, walls]
	return _border_cache[shape]


static func _popcount(v: int) -> int:
	var c := 0
	while v != 0:
		v &= v - 1
		c += 1
	return c


const FIT_BASE := 0.35   # hiç uymayan şeklin ağırlık çarpanı
const FIT_GAIN := 1.6    # uyum arttıkça eklenen (fit 1 = boşluğa tam oturuyor, fit 1.5+ = çizgi siliyor)
const GENTLE_HANDS := 2      # ilk bu kadar elde dev parça yok
const GENTLE_MAX := 5        # nazik ellerde 5 ve fazla hücreli şekil (1x5, büyük L, 2x3, 3x3) yok
const BIG := 6               # bu kadar ve fazla hücreli şekil "dev" sayılır: arka arkaya iki elde gelmez
const MUST_HELP_FILL := 0.5  # tahta bu kadar doluysa elde kurtarıcı garanti
const DRY_BONUS := 0.08      # 2 hamleden uzun kuraklıkta her hamle kurtarıcı olasılığına eklenir
const HELP_CAP := 0.85


static func _has_duplicate(shapes: Array) -> bool:
	for i in shapes.size():
		for j in range(i + 1, shapes.size()):
			if shapes[i] == shapes[j]:
				return true
	return false


static func _shuffle(rng: RandomNumberGenerator, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


const DEAL_ATTEMPTS := 40
const HELP_MIN := 0.15   # boş tahtada kurtarıcı parça olasılığı
const HELP_MAX := 0.7    # dolu tahtada
const SEARCH_BUDGET := 1500  # tek elin çözülebilirlik aramasında en çok bu kadar yerleştirme
const DEAL_BUDGET := 5000    # bir dağıtımın bütün denemelerinde toplam


static func board_fill(board: BoardModel) -> float:
	var n := 0
	for v in board.cells:
		if v != BoardModel.EMPTY:
			n += 1
	return float(n) / board.cells.size()


## Tahtada en az bir çizgiyi tamamlayabilen şekiller.
## Hızlı yol: tahta kopyalanmaz; bir satırın boş hücre sayısı, parçanın o satıra koyduğu hücre
## sayısına eşitse o satır tamamlanır (sütun için de aynı).
static func helpful_shapes(board: BoardModel) -> Array:
	_ensure_pool()
	var n := BoardModel.SIZE
	var row_empty := PackedInt32Array()
	var col_empty := PackedInt32Array()
	row_empty.resize(n)
	col_empty.resize(n)
	for y in n:
		for x in n:
			if board.cells[y * n + x] == BoardModel.EMPTY:
				row_empty[y] += 1
				col_empty[x] += 1
	var out: Array = []
	for e: Dictionary in pool:
		var shape: Array = e.shape
		var sz := size_of(shape)
		var rows := PackedInt32Array()
		var cols := PackedInt32Array()
		rows.resize(sz.y)
		cols.resize(sz.x)
		for c: Vector2i in shape:
			rows[c.y] += 1
			cols[c.x] += 1
		var found := false
		for y in n - sz.y + 1:
			for x in n - sz.x + 1:
				if found:
					break
				var o := Vector2i(x, y)
				if not board.can_place(shape, o):
					continue
				for r in sz.y:
					if rows[r] > 0 and rows[r] == row_empty[y + r]:
						found = true
				for k in sz.x:
					if cols[k] > 0 and cols[k] == col_empty[x + k]:
						found = true
		if found:
			out.append(shape)
	return out


## Şekillerin hepsi bir sırayla tahtaya konabilir mi? (Aradaki çizgi silmeleri uygulanır.)
## budget: [kalan] — verilirse paylaşılır ve azaltılır; tek denemede en çok SEARCH_BUDGET harcanır.
## Arama 64 bitlik maskelerle yapılır: hücre (x, y) = bit y*8+x; sığma = (tahta & maske) == 0.
static func can_place_all(board: BoardModel, shapes: Array, budget: Array = []) -> bool:
	_ensure_masks()
	var local := [SEARCH_BUDGET if budget.is_empty() else mini(SEARCH_BUDGET, budget[0])]
	var start: int = local[0]
	var lists: Array = shapes.map(func(sh: Array) -> PackedInt64Array: return _placements(sh))
	var ok := _search(board_bits(board), lists, local)
	if not budget.is_empty():
		budget[0] -= start - maxi(local[0], 0)
	return ok


static var _mask_cache := {}  # şekil -> o şeklin bütün konumlarının maskeleri
static var _line_masks := PackedInt64Array()  # 8 satır + 8 sütun


static func _ensure_masks() -> void:
	if not _line_masks.is_empty():
		return
	var n := BoardModel.SIZE
	for y in n:
		var m := 0
		for x in n:
			m |= 1 << (y * n + x)
		_line_masks.append(m)
	for x in n:
		var m := 0
		for y in n:
			m |= 1 << (y * n + x)
		_line_masks.append(m)


static func _placements(shape: Array) -> PackedInt64Array:
	if _mask_cache.has(shape):
		return _mask_cache[shape]
	var n := BoardModel.SIZE
	var sz := size_of(shape)
	var out := PackedInt64Array()
	for y in n - sz.y + 1:
		for x in n - sz.x + 1:
			var m := 0
			for c: Vector2i in shape:
				m |= 1 << ((y + c.y) * n + x + c.x)
			out.append(m)
	_mask_cache[shape] = out
	return out


static func board_bits(board: BoardModel) -> int:
	var bits := 0
	for i in board.cells.size():
		if board.cells[i] != BoardModel.EMPTY:
			bits |= 1 << i
	return bits


static func _search(bits: int, lists: Array, budget: Array) -> bool:
	if lists.size() == 1:
		for m in lists[0]:
			if bits & m == 0:
				return true
		return false
	var tried := {}
	for i in lists.size():
		var masks: PackedInt64Array = lists[i]
		if tried.has(masks):
			continue
		tried[masks] = true
		var rest := lists.duplicate()
		rest.remove_at(i)
		for m in masks:
			if bits & m != 0:
				continue
			budget[0] -= 1
			if budget[0] < 0:
				return false
			var nb := bits | m
			var full := 0
			for lm in _line_masks:
				if nb & lm == lm:
					full |= lm
			if _search(nb & ~full, rest, budget):
				return true
	return false


static func _weighted(rng: RandomNumberGenerator, entries: Array) -> Array:
	var total := 0.0
	for e: Dictionary in entries:
		total += e.weight
	var r := rng.randf() * total
	for e: Dictionary in entries:
		r -= e.weight
		if r <= 0.0:
			return e.shape
	return entries.back().shape


static func _colored(rng: RandomNumberGenerator, shapes: Array) -> Array:
	var colors := range(COLOR_COUNT)
	for i in range(colors.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = colors[i]
		colors[i] = colors[j]
		colors[j] = t
	var hand: Array = []
	for i in shapes.size():
		hand.append({"shape": shapes[i], "color": colors[i]})
	return hand
