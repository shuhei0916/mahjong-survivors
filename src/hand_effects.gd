class_name HandEffects
extends RefCounted
## 手牌をステータスの効果（Stats.calculate に渡す形）に変える。
## 3枚組1つごとに、牌の種類で決まるステータスが上がる。七対子ではペアが組の代わりになる。完成していれば役の倍率を掛ける。

## 牌の種類 -> 上がるステータスと、連番・同じ牌3枚・七対子のペアそれぞれの上がり幅。値は仮のもので、遊びながら調整する
const BONUSES := {
	"m": {"stat": "attack", "run": 3, "triplet": 5, "pair": 2},
	"p": {"stat": "range", "run": 40, "triplet": 70, "pair": 25},
	"s": {"stat": "speed", "run": 3, "triplet": 5, "pair": 2},
	# 字牌は連番にならない
	"z": {"stat": "hp", "triplet": 40, "pair": 15},
}


static func calculate(tiles: Array[int]) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for group in split(tiles)["groups"]:
		effects.append(group["effect"])
	return effects


## 手牌を、効果の出る組 {"tiles", "effect"} と余りの牌に分ける。effect は役の倍率を掛けたあとの値。
static func split(tiles: Array[int]) -> Dictionary:
	var multiplier := Yaku.multiplier(tiles)
	var groups: Array[Dictionary] = []
	if Yaku.is_seven_pairs(tiles):
		var counts := Tile.counts(tiles)
		for tile in Tile.KINDS:
			if counts[tile] == 2:
				var pair: Array[int] = [tile, tile]
				groups.append({"tiles": pair, "effect": _effect(tile, "pair", multiplier)})
		return {"groups": groups, "rest": [] as Array[int]}
	var found := MeldFinder.find(tiles)
	for meld in found["melds"]:
		groups.append({"tiles": MeldFinder.tiles_of(meld), "effect": _effect(meld["tile"], meld["kind"], multiplier)})
	return {"groups": groups, "rest": found["rest"]}


## 表示の数字を足すとステータスと一致するよう、組ごとに四捨五入する。
static func _effect(tile: int, kind: String, multiplier: float) -> Dictionary:
	var bonus: Dictionary = BONUSES[Tile.suit(tile)]
	return {"type": "flat", "stat": bonus["stat"], "value": roundi(bonus[kind] * multiplier)}
