class_name HandJudge
extends RefCounted
## 手牌が完成形（和了の形）かを判定する。
## 完成形は「3枚組4つとペア1つ」か「違うペア7組（七対子）」。国士無双はまだ扱わない。

const HAND_SIZE := 14
const SEVEN_PAIRS := 7


static func is_complete(tiles: Array[int]) -> bool:
	if tiles.size() != HAND_SIZE:
		return false
	var counts := _count(tiles)
	return _is_seven_pairs(counts) or _is_melds_and_pair(counts)


## 牌の番号ごとの枚数。
static func _count(tiles: Array[int]) -> Array[int]:
	var counts: Array[int] = []
	counts.resize(Tile.KINDS)
	counts.fill(0)
	for tile in tiles:
		counts[tile] += 1
	return counts


static func _is_seven_pairs(counts: Array[int]) -> bool:
	return counts.count(2) == SEVEN_PAIRS


## ペアの候補を1つずつ抜き、残りがすべて3枚組に分けられるものを探す。
static func _is_melds_and_pair(counts: Array[int]) -> bool:
	for tile in Tile.KINDS:
		if counts[tile] < 2:
			continue
		var rest := counts.duplicate()
		rest[tile] -= 2
		if _is_all_melds(rest):
			return true
	return false


## 番号の小さい牌から順に3枚組を抜いていき、余りが出なければ true。
## いちばん小さい牌は、同じ牌3枚か、自分から始まる連番でしか使えない。同じ連番3つは同じ牌3枚が3つと
## 同じことなので、3枚あれば先に同じ牌3枚として抜いてよい。counts は書き換える。
static func _is_all_melds(counts: Array[int]) -> bool:
	for tile in Tile.KINDS:
		var runs := counts[tile] % 3
		if runs == 0:
			continue
		if not Tile.can_start_run(tile) or counts[tile + 1] < runs or counts[tile + 2] < runs:
			return false
		counts[tile + 1] -= runs
		counts[tile + 2] -= runs
	return true
