class_name TileHand
extends RefCounted
## プレイヤーの手牌と、場の牌（戦闘で拾った牌と、手牌から捨てた牌）。
## 本物の麻雀と同じく、牌を手牌に取ってからいらない牌を捨てて13枚に戻す。取っている間は13枚を超えてよい。
## 左から小さい順に隣り合った3枚（連番か同じ牌）が組になる。15枚目からは捨てるまでの仮置き。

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
## 組を見つけた結果 {"starts": 組ごとの左端の位置, "pair": ペアの左端の位置} と、そのときの手牌。牌が動いていなければ使い回す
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


## 組になっている3枚の並び。左にある組から順に並ぶ。
func melds() -> Array:
	return _find_groups()["starts"].map(_meld_at)


func _meld_at(start: int) -> Array[int]:
	return tiles.slice(start, start + 3)


## 手牌の並び順に、属する組の番号（melds の順。ペアは PAIR、どれでもなければ NONE）を返す。
func group_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.resize(tiles.size())
	ids.fill(NONE)
	var groups := _find_groups()
	for id in groups["starts"].size():
		for i in 3:
			ids[groups["starts"][id] + i] = id
	if groups["pair"] != NONE:
		for i in 2:
			ids[groups["pair"] + i] = PAIR
	return ids


## index 番目の牌が入っている組の種類（MeldFinder.kind_of と同じ。ペアは "pair"）。どの組でもなければ ""。
func kind_at(index: int) -> String:
	var id := group_ids()[index]
	if id == NONE:
		return ""
	return "pair" if id == PAIR else MeldFinder.kind_of(melds()[id])


## 今の並びのまま、隣り合った牌を組に区切る。組の数、完成するか（4組のときにペアも隣り合うか）、刻子の数の順に優先する。
func _find_groups() -> Dictionary:
	if _groups.is_empty() or _grouped_tiles != tiles:
		_groups = {"score": -1, "starts": [], "pair": NONE}
		_grouped_tiles = tiles.duplicate()
		_split(0, [], 0)
	return _groups


## from 番目から右の区切り方をすべて試し、いちばん良いものを _groups に残す。
func _split(from: int, starts: Array, triplets: int) -> void:
	var pair := _pair_outside(starts) if starts.size() == MAX_MELDS else NONE
	var score := _score(starts.size(), pair != NONE, triplets)
	if score > _groups["score"]:
		_groups = {"score": score, "starts": starts, "pair": pair}
	if starts.size() == MAX_MELDS:
		return
	for start in range(from, tiles.size() - 2):
		var kind := MeldFinder.kind_of(_meld_at(start)) if tiles[start] != NONE else ""
		if kind != "":
			_split(start + 3, starts + [start], triplets + (1 if kind == "triplet" else 0))


## 組に入っていない、隣り合った同じ牌2枚の左端。なければ NONE。
func _pair_outside(starts: Array) -> int:
	var is_free := func(i: int): return starts.all(func(start: int): return i < start or i >= start + 3)
	for i in tiles.size() - 1:
		if tiles[i] != NONE and tiles[i] == tiles[i + 1] and is_free.call(i) and is_free.call(i + 1):
			return i
	return NONE


static func _score(meld_count: int, has_pair: bool, triplets: int) -> int:
	return meld_count * 100 + (10 if has_pair else 0) + triplets


## 並べ替えてよいときの、いちばん良い組の選び方 {"melds", "pair": ペアの牌}。優先する順は _find_groups と同じ。
func _find_best_choice() -> Dictionary:
	var best := {"score": -1, "melds": [], "pair": NONE}
	MeldFinder.each_choice(_held(), MAX_MELDS, true, func(melds: Array, counts: Array[int]):
		var pair := NONE
		if melds.size() == MAX_MELDS:
			pair = range(Tile.KINDS).reduce(func(found: int, tile: int): return tile if found == NONE and counts[tile] >= 2 else found, NONE)
		var triplets := melds.filter(func(meld: Array): return meld[0] == meld[1]).size()
		var score := _score(melds.size(), pair != NONE, triplets)
		if score > best["score"]:
			best["score"] = score
			best["melds"] = melds
			best["pair"] = pair)
	return best


func _held() -> Array[int]:
	return tiles.filter(func(tile: int): return tile != NONE)


## 手牌を並べ直す。組を左から詰め、残りを種類と数字の順に並べる。並びが変わったら true。
func sort() -> bool:
	var groups := _find_best_choice()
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


## 4組とペアが、それぞれ隣り合って揃った14枚か（和了の形）。
func is_complete() -> bool:
	return count() == COMPLETE_SIZE and _find_groups()["pair"] != NONE


## 並べ直せば完成する14枚か。
func can_complete() -> bool:
	return count() == COMPLETE_SIZE and _find_best_choice()["pair"] != NONE
