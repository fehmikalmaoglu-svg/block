extends SceneTree
## Mantık testleri. Çalıştırma:
##   godot --headless --path . -s tests/run_tests.gd
## Hata varsa çıkış kodu 1 olur.

var failures := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)


func _init() -> void:
	test_place_and_bounds()
	test_row_and_col_clear()
	test_cross_clear_unique()
	test_lines_if_placed_no_mutation()
	test_fit_anywhere()
	test_points()
	test_shape_pool()
	test_deal()
	print("%d kontrol, %d hata" % [checks, failures])
	quit(1 if failures > 0 else 0)


func test_place_and_bounds() -> void:
	var b := BoardModel.new()
	var dom := [Vector2i(0, 0), Vector2i(1, 0)]
	check(b.can_place(dom, Vector2i(6, 0)), "sağ kenara sığmalı")
	check(not b.can_place(dom, Vector2i(7, 0)), "sağdan taşmamalı")
	check(not b.can_place(dom, Vector2i(-1, 0)), "soldan taşmamalı")
	check(not b.can_place(dom, Vector2i(0, 8)), "alttan taşmamalı")
	b.place(dom, Vector2i(3, 3), 2)
	check(b.get_at(Vector2i(4, 3)) == 2, "renk yazılmalı")
	check(not b.can_place(dom, Vector2i(2, 3)), "dolu hücreye konmamalı")


func test_row_and_col_clear() -> void:
	var b := BoardModel.new()
	var i4 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	b.place(i4, Vector2i(0, 5), 0)
	check(BoardModel.line_count(b.full_lines()) == 0, "yarım satır silinmemeli")
	b.place(i4, Vector2i(4, 5), 1)
	var lines := b.full_lines()
	check(lines.rows == [5] and lines.cols.is_empty(), "satır 5 dolu olmalı")
	var cleared := b.clear_lines(lines)
	check(cleared.size() == 8, "8 hücre silinmeli")
	check(b.is_empty_board(), "tahta boşalmalı")
	var v4 := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]
	b.place(v4, Vector2i(2, 0), 0)
	b.place(v4, Vector2i(2, 4), 0)
	check(b.full_lines().cols == [2], "sütun 2 dolu olmalı")


func test_cross_clear_unique() -> void:
	var b := BoardModel.new()
	for i in 8:
		b.place([Vector2i(0, 0)], Vector2i(i, 3), 0)
		if i != 3:
			b.place([Vector2i(0, 0)], Vector2i(3, i), 0)
	var lines := b.full_lines()
	check(BoardModel.line_count(lines) == 2, "satır + sütun = 2 çizgi")
	check(b.clear_lines(lines).size() == 15, "kesişim bir kez sayılmalı (15 hücre)")


func test_lines_if_placed_no_mutation() -> void:
	var b := BoardModel.new()
	for x in 7:
		b.place([Vector2i(0, 0)], Vector2i(x, 0), 0)
	var before := b.cells.duplicate()
	var lines := b.lines_if_placed([Vector2i(0, 0)], Vector2i(7, 0))
	check(lines.rows == [0], "önizleme satırı bulmalı")
	check(b.cells == before, "önizleme tahtayı değiştirmemeli")


func test_fit_anywhere() -> void:
	var b := BoardModel.new()
	var sq3 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
	check(b.can_fit_anywhere(sq3), "boş tahtaya 3x3 sığar")
	# Dama tahtası deseni: hiçbir 2'li parça sığmaz, tekli sığar
	for y in 8:
		for x in 8:
			if (x + y) % 2 == 0:
				b.place([Vector2i(0, 0)], Vector2i(x, y), 0)
	check(not b.can_fit_anywhere([Vector2i(0, 0), Vector2i(1, 0)]), "dama desenine 2'li sığmaz")
	check(b.can_fit_anywhere([Vector2i(0, 0)]), "dama desenine tekli sığar")


func test_points() -> void:
	check(BoardModel.line_points(0, 1) == 0, "0 çizgi 0 puan")
	check(BoardModel.line_points(1, 1) == 10, "1 çizgi 10")
	check(BoardModel.line_points(2, 1) == 30, "2 çizgi 30")
	check(BoardModel.line_points(3, 1) == 60, "3 çizgi 60")
	check(BoardModel.line_points(1, 3) == 30, "seri 3, 1 çizgi: 10 + 20")


func test_shape_pool() -> void:
	PieceShapes._ensure_pool()
	var pool := PieceShapes.pool
	check(pool.size() > 30, "en az 30 varyasyon olmalı (bulunan %d)" % pool.size())
	var seen := []
	for e: Dictionary in pool:
		var s: Array = e.shape
		check(not seen.has(s), "tekrar eden şekil: %s" % [s])
		seen.append(s)
		check(s == PieceShapes.normalize(s), "normalize edilmemiş şekil")
		var sz := PieceShapes.size_of(s)
		check(sz.x <= 5 and sz.y <= 5, "şekil 5x5'i aşmamalı")
		check(e.weight > 0.0, "ağırlık pozitif olmalı")
	# Bilinen sayılar: tekli 1, I2 2, I3 2, I4 2, I5 2, kare 1, 3x3 1, 2x3 2, V3 4, L/J 8, T 4, S/Z 4, V5 4 = 37
	check(pool.size() == 37, "37 varyasyon beklenir (bulunan %d)" % pool.size())


func test_deal() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var b := BoardModel.new()
	for n in 200:
		var hand := PieceShapes.deal(rng, b)
		check(hand.size() == 3, "el 3 parça olmalı")
		var colors := {}
		for p: Dictionary in hand:
			colors[p.color] = true
			check(p.color >= 0 and p.color < 7, "renk aralıkta olmalı")
		check(colors.size() == 3, "eldeki renkler farklı olmalı")
	# Aynı tohum aynı eli verir
	var r1 := RandomNumberGenerator.new()
	r1.seed = 99
	var r2 := RandomNumberGenerator.new()
	r2.seed = 99
	check(str(PieceShapes.deal(r1, b)) == str(PieceShapes.deal(r2, b)), "aynı tohum aynı el")
	# Neredeyse dolu tahtada da sığan en az bir parça bulunmalı (tekli hep sığar)
	var full := BoardModel.new()
	for y in 8:
		for x in 8:
			if not (x == 0 and y == 0):
				full.place([Vector2i(0, 0)], Vector2i(x, y), 0)
	var found := false
	for n in 20:
		var hand := PieceShapes.deal(rng, full)
		if hand.any(func(p: Dictionary) -> bool: return full.can_fit_anywhere(p.shape)):
			found = true
	check(found, "tek boşlukta tekli parça çıkabilmeli")

	# Yeni kural: dağıtılan elin üç parçası da sırayla konabilmeli (yarı dolu rastgele tahtalarda)
	var solvable := 0
	var each_fits := true
	for n in 40:
		var rb := BoardModel.new()
		for k in 30:
			var sh := PieceShapes.random_shape(rng)
			var o := Vector2i(rng.randi_range(0, 7), rng.randi_range(0, 7))
			if rb.can_place(sh, o):
				rb.place(sh, o, 0)
		rb.clear_lines(rb.full_lines())
		var hand := PieceShapes.deal(rng, rb)
		if PieceShapes.can_place_all(rb, hand.map(func(p: Dictionary) -> Array: return p.shape)):
			solvable += 1
		for p: Dictionary in hand:
			if not rb.can_fit_anywhere(p.shape):
				each_fits = false
	check(solvable >= 38, "dağıtılan el çözülebilir olmalı (%d/40)" % solvable)
	check(each_fits, "dağıtılan her parça geldiği anda tek başına sığar")
	# can_place_all: tek boş satıra iki tane 1x5 sığmaz, bir tane sığar
	var row := BoardModel.new()
	for y in 8:
		for x in 8:
			if y != 0:
				row.place([Vector2i(0, 0)], Vector2i(x, y), 0)
	var line5: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
	var line3: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	check(PieceShapes.can_place_all(row, [line5, line3]), "1x5 + 1x3 boş satırı doldurur (silme sonrası yer açılır)")
	# İlk 1x5 beş sütunu tamamlar, silinince ikincisine yer açılır: arama silmeleri hesaba katar.
	check(PieceShapes.can_place_all(row, [line5, line5]), "silme sonrası ikinci 1x5 de sığar")
	var square3: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
	check(not PieceShapes.can_place_all(row, [square3]), "tek boş satıra 3x3 tek başına sığmaz")
	check(PieceShapes.can_place_all(row, [square3, line3]), "önce 1x3 konunca açılan sütunlara 3x3 sığar")
	# Nazik başlangıç: ilk iki elde 5+ hücreli şekil yok; elde aynı şekil iki kez yok
	var gentle_ok := true
	var dup_ok := true
	for n in 60:
		var hand := PieceShapes.deal(rng, BoardModel.new(), {"hand_no": n % 2, "dry": 0, "last": []})
		for p: Dictionary in hand:
			if p.shape.size() >= PieceShapes.GENTLE_MAX:
				gentle_ok = false
		if hand[0].shape == hand[1].shape or hand[0].shape == hand[2].shape or hand[1].shape == hand[2].shape:
			dup_ok = false
	check(gentle_ok, "ilk iki elde dev parça gelmez")
	check(dup_ok, "elde aynı şekil iki kez olmaz")
	# Yarıdan dolu tahtada elde en az bir kurtarıcı olur
	var half := BoardModel.new()
	for y in 5:
		for x in 7:
			half.place([Vector2i(0, 0)], Vector2i(x, y), 0)
	var helpers := PieceShapes.helpful_shapes(half)
	var rescue_ok := true
	for n in 30:
		var hand := PieceShapes.deal(rng, half, {"hand_no": 9})
		if not hand.any(func(p: Dictionary) -> bool: return helpers.has(p.shape)):
			rescue_ok = false
	check(rescue_ok, "yarıdan dolu tahtada elde kurtarıcı garanti")
	# Kurtarıcı şekiller: 7/8 dolu satırı tekli tamamlar
	var near := BoardModel.new()
	for x in 7:
		near.place([Vector2i(0, 0)], Vector2i(x, 3), 0)
	check(PieceShapes.helpful_shapes(near).has([Vector2i(0, 0)]), "tekli parça satırı tamamlayan kurtarıcıdır")
