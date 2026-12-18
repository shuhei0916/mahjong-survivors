class_name HandWeapons
extends RefCounted
## 枠に入れた牌を、ステージで使う武器（Stage.BASE_WEAPON と同じ形）に変える。
## 牌は1枚でも武器になり、枚数が増えるほど強い。3枚組になると威力にボーナスが掛かる。
## 手牌が完成していれば、全部の武器の威力に役の倍率も掛ける。

## 牌の種類 -> 武器の名前・特徴と、牌1枚あたりの威力。値は仮のもので、遊びながら調整する
const TYPES := {
	"m": {"name": "剛弾", "trait": "強い一発", "power": 0.2, "rate": 0.5, "range": 1.0, "count": 1, "pierce": 0},
	"p": {"name": "散弾", "trait": "近くに3発", "power": 0.07, "rate": 0.6, "range": 0.8, "count": 3, "pierce": 0},
	"s": {"name": "連射", "trait": "速い", "power": 0.05, "rate": 2.0, "range": 1.0, "count": 1, "pierce": 0},
	"z": {"name": "貫通弾", "trait": "遠くまで貫く", "power": 0.15, "rate": 0.5, "range": 1.5, "count": 1, "pierce": 3},
}
## 3枚組になったときに威力に掛かる倍率
const BONUSES := {"run": 2.0, "triplet": 3.5}


static func list(hand: TileHand) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for i in TileHand.MELD_SLOTS:
		var weapon := of_slot(hand, i)
		if not weapon.is_empty():
			weapons.append(weapon)
	return weapons


## 枠1つの武器。牌がなければ空。
static func of_slot(hand: TileHand, slot: int) -> Dictionary:
	var tiles := hand.areas[slot]
	if tiles.is_empty():
		return {}
	var suit := _main_suit(tiles)
	var type: Dictionary = TYPES[suit]
	var bonus: float = BONUSES.get(MeldFinder.kind_of(tiles), 1.0)
	return {
		"slot": slot,
		"suit": suit,
		"power": type["power"] * tiles.size() * bonus * Yaku.multiplier(hand),
		"rate": type["rate"],
		"range": type["range"],
		"count": type["count"],
		"pierce": type["pierce"],
	}


## いちばん多い種類。同じ枚数なら番号の小さい牌の種類。
static func _main_suit(tiles: Array[int]) -> String:
	var suits := tiles.map(Tile.suit)
	var best: String = suits[0]
	for suit in suits:
		if suits.count(suit) > suits.count(best):
			best = suit
	return best


## 「散弾 威力4×3」のような説明。attack はプレイヤーの攻撃力。
static func describe(weapon: Dictionary, attack: float) -> String:
	var text := "%s 威力%d" % [TYPES[weapon["suit"]]["name"], roundi(weapon["power"] * attack)]
	if weapon["count"] > 1:
		text += "×%d" % weapon["count"]
	return text
