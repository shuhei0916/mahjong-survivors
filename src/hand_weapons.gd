class_name HandWeapons
extends RefCounted
## 枠に揃えた3枚組を、ステージで使う武器（Stage.BASE_WEAPON と同じ形）に変える。
## 牌の種類で攻撃の特徴が決まり、同じ牌3枚は連番より強い。手牌が完成していれば、全部の武器の威力に役の倍率を掛ける。

## 牌の種類 -> 武器の名前・特徴と、連番・同じ牌3枚それぞれの威力。値は仮のもので、遊びながら調整する
const TYPES := {
	"m": {"name": "剛弾", "trait": "強い一発", "run": 1.2, "triplet": 2.0, "rate": 0.5, "range": 1.0, "count": 1, "pierce": 0},
	"p": {"name": "散弾", "trait": "近くに3発", "run": 0.4, "triplet": 0.7, "rate": 0.6, "range": 0.8, "count": 3, "pierce": 0},
	"s": {"name": "連射", "trait": "速い", "run": 0.3, "triplet": 0.5, "rate": 2.0, "range": 1.0, "count": 1, "pierce": 0},
	# 字牌は連番にならない
	"z": {"name": "貫通弾", "trait": "遠くまで貫く", "triplet": 1.5, "rate": 0.5, "range": 1.5, "count": 1, "pierce": 3},
}


static func list(hand: TileHand) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for i in TileHand.MELD_SLOTS:
		var weapon := of_slot(hand, i)
		if not weapon.is_empty():
			weapons.append(weapon)
	return weapons


## 枠1つの武器。揃っていなければ空。
static func of_slot(hand: TileHand, slot: int) -> Dictionary:
	var tiles := hand.areas[slot]
	var kind := MeldFinder.kind_of(tiles)
	if kind == "":
		return {}
	var suit := Tile.suit(tiles[0])
	var type: Dictionary = TYPES[suit]
	return {
		"suit": suit,
		"power": type[kind] * Yaku.multiplier(hand),
		"rate": type["rate"],
		"range": type["range"],
		"count": type["count"],
		"pierce": type["pierce"],
	}


## 「散弾 威力4×3」のような説明。attack はプレイヤーの攻撃力。
static func describe(weapon: Dictionary, attack: float) -> String:
	var text := "%s 威力%d" % [TYPES[weapon["suit"]]["name"], roundi(weapon["power"] * attack)]
	if weapon["count"] > 1:
		text += "×%d" % weapon["count"]
	return text
