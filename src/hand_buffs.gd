class_name HandBuffs
extends RefCounted
## 手牌の牌を、プレイヤーとすべての武器に効くバフ（Stats の効果）にする。
## 牌は1枚につき1つの弱いバフを持つ。組になった牌はバフが数倍になり、
## 手牌が完成していれば、全部の牌のバフを役の倍率でさらに増やす。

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
## 組の種類（MeldFinder.kind_of）-> バフに掛かる倍率。"" は組になっていないとき
const BONUSES := {"": 1.0, "run": 3.0, "triplet": 5.0}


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


## 手牌全体のバフ。牌ごとに組と役の倍率を掛け、同じステータスのものは1つにまとめる。牌の番号の順に並ぶ。
static func effects(hand: TileHand) -> Array[Dictionary]:
	var multiplier := Yaku.multiplier(hand)
	var ids := hand.group_ids()
	var order := range(hand.tiles.size()).filter(func(i: int): return hand.tiles[i] != TileHand.NONE)
	order.sort_custom(func(a: int, b: int): return hand.tiles[a] < hand.tiles[b])
	var merged := {}
	for i: int in order:
		var effect := tile_effect(hand.tiles[i])
		var amount := _amount_key(effect)
		var is_meld := ids[i] != TileHand.NONE and ids[i] != TileHand.PAIR
		var ratio: float = BONUSES[MeldFinder.kind_of(hand.melds()[ids[i]]) if is_meld else ""] * multiplier
		var key: String = effect.get("stat", effect.get("apply"))
		if not merged.has(key):
			merged[key] = effect.duplicate()
			merged[key][amount] = 0.0
		merged[key][amount] += effect[amount] * ratio
	var result: Array[Dictionary] = []
	for effect: Dictionary in merged.values():
		result.append(scaled(effect, 1.0))
	return result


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
