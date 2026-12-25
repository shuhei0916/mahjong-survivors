class_name TileHand
extends RefCounted
## プレイヤーの手牌。牌を1枚ツモり、1枚捨てて13枚に戻す。捨てるまで次はツモれない。
## 左から小さい順に隣り合った3枚（連番か同じ牌）が組になる。捨てるたびに、いちばん良い組み方に並べ直す。

const NONE := -1
const HAND_SIZE := 13
## 4組とペアが揃った、完成の枚数
const COMPLETE_SIZE := 14
## 作れる組の数と、group_ids でのペアの番号
const MAX_MELDS := 4
const PAIR := 4

## 手牌。13枚より少なければ、空いた所は NONE。ツモった牌は、捨てる牌を決めるまで右端（14枚目）に付く
var tiles: Array[int] = []
## 捨てた牌。捨てた順
var discards: Array[int] = []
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


## 手牌の枚数（空いた所は数えない）。
func count() -> int:
	return tiles.size() - tiles.count(NONE)


## ツモった牌を持っていて、捨てる牌を決めていない。
func has_drawn() -> bool:
	return tiles.size() > HAND_SIZE


func can_draw() -> bool:
	return not has_drawn()


## 牌をツモって右端に付ける。捨てる牌を決めていなければツモれない。
func draw(tile: int) -> bool:
	if not can_draw():
		return false
	tiles.append(tile)
	return true


## index 番目の牌を捨て、手牌を並べ直す。ツモっていなければ捨てられない。
func discard(index: int) -> bool:
	if not has_drawn() or index < 0 or index >= tiles.size():
		return false
	discards.append(tiles.pop_at(index))
	sort()
	return true


## いま効いている手牌を、並べ直して返す（自分は変えない）。
## ツモった牌は捨てる牌を決めるまで効かない。ただし、それで完成するなら14枚とも効く。
func active() -> TileHand:
	var result := TileHand.new()
	result.deal(tiles if can_complete() else tiles.slice(0, HAND_SIZE))
	result.sort()
	return result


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


## 4組とペアが、それぞれ隣り合って揃った14枚か（和了の形）。
func is_complete() -> bool:
	return count() == COMPLETE_SIZE and _find_groups()["pair"] != NONE


## 並べ直せば完成する14枚か。
func can_complete() -> bool:
	return count() == COMPLETE_SIZE and _find_best_choice()["pair"] != NONE
