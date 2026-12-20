class_name MeldFinder
extends RefCounted
## 3枚組を見分ける。組は連番（同じ種類で、左から小さい順に続いた3枚）か、同じ牌3枚。


## 3枚の牌がどの組になっているか。"run"（連番）/ "triplet"（同じ牌3枚）/ ""（組でない）。
static func kind_of(tiles: Array[int]) -> String:
	if tiles.size() != 3:
		return ""
	var first := tiles[0]
	if tiles == [first, first, first]:
		return "triplet"
	if Tile.can_start_run(first) and tiles == [first, first + 1, first + 2]:
		return "run"
	return ""


## 重ならない組の選び方（0〜max_melds 個）をすべて試し、そのたびに visit(組の並び, 残りの牌の番号ごとの枚数) を呼ぶ。
## 渡す配列は使い回すので、残すときは複製する。
static func each_choice(tiles: Array[int], max_melds: int, allow_runs: bool, visit: Callable) -> void:
	_choose(Tile.counts(tiles), 0, [], max_melds, allow_runs, visit)


static func _choose(counts: Array[int], from: int, melds: Array, max_melds: int, allow_runs: bool, visit: Callable) -> void:
	visit.call(melds, counts)
	if melds.size() == max_melds:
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
			_choose(counts, tile, melds + [meld], max_melds, allow_runs, visit)
			for used in meld:
				counts[used] += 1
