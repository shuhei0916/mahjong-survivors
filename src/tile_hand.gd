class_name TileHand
extends RefCounted
## プレイヤーが持っている牌。武器になる枠が4つ（3枚組を揃えると強い）、ペアの枠が1つ、残りを置く控えがある。
## どの場所の牌も番号順に並べておく。

## 場所の番号。0〜3 は武器の枠
const MELD_SLOTS := 4
const PAIR := 4
const BENCH := 5
const MELD_SIZE := 3
const PAIR_SIZE := 2
## ランの始めに配られる枚数（本物の麻雀と同じ）
const DEAL_SIZE := 13

## 場所ごとの牌（中身は Array[int]）
var areas: Array[Array] = []


func _init() -> void:
	for i in BENCH + 1:
		areas.append([] as Array[int])


## 枠に入る枚数。控えに上限はない。
static func capacity(area: int) -> int:
	if area == BENCH:
		return 1 << 30
	return PAIR_SIZE if area == PAIR else MELD_SIZE


func gain(tiles: Array[int]) -> void:
	for tile in tiles:
		_put(tile, BENCH)


## tile を from から to へ動かす。to がいっぱいなら、落とした先の牌 onto と入れ替える。動かせなければ false。
func move(tile: int, from: int, to: int, onto := -1) -> bool:
	if from == to or not areas[from].has(tile):
		return false
	if areas[to].size() >= capacity(to):
		if not areas[to].has(onto):
			return false
		areas[to].erase(onto)
		_put(onto, from)
	areas[from].erase(tile)
	_put(tile, to)
	return true


## 武器の枠4つとペアの枠がすべて揃っているか（和了の形）。
func is_complete() -> bool:
	for i in MELD_SLOTS:
		if MeldFinder.kind_of(areas[i]) == "":
			return false
	return has_pair()


func has_pair() -> bool:
	var pair := areas[PAIR]
	return pair.size() == PAIR_SIZE and pair[0] == pair[1]


## 枠に入れている牌（控えは含まない）。
func slotted() -> Array[int]:
	var tiles: Array[int] = []
	for i in BENCH:
		tiles.append_array(areas[i])
	return tiles


func _put(tile: int, area: int) -> void:
	areas[area].append(tile)
	areas[area].sort()
