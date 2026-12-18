class_name TileWall
extends RefCounted
## 牌の山。34種類が4枚ずつの136枚を混ぜたもので、1回のランを通して使う。引いた牌は戻らない。

const COPIES := 4
## 山がなくなったときに draw が返す値
const EMPTY := -1

var _tiles: Array[int] = []


func _init(seed: int) -> void:
	for tile in Tile.KINDS:
		for i in COPIES:
			_tiles.append(tile)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(_tiles.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swapped := _tiles[i]
		_tiles[i] = _tiles[j]
		_tiles[j] = swapped


func draw() -> int:
	return EMPTY if _tiles.is_empty() else _tiles.pop_back()


func remaining() -> int:
	return _tiles.size()
