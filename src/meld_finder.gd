class_name MeldFinder
extends RefCounted
## 手牌（未完成でもよい）を、3枚組と余りに分ける。
## 組の数がいちばん多い分け方を選ぶ。同じなら余りにペアがある方（完成形に近い）、それも同じなら同じ牌3枚が多い方。


## {"melds": [{"kind": "run"（連番）/ "triplet"（同じ牌3枚）, "tile": いちばん小さい牌}], "rest": 余りの牌} を返す。
static func find(tiles: Array[int]) -> Dictionary:
	var best := {"score": -1}
	_search(Tile.counts(tiles), 0, [], best)
	var rest: Array[int] = []
	for tile in Tile.KINDS:
		for i in best["counts"][tile]:
			rest.append(tile)
	return {"melds": best["melds"], "rest": rest}


## 組に含まれる牌。
static func tiles_of(meld: Dictionary) -> Array[int]:
	var tile: int = meld["tile"]
	if meld["kind"] == "run":
		return [tile, tile + 1, tile + 2]
	return [tile, tile, tile]


## 3枚の牌がどの組になっているか。"run"（連番）/ "triplet"（同じ牌3枚）/ ""（組でない）。
static func kind_of(tiles: Array[int]) -> String:
	if tiles.size() != 3:
		return ""
	var sorted := tiles.duplicate()
	sorted.sort()
	for kind in ["triplet", "run"]:
		if kind == "run" and not Tile.can_start_run(sorted[0]):
			continue
		if tiles_of({"kind": kind, "tile": sorted[0]}) == sorted:
			return kind
	return ""


## tile 以降の牌の使い方をすべて試し、いちばんよい分け方を best に入れる。counts には余りが残る。
static func _search(counts: Array[int], tile: int, melds: Array, best: Dictionary) -> void:
	while tile < Tile.KINDS and counts[tile] == 0:
		tile += 1
	if tile == Tile.KINDS:
		var score := _score(counts, melds)
		if score > best["score"]:
			best.merge({"score": score, "counts": counts, "melds": melds}, true)
		return
	for triplets in range(counts[tile] / 3, -1, -1):
		var max_runs := 0
		if Tile.can_start_run(tile):
			max_runs = mini(counts[tile] - triplets * 3, mini(counts[tile + 1], counts[tile + 2]))
		for runs in range(max_runs, -1, -1):
			var rest := counts.duplicate()
			var found := melds.duplicate()
			rest[tile] -= triplets * 3 + runs
			for i in triplets:
				found.append({"kind": "triplet", "tile": tile})
			for i in runs:
				rest[tile + 1] -= 1
				rest[tile + 2] -= 1
				found.append({"kind": "run", "tile": tile})
			_search(rest, tile + 1, found, best)


static func _score(rest: Array[int], melds: Array) -> int:
	var triplets := melds.filter(func(m: Dictionary): return m["kind"] == "triplet").size()
	var has_pair := rest.any(func(count: int): return count >= 2)
	return melds.size() * 10000 + (1000 if has_pair else 0) + triplets
