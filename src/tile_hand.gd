class_name TileHand
extends RefCounted
## プレイヤーの手牌と、場の牌（戦闘で拾った牌と、手牌から捨てた牌）。
## 本物の麻雀と同じく、牌を手牌に取ってからいらない牌を捨てて13枚に戻す。取っている間は13枚を超えてよい。
## 組は牌の並び順に関係なく見つける。15枚目からは捨てるまでの仮置き。

enum Area { HAND, POOL }

const NONE := -1
const HAND_SIZE := 13
## 4組とペアが揃った、完成の枚数
const COMPLETE_SIZE := 14
## 取っている間に持てる枚数。画面の幅に収まるまで
const MAX_SIZE := 24
## 作れる組の数と、group_ids でのペアの番号
const MAX_MELDS := 4
const PAIR := 4

## 手牌。13枚より少なければ、空いた所は NONE（13枚を超えている間は空きはない）
var tiles: Array[int] = []
## 場の牌。手牌に取らずに残したものは、次のウェーブへ進むと捨てられる
var pool: Array[int] = []
## 組を見つけた結果 {"melds", "pair"} と、そのときの手牌。牌が動いていなければ使い回す
var _groups := {}
var _grouped_tiles: Array[int] = []


func _init() -> void:
	deal([])


## 配られた牌を、配られた順のまま手牌にする。
func deal(dealt: Array[int]) -> void:
	tiles.assign(dealt)
	while tiles.size() < HAND_SIZE:
		tiles.append(NONE)


func gain(gained: Array[int]) -> void:
	pool.append_array(gained)
	pool.sort()


## 手牌の枚数（空いた所は数えない）。
func count() -> int:
	return tiles.size() - tiles.count(NONE)


## 場の牌を手牌に取る。空いた所があればそこへ、なければ右端に入る。
func take(index: int) -> bool:
	if count() >= MAX_SIZE:
		return false
	var tile: int = pool.pop_at(index)
	var hole := tiles.find(NONE)
	if hole >= 0:
		tiles[hole] = tile
	else:
		tiles.append(tile)
	return true


## 手牌から捨てる。ほかの牌の並びが崩れないよう、捨てた跡には右端の牌を入れる。
func discard(index: int) -> bool:
	if tiles[index] == NONE:
		return false
	pool.append(tiles[index])
	if tiles.size() <= HAND_SIZE:
		tiles[index] = NONE
		return true
	var last: int = tiles.pop_back()
	if index < tiles.size():
		tiles[index] = last
	return true


## 牌を手牌の to の牌と入れ替える。to が空いていればそこへ移す。
func swap(area: Area, index: int, to: int) -> bool:
	var source := tiles if area == Area.HAND else pool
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


## 見つけた組（左から小さい順の3枚）の並び。
func melds() -> Array:
	return _find_groups()["melds"]


## 手牌の並び順に、属する組の番号（melds の順。ペアは PAIR、どれでもなければ NONE）を返す。
## 同じ牌が余っているときは、左の牌から組に入れる。
func group_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.resize(tiles.size())
	ids.fill(NONE)
	var groups := _find_groups()
	for i in groups["melds"].size():
		_mark_group(ids, groups["melds"][i], i)
	if groups["pair"] != NONE:
		_mark_group(ids, [groups["pair"], groups["pair"]], PAIR)
	return ids


func _mark_group(ids: Array[int], group: Array, id: int) -> void:
	for tile in group:
		for i in tiles.size():
			if tiles[i] == tile and ids[i] == NONE:
				ids[i] = id
				break


## index 番目の牌が入っている組の種類（MeldFinder.kind_of と同じ。ペアは "pair"）。どの組でもなければ ""。
func kind_at(index: int) -> String:
	var id := group_ids()[index]
	if id == NONE:
		return ""
	return "pair" if id == PAIR else MeldFinder.kind_of(melds()[id])


## 手牌から組を選ぶ。組の数、完成するか（4組のときにペアも取れるか）、刻子の数の順に優先する。
func _find_groups() -> Dictionary:
	if not _groups.is_empty() and _grouped_tiles == tiles:
		return _groups
	var best := {"score": -1, "melds": [], "pair": NONE}
	MeldFinder.each_choice(_held(), MAX_MELDS, true, func(melds: Array, counts: Array[int]):
		var pair := NONE
		if melds.size() == MAX_MELDS:
			pair = range(Tile.KINDS).reduce(func(found: int, tile: int): return tile if found == NONE and counts[tile] >= 2 else found, NONE)
		var triplets := melds.filter(func(meld: Array): return meld[0] == meld[1]).size()
		var score := melds.size() * 100 + (10 if pair != NONE else 0) + triplets
		if score > best["score"]:
			best["score"] = score
			best["melds"] = melds.map(func(meld: Array): return Array(meld, TYPE_INT, "", null))
			best["pair"] = pair)
	_groups = best
	_grouped_tiles = tiles.duplicate()
	return best


func _held() -> Array[int]:
	return tiles.filter(func(tile: int): return tile != NONE)


## 手牌を並べ直す。組を左から詰め、残りを種類と数字の順に並べる。並びが変わったら true。
func sort() -> bool:
	var groups := _find_groups()
	var sorted: Array[int] = []
	for meld in groups["melds"]:
		sorted.append_array(meld)
	if groups["pair"] != NONE:
		sorted.append_array([groups["pair"], groups["pair"]])
	var rest := _held()
	for tile in sorted:
		rest.erase(tile)
	rest.sort()
	sorted.append_array(rest)
	while sorted.size() < HAND_SIZE:
		sorted.append(NONE)
	var changed := sorted != tiles
	tiles = sorted
	return changed


## 次のウェーブへ進める枚数か。13枚か、14枚で完成しているとき。
func is_ready() -> bool:
	return count() == HAND_SIZE or is_complete()


## 場に残した牌を捨てる（次のウェーブへ進むとき）。
func clear_pool() -> void:
	pool.clear()


## 4組とペアが揃った14枚か（和了の形）。
func is_complete() -> bool:
	return count() == COMPLETE_SIZE and _find_groups()["pair"] != NONE
