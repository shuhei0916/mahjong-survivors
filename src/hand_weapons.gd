class_name HandWeapons
extends RefCounted
## 手牌の3枚ずつを、ステージで使う武器（Stage.BASE_WEAPON と同じ形）に変える。
## ばらばらの3枚でも武器になるがとても弱く、3枚組になるとはっきり強くなる。
## 手牌が完成していれば、全部の武器の威力に役の倍率も掛ける。

## 牌の種類 -> 武器の名前・特徴と、連番のときの威力。値は仮のもので、遊びながら調整する
const TYPES := {
	"m": {"name": "剛弾", "trait": "強い一発", "power": 1.2, "rate": 0.5, "range": 1.0, "count": 1, "pierce": 0},
	"p": {"name": "散弾", "trait": "近くに3発", "power": 0.4, "rate": 0.6, "range": 0.8, "count": 3, "pierce": 0},
	"s": {"name": "連射", "trait": "速い", "power": 0.3, "rate": 2.0, "range": 1.0, "count": 1, "pierce": 0},
	"z": {"name": "貫通弾", "trait": "遠くまで貫く", "power": 0.9, "rate": 0.5, "range": 1.5, "count": 1, "pierce": 3},
}
## 3枚の揃い方（MeldFinder.kind_of）ごとの威力の倍率。連番を1とする。"" は組になっていないとき
const KIND_POWERS := {"": 0.15, "run": 1.0, "triplet": 1.75}


static func list(hand: TileHand) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for slot in TileHand.MELD_SLOTS:
		weapons.append(of_slot(hand, slot))
	return weapons


## 枠1つの武器。
static func of_slot(hand: TileHand, slot: int) -> Dictionary:
	var tiles := hand.slot_tiles(slot)
	var suit := _main_suit(tiles)
	var type: Dictionary = TYPES[suit]
	return {
		"slot": slot,
		"suit": suit,
		"power": type["power"] * KIND_POWERS[MeldFinder.kind_of(tiles)] * Yaku.multiplier(hand),
		"rate": type["rate"],
		"range": type["range"],
		"count": type["count"],
		"pierce": type["pierce"],
	}


## いちばん多い種類。同じ枚数なら番号の小さい牌の種類。
static func _main_suit(tiles: Array[int]) -> String:
	var sorted := tiles.duplicate()
	sorted.sort()
	var suits := sorted.map(Tile.suit)
	var best: String = suits[0]
	for suit in suits:
		if suits.count(suit) > suits.count(best):
			best = suit
	return best


## 「散弾 威力4×3」のような説明。attack はプレイヤーの攻撃力。
static func describe(weapon: Dictionary, attack: float) -> String:
	var text := "%s 威力%d" % [TYPES[weapon["suit"]]["name"], maxi(roundi(weapon["power"] * attack), 1)]
	if weapon["count"] > 1:
		text += "×%d" % weapon["count"]
	return text
