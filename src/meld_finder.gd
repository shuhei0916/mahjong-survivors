class_name MeldFinder
extends RefCounted
## 3枚組を見分ける。組は連番（同じ種類の続いた3枚）か、同じ牌3枚。


## 3枚の牌がどの組になっているか。"run"（連番）/ "triplet"（同じ牌3枚）/ ""（組でない）。
static func kind_of(tiles: Array[int]) -> String:
	if tiles.size() != 3:
		return ""
	var sorted := tiles.duplicate()
	sorted.sort()
	var first: int = sorted[0]
	if sorted == [first, first, first]:
		return "triplet"
	if Tile.can_start_run(first) and sorted == [first, first + 1, first + 2]:
		return "run"
	return ""


## 2枚のとき、あと1枚で組になる牌（麻雀の「待ち」）。
static func waits(tiles: Array[int]) -> Array[int]:
	var result: Array[int] = []
	if tiles.size() != 2:
		return result
	for tile in Tile.KINDS:
		var filled := tiles.duplicate()
		filled.append(tile)
		if kind_of(filled) != "":
			result.append(tile)
	return result
