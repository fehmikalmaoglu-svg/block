extends SceneTree
## Dağıtım dengesi ölçümü: açgözlü bir oyuncu N oyunu sonuna kadar oynar, oyun uzunluğunu yazar.
##   godot --headless --path . -s tests/tools/sim.gd -- [oyun_sayısı=200] [iyi|sıradan] [yeni|eski]
## Oyuncu insan gibi düşünür: çizgi silen hamleyi seçer, yoksa parçayı boşluğa en iyi oturan yere koyar.

const MAX_MOVES := 600
var casual := false  # sıradan oyuncu: silebiliyorsa siler, yoksa rastgele uygun bir yere koyar
var _rng := RandomNumberGenerator.new()
var old_deal := false  # karşılaştırma için eski dağıtım (yalnız "en az biri sığsın")


func _init() -> void:
	var n := 200
	if OS.get_cmdline_user_args().size() > 0:
		n = int(OS.get_cmdline_user_args()[0])
	casual = OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] != "iyi"
	_rng.seed = 99
	old_deal = OS.get_cmdline_user_args().size() > 2 and OS.get_cmdline_user_args()[2] == "eski"
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var moves_list: Array[int] = []
	var scores: Array[int] = []
	var t0 := Time.get_ticks_msec()
	for g in n:
		var r := _play(rng)
		moves_list.append(r[0])
		scores.append(r[1])
	moves_list.sort()
	scores.sort()
	var early := moves_list.filter(func(m: int) -> bool: return m < 30).size()
	print("[%s] oyun: %d  hamle ort: %.1f  medyan: %d  en kısa: %d  30 hamleden kısa: %%%d  skor medyan: %d  (%.1f sn)" % [
		("sıradan" if casual else "iyi") + (" / eski" if old_deal else " / yeni"), n, _avg(moves_list), moves_list[n / 2], moves_list[0], early * 100 / n, scores[n / 2],
		(Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _avg(a: Array[int]) -> float:
	var s := 0
	for v in a:
		s += v
	return float(s) / a.size()


func _play(rng: RandomNumberGenerator) -> Array:
	var b := BoardModel.new()
	var moves := 0
	var score := 0
	var streak := 0
	var since := 0
	var hand_no := 0
	var last: Array = []
	while moves < MAX_MOVES:
		var hand: Array = _deal_old(rng, b) if old_deal else PieceShapes.deal(rng, b, {"hand_no": hand_no, "dry": since, "last": last})
		hand_no += 1
		last = hand.map(func(h: Dictionary) -> Array: return h.shape)
		var left := hand.duplicate()
		while not left.is_empty():
			var best := _best_move(b, left)
			if best.is_empty():
				return [moves, score]
			var p: Dictionary = left[best.i]
			left.remove_at(best.i)
			b.place(p.shape, best.o, p.color)
			moves += 1
			score += p.shape.size()
			var lines := b.full_lines()
			var k := BoardModel.line_count(lines)
			if k > 0:
				streak += 1
				since = 0
				score += BoardModel.line_points(k, streak)
				b.clear_lines(lines)
			else:
				since += 1
				if since >= 3:
					streak = 0
	return [moves, score]


func _best_move(b: BoardModel, left: Array) -> Dictionary:
	var best := {}
	var best_v := -INF
	for i in left.size():
		var shape: Array = left[i].shape
		for y in BoardModel.SIZE:
			for x in BoardModel.SIZE:
				var o := Vector2i(x, y)
				if not b.can_place(shape, o):
					continue
				var v := float(BoardModel.line_count(b.lines_if_placed(shape, o))) * 100.0
				v += _rng.randf() * 10.0 if casual else _snug(b, shape, o) + shape.size() * 0.5
				if v > best_v:
					best_v = v
					best = {"i": i, "o": o}
	return best


## Parçanın çevresindeki dolu hücre / duvar sayısı: boşluğa oturan yer daha iyidir.
func _snug(b: BoardModel, shape: Array, o: Vector2i) -> float:
	var own := {}
	for c: Vector2i in shape:
		own[o + c] = true
	var n := 0
	for c: Vector2i in shape:
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = o + c + d
			if own.has(q):
				continue
			if q.x < 0 or q.y < 0 or q.x >= BoardModel.SIZE or q.y >= BoardModel.SIZE or b.get_at(q) != BoardModel.EMPTY:
				n += 1
	return n


## Eski dağıtım: 30 denemede en az bir parçası sığan rastgele el.
func _deal_old(rng: RandomNumberGenerator, b: BoardModel) -> Array:
	var hand: Array = []
	for attempt in 30:
		hand.clear()
		for i in 3:
			hand.append({"shape": PieceShapes.random_shape(rng), "color": i})
		if hand.any(func(p: Dictionary) -> bool: return b.can_fit_anywhere(p.shape)):
			return hand
	return hand
