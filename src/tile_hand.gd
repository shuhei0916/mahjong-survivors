class_name TileHand
extends RefCounted
## プレイヤーの手牌と、戦闘で拾った控えの牌。
## 手牌は本物の麻雀と同じく常に13枚で、牌は入れ替えでしか動かせない。並び順はプレイヤーが決める。
## 先頭から3枚ずつが武器の枠4つ、13枚目がペアの片方になる。14枚目（完成させる牌）の場所だけは空けておける。
##
## 牌の場所は通し番号で表す: 0〜12 が手牌、EXTRA が14枚目、BENCH 以降が控え（最後の次の番号は空いている所）。

const NONE := -1
const HAND_SIZE := 13
const EXTRA := 13
const BENCH := 14
## 武器の枠の数と、ペアの枠の番号
const MELD_SLOTS := 4
const PAIR := 4
const MELD_SIZE := 3

## 手牌13枚と14枚目。14枚目がなければ NONE
var tiles: Array[int] = []
var bench: Array[int] = []


func _init() -> void:
	tiles.resize(HAND_SIZE + 1)
	tiles.fill(NONE)


## 配られた牌を、配られた順のまま手牌にする。
func deal(dealt: Array[int]) -> void:
	tiles.fill(NONE)
	for i in dealt.size():
		tiles[i] = dealt[i]


func gain(gained: Array[int]) -> void:
	bench.append_array(gained)
	bench.sort()


func discard_bench() -> void:
	bench.clear()


func tile_at(place: int) -> int:
	if place < BENCH:
		return tiles[place]
	return bench[place - BENCH] if place - BENCH < bench.size() else NONE


## from の牌を to へ動かす。to に牌があれば入れ替える。手牌が13枚より減る動かし方はできず、false を返す。
func move(from: int, to: int) -> bool:
	var tile := tile_at(from)
	var other := tile_at(to)
	if tile == NONE or from == to or (from >= BENCH and to >= BENCH):
		return false
	if other != NONE:
		_put(from, other)
		_put(to, tile)
		return true
	if from < HAND_SIZE:
		return false
	# ここに来るのは、控え → 空いている14枚目か、14枚目 → 控えの空いている所だけ
	if from == EXTRA:
		tiles[EXTRA] = NONE
		bench.append(tile)
	else:
		bench.remove_at(from - BENCH)
		tiles[EXTRA] = tile
	return true


func _put(place: int, tile: int) -> void:
	if place < BENCH:
		tiles[place] = tile
	else:
		bench[place - BENCH] = tile


## 枠に入っている牌。ペアの枠は13枚目と、あれば14枚目。
func slot_tiles(slot: int) -> Array[int]:
	var start := slot * MELD_SIZE
	return tiles.slice(start, mini(start + MELD_SIZE, tiles.size())).filter(func(tile: int): return tile != NONE)


## 武器の枠4つとペアの枠がすべて揃っているか（和了の形）。
func is_complete() -> bool:
	for slot in MELD_SLOTS:
		if MeldFinder.kind_of(slot_tiles(slot)) == "":
			return false
	return has_pair()


func has_pair() -> bool:
	return tiles[EXTRA] != NONE and tiles[EXTRA] == tiles[HAND_SIZE - 1]
