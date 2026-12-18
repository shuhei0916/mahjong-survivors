class_name HandEffects
extends RefCounted
## 手牌をステータスの効果（Stats.calculate に渡す形）に変える。3枚組1つごとに、牌の種類で決まるステータスが上がる。

## 牌の種類 -> 上がるステータスと、連番・同じ牌3枚それぞれの上がり幅。値は仮のもので、遊びながら調整する
const BONUSES := {
	"m": {"stat": "attack", "run": 3, "triplet": 5},
	"p": {"stat": "range", "run": 40, "triplet": 70},
	"s": {"stat": "speed", "run": 3, "triplet": 5},
	# 字牌は連番にならない
	"z": {"stat": "hp", "triplet": 40},
}


static func calculate(tiles: Array[int]) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for meld in MeldFinder.find(tiles)["melds"]:
		effects.append(of_meld(meld))
	return effects


## 3枚組1つの効果。
static func of_meld(meld: Dictionary) -> Dictionary:
	var bonus: Dictionary = BONUSES[Tile.suit(meld["tile"])]
	return {"type": "flat", "stat": bonus["stat"], "value": bonus[meld["kind"]]}
