class_name TileHand
extends RefCounted
## プレイヤーが持っている牌。手牌（14枚まで）だけが効果を出し、残りは控えに置く。どちらも番号順に並べておく。

var hand: Array[int] = []
var bench: Array[int] = []


func gain(tiles: Array[int]) -> void:
	bench.append_array(tiles)
	bench.sort()


## 控えの牌を1枚手牌に入れる。入れられなければ false。
func equip(tile: int) -> bool:
	return not is_full() and _move(tile, bench, hand)


## 手牌の牌を1枚控えに戻す。
func unequip(tile: int) -> bool:
	return _move(tile, hand, bench)


func is_full() -> bool:
	return hand.size() >= HandJudge.HAND_SIZE


func _move(tile: int, from: Array[int], to: Array[int]) -> bool:
	if not from.has(tile):
		return false
	from.erase(tile)
	to.append(tile)
	to.sort()
	return true
