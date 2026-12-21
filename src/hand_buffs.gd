class_name HandBuffs
extends RefCounted
## 手牌の牌を、プレイヤーとすべての武器に効くバフ（Stats の効果）にする。
## 牌は1枚につき1つの弱いバフを持つ。組ができると、組ごとに1つのセットボーナスが足される。
## 手牌が完成していれば、すべてのバフを役の倍率でさらに増やす。

## 数牌の種類 -> 職業の名前
const CLASS_LABELS := {"m": "ウォリアー", "p": "メイジ", "s": "ハンター"}
## 数牌の種類 -> 1〜3、4〜6、7〜9 のバフ（Stats の効果。on_hit は確率が増える）。値は仮のもので、遊びながら調整する
const NUMBER_EFFECTS := {
	"m": [
		{"type": "flat", "stat": "hp", "value": 3.0},
		{"type": "increased", "stat": "attack", "value": 3.0},
		{"type": "flat", "stat": "defense", "value": 2.0},
	],
	"p": [
		{"type": "increased", "stat": "range", "value": 2.5},
		# 小数の分は、その確率で1発増える
		{"type": "flat", "stat": "projectile_count", "value": 0.03},
		{"type": "on_hit", "apply": "poison", "chance": 1.5},
	],
	"s": [
		{"type": "increased", "stat": "speed", "value": 2.5},
		{"type": "flat", "stat": "crit_chance", "value": 1.5},
		{"type": "flat", "stat": "crit_damage", "value": 8.0},
	],
}
const NUMBER_GROUP_SIZE := 3
## 東南西北白發中のバフ。風牌は攻撃、三元牌は守り。刻子でしか組にならないので、数牌より少し強い
const HONOR_EFFECTS := [
	{"type": "increased", "stat": "speed", "value": 3.0},
	{"type": "on_hit", "apply": "poison", "chance": 2.0},
	{"type": "on_hit", "apply": "blind", "chance": 1.5},
	{"type": "flat", "stat": "pierce", "value": 0.05},
	{"type": "flat", "stat": "defense", "value": 3.0},
	{"type": "flat", "stat": "hp_regen", "value": 4.0},
	{"type": "flat", "stat": "hp", "value": 5.0},
]
## 風牌（東南西北）の数
const WINDS := 4
## 組の種類（MeldFinder.kind_of）-> セットボーナスが、真ん中の牌のバフの何倍か。
## 3枚の分と合わせて、順子は牌3枚の3倍、刻子は5倍の強さになる
const SET_BONUSES := {"run": 6.0, "triplet": 12.0}


## 牌1枚のバフ。
static func tile_effect(tile: int) -> Dictionary:
	if tile >= Tile.HONOR_START:
		return HONOR_EFFECTS[tile - Tile.HONOR_START]
	return NUMBER_EFFECTS[Tile.suit(tile)][tile % Tile.SUIT_SIZE / NUMBER_GROUP_SIZE]


## 牌の職業。字牌は風牌か三元牌。
static func class_label(tile: int) -> String:
	if tile >= Tile.HONOR_START:
		return "風牌" if tile < Tile.HONOR_START + WINDS else "三元牌"
	return CLASS_LABELS[Tile.suit(tile)]


## 手牌全体のバフ。牌1枚ずつのバフとセットボーナスを足して役の倍率を掛け、同じステータスのものは1つにまとめる。
## 牌の番号の順に並ぶので、手牌の並べ方では順番が変わらない。
static func effects(hand: TileHand) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var held := hand.tiles.filter(func(tile: int): return tile != TileHand.NONE)
	held.sort()
	for tile: int in held:
		parts.append(tile_effect(tile))
	var melds := hand.melds()
	melds.sort_custom(func(a: Array[int], b: Array[int]): return a[1] < b[1])
	for meld: Array[int] in melds:
		parts.append(set_bonus(meld))
	var merged := {}
	for effect in parts:
		var key: String = effect.get("stat", effect.get("apply"))
		if merged.has(key):
			merged[key][_amount_key(effect)] += effect[_amount_key(effect)]
		else:
			merged[key] = effect.duplicate()
	var multiplier := Yaku.multiplier(hand)
	var result: Array[Dictionary] = []
	for effect: Dictionary in merged.values():
		result.append(scaled(effect, multiplier))
	return result


## 組（左から小さい順の3枚）のセットボーナス。真ん中の牌のバフを強くしたもの。
static func set_bonus(meld: Array[int]) -> Dictionary:
	return scaled(tile_effect(meld[1]), SET_BONUSES[MeldFinder.kind_of(meld)])


## 牌が組の真ん中に入ったときのセットボーナス。
static func set_bonus_of(tile: int, kind: String) -> Dictionary:
	return scaled(tile_effect(tile), SET_BONUSES[kind])


## 強さを ratio 倍にした効果。表示や切り捨てで1小さくならないよう、計算の誤差を丸める。
static func scaled(effect: Dictionary, ratio: float) -> Dictionary:
	var result := effect.duplicate()
	result[_amount_key(effect)] = snappedf(effect[_amount_key(effect)] * ratio, 0.01)
	return result


## いちばん多い種類（弾の色分けに使う）。同じ枚数なら番号の小さい牌の種類。牌がなければ ""。
static func main_suit(tiles: Array[int]) -> String:
	var sorted := tiles.duplicate()
	sorted.sort()
	var suits := sorted.map(Tile.suit)
	var best := ""
	for suit in suits:
		if suits.count(suit) > suits.count(best):
			best = suit
	return best


static func _amount_key(effect: Dictionary) -> String:
	return "chance" if effect["type"] == "on_hit" else "value"
