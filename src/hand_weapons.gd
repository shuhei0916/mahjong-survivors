class_name HandWeapons
extends RefCounted
## 手牌の3枚ずつを、ステージで使う武器（Stage.BASE_WEAPON と同じ形）に変える。
## ばらばらの3枚でも武器になるがとても弱く、3枚組になるとはっきり強くなる。
## 手牌が完成していれば、全部の武器の威力に役の倍率も掛ける。

## 牌の種類 -> 武器の特徴と性能。power は組になっていないときの威力。値は仮のもので、遊びながら調整する
const TYPES := {
	"m": {"name": "萬子", "trait": "遅いが一発が重い", "power": 0.18, "rate": 0.5, "range": 1.0, "count": 1, "pierce": 0},
	"p": {"name": "筒子", "trait": "近くに3発まとめて撃つ", "power": 0.06, "rate": 0.6, "range": 0.8, "count": 3, "pierce": 0},
	"s": {"name": "索子", "trait": "一発は軽いが速い", "power": 0.045, "rate": 2.0, "range": 1.0, "count": 1, "pierce": 0},
	"z": {"name": "字牌", "trait": "遠くまで敵を貫く", "power": 0.135, "rate": 0.5, "range": 1.5, "count": 1, "pierce": 3},
}
## 組の種類（MeldFinder.kind_of）-> 威力に掛かる倍率。"" は組になっていないとき
const BONUSES := {"": 1.0, "run": 7.0, "triplet": 12.0}


static func list(hand: TileHand) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for slot in TileHand.MELD_SLOTS:
		weapons.append(of_slot(hand, slot))
	return weapons


## 枠1つの武器。
static func of_slot(hand: TileHand, slot: int) -> Dictionary:
	var tiles := hand.slot_tiles(slot)
	var suit := main_suit(tiles)
	var type: Dictionary = TYPES[suit]
	return {
		"slot": slot,
		"suit": suit,
		"power": type["power"] * bonus(tiles) * Yaku.multiplier(hand),
		"rate": type["rate"],
		"range": type["range"],
		"count": type["count"],
		"pierce": type["pierce"],
	}


## 3枚の組み合わせで威力に掛かる倍率。
static func bonus(tiles: Array[int]) -> float:
	return BONUSES[MeldFinder.kind_of(tiles)]


## いちばん多い種類。同じ枚数なら番号の小さい牌の種類。
static func main_suit(tiles: Array[int]) -> String:
	var sorted := tiles.duplicate()
	sorted.sort()
	var suits := sorted.map(Tile.suit)
	var best: String = suits[0]
	for suit in suits:
		if suits.count(suit) > suits.count(best):
			best = suit
	return best
