extends RefCounted
## シミュレーション用の自動操縦。手牌と場の牌から、方針に沿って次のウェーブへ持っていく牌を選ぶ。
## 今ある牌だけを見て選び、山に残った牌の枚数までは読まない。

## 方針。fast: いちばん早い完成（完成後は火力が上がるときだけ替える）
## flush: 1種類と字牌だけにする（染め手） / triplets: 同じ牌3枚を集める（対々和）
const GOALS: Array[String] = ["fast", "flush", "triplets"]


## 次のウェーブへ持っていく牌を、武器の枠に並べた順で返す。完成していれば14枚、していなければ13枚。
static func choose(tiles: Array[int], goal: String) -> Array[int]:
	var core := _core(tiles, goal)
	var plan := _best_plan(core, goal != "triplets")
	if not plan["complete"].is_empty():
		return plan["complete"]
	var melds: Array = plan["melds"]
	var loose: Array[int] = []
	for tile in plan["partials"] + plan["singles"]:
		loose.append(tile)
	loose = loose.slice(0, TileHand.HAND_SIZE - melds.size() * TileHand.MELD_SIZE)
	# 空きがあれば、方針に合わない牌でも火力の足しになる組から入れる
	var rest := _remove(tiles, core)
	var filler := _best_plan(rest, true)
	var room := TileHand.HAND_SIZE - melds.size() * TileHand.MELD_SIZE - loose.size()
	var unused: Array[int] = []
	for meld in filler["melds"]:
		if room >= TileHand.MELD_SIZE:
			melds.append(meld)
			room -= TileHand.MELD_SIZE
		else:
			unused.append_array(meld)
	for tile in filler["partials"] + filler["singles"]:
		unused.append(tile)
	loose.append_array(unused.slice(0, room))
	loose.sort()
	return _arrange(melds, loose)


## 始めの武器の弾が、敵1体にすべて当たったときの1分あたりのダメージ（クリティカルは平均で含め、毒・貫通・射程・守りは含めない）。
static func dpm(hand: TileHand) -> float:
	var total := 0.0
	for weapon in HandWeapons.list(hand, Weapon.START):
		var stats := Stats.calculate(weapon["effects"])
		var shots: float = stats["speed"] * 10.0 / Stage.ACTION_GAUGE * weapon["rate"] * (weapon["count"] + stats["projectile_count"] - 1.0)
		var crit: float = 1.0 + minf(stats["crit_chance"] / 100.0, 1.0) * (stats["crit_damage"] / 100.0 - 1.0)
		total += stats["attack"] * weapon["power"] * shots * crit
	return total * 60.0


## 方針に合う牌。染め手なら、いちばん多い種類と字牌。
static func _core(tiles: Array[int], goal: String) -> Array[int]:
	if goal != "flush":
		return tiles.duplicate()
	var suits := tiles.map(Tile.suit)
	var best := "m"
	for suit in ["p", "s"]:
		if suits.count(suit) > suits.count(best):
			best = suit
	return tiles.filter(func(tile: int): return Tile.suit(tile) in [best, "z"])


## 組の取り方をすべて試し、いちばん良いものを返す。
## complete: 完成した14枚（なければ空） / melds: 組 / partials: 組やペアになりかけの牌 / singles: 残り
static func _best_plan(tiles: Array[int], allow_runs: bool) -> Dictionary:
	var best := {"score": -INF, "complete": [] as Array[int], "melds": [], "partials": [], "singles": []}
	_search(Tile.counts(tiles), 0, [], allow_runs, best)
	return best


static func _search(counts: Array[int], from: int, melds: Array, allow_runs: bool, best: Dictionary) -> void:
	_evaluate(counts, melds, allow_runs, best)
	if melds.size() == TileHand.MELD_SLOTS:
		return
	for tile in range(from, Tile.KINDS):
		if counts[tile] == 0:
			continue
		var options := []
		if counts[tile] >= 3:
			options.append([tile, tile, tile])
		if allow_runs and Tile.can_start_run(tile) and counts[tile + 1] > 0 and counts[tile + 2] > 0:
			options.append([tile, tile + 1, tile + 2])
		for meld in options:
			for used in meld:
				counts[used] -= 1
			_search(counts, tile, melds + [meld], allow_runs, best)
			for used in meld:
				counts[used] += 1


static func _evaluate(counts: Array[int], melds: Array, allow_runs: bool, best: Dictionary) -> void:
	if melds.size() == TileHand.MELD_SLOTS:
		for tile in Tile.KINDS:
			if counts[tile] >= 2:
				var hand := TileHand.new()
				hand.deal(_arrange(melds, [tile, tile]))
				var score := 1000000.0 + dpm(hand)
				if score > best["score"]:
					best["score"] = score
					best["complete"] = hand.tiles
	if not best["complete"].is_empty():
		return
	var left := counts.duplicate()
	var partials := []
	var pairs := 0
	for tile in Tile.KINDS:
		if left[tile] >= 2:
			partials.append([tile, tile])
			left[tile] -= 2
			pairs += 1
	if allow_runs:
		for gap in [1, 2]:
			for tile in Tile.HONOR_START - gap:
				if left[tile] > 0 and left[tile + gap] > 0 and Tile.suit(tile) == Tile.suit(tile + gap):
					partials.append([tile, tile + gap])
					left[tile] -= 1
					left[tile + gap] -= 1
	# 組を最優先し、次に組になりかけの数、ペアの有無、同じ牌3枚の数の順に見る
	var triplets := melds.filter(func(meld: Array): return meld[0] == meld[1]).size()
	var useful := mini(partials.size(), TileHand.MELD_SLOTS - melds.size() + 1)
	var score := melds.size() * 100.0 + useful * 10.0 + mini(pairs, 1) * 5.0 + triplets
	if score <= best["score"]:
		return
	best["score"] = score
	best["melds"] = melds.duplicate()
	best["partials"] = partials.reduce(func(all: Array, pair: Array): return all + pair, [])
	var singles := []
	for tile in Tile.KINDS:
		for i in left[tile]:
			singles.append(tile)
	best["singles"] = singles


static func _arrange(melds: Array, loose: Array) -> Array[int]:
	var result: Array[int] = []
	for meld in melds:
		result.append_array(meld)
	result.append_array(loose)
	return result


static func _remove(tiles: Array[int], removed: Array[int]) -> Array[int]:
	var result := tiles.duplicate()
	for tile in removed:
		result.erase(tile)
	return result
