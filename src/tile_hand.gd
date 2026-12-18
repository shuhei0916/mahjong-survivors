class_name TileHand
extends RefCounted
## プレイヤーの手牌と、戦闘で拾った牌、捨て牌。
## 本物の麻雀と同じく、牌を手牌に取ってからいらない牌を捨てて13枚に戻す。取っている間は13枚を超えてよい。
## 先頭から3枚ずつが武器の枠4つ、その次の2枚がペアの枠で、15枚目からは捨てるまでの仮置き。

enum Area { HAND, BENCH, DISCARDS }

const NONE := -1
const HAND_SIZE := 13
## 武器4つとペアが揃った、完成の枚数
const COMPLETE_SIZE := 14
## 取っている間に持てる枚数。画面の幅に収まるまで
const MAX_SIZE := 24
## 武器の枠の数と、ペアの枠の番号
const MELD_SLOTS := 4
const PAIR := 4
const MELD_SIZE := 3

## 手牌。13枚より少なければ、空いた所は NONE（13枚を超えている間は空きはない）
var tiles: Array[int] = []
var bench: Array[int] = []
var discards: Array[int] = []


func _init() -> void:
	deal([])


## 配られた牌を、配られた順のまま手牌にする。
func deal(dealt: Array[int]) -> void:
	tiles.assign(dealt)
	while tiles.size() < HAND_SIZE:
		tiles.append(NONE)


func gain(gained: Array[int]) -> void:
	bench.append_array(gained)
	bench.sort()


## 手牌の枚数（空いた所は数えない）。
func count() -> int:
	return tiles.size() - tiles.count(NONE)


## 拾った牌か捨て牌を手牌に取る。空いた所があればそこへ、なければ右端に入る。
func take(area: Area, index: int) -> bool:
	if count() >= MAX_SIZE:
		return false
	var tile: int = _area(area).pop_at(index)
	var hole := tiles.find(NONE)
	if hole >= 0:
		tiles[hole] = tile
	else:
		tiles.append(tile)
	return true


## 手牌から捨てる。ほかの武器の並びが崩れないよう、捨てた跡には右端の牌を入れる。
func discard(index: int) -> bool:
	if tiles[index] == NONE:
		return false
	discards.append(tiles[index])
	if tiles.size() <= HAND_SIZE:
		tiles[index] = NONE
		return true
	var last: int = tiles.pop_back()
	if index < tiles.size():
		tiles[index] = last
	return true


## 牌を手牌の to の牌と入れ替える。to が空いていればそこへ移す。
func swap(area: Area, index: int, to: int) -> bool:
	var source := _area(area)
	var tile := source[index]
	if tile == NONE or (area == Area.HAND and index == to):
		return false
	var other := tiles[to]
	tiles[to] = tile
	if other == NONE and area != Area.HAND:
		source.remove_at(index)
	else:
		source[index] = other
	return true


func _area(area: Area) -> Array[int]:
	match area:
		Area.BENCH:
			return bench
		Area.DISCARDS:
			return discards
	return tiles


## 次のステージへ進める枚数か。13枚か、14枚で完成しているとき。
func is_ready() -> bool:
	return count() == HAND_SIZE or is_complete()


## 使わなかった牌を手放す（次のステージへ進むとき）。
func clear_leftovers() -> void:
	bench.clear()
	discards.clear()


## 枠に入っている牌。
func slot_tiles(slot: int) -> Array[int]:
	var start := slot * MELD_SIZE
	return tiles.slice(start, mini(start + MELD_SIZE, COMPLETE_SIZE)).filter(func(tile: int): return tile != NONE)


## 武器の枠4つとペアの枠がすべて揃った14枚か（和了の形）。
func is_complete() -> bool:
	if tiles.size() != COMPLETE_SIZE:
		return false
	for slot in MELD_SLOTS:
		if MeldFinder.kind_of(slot_tiles(slot)) == "":
			return false
	return has_pair()


func has_pair() -> bool:
	var pair := slot_tiles(PAIR)
	return pair.size() == 2 and pair[0] == pair[1]
