class_name HandWeapons
extends RefCounted
## 枠ごとの武器と牌を合わせて、ウェーブで使う武器（Stage.BASE_WEAPON と同じ形）にする。
## 牌は1枚につき1つの弱いバフを持つ。攻撃のバフは同じ枠の武器だけに、守りのバフはプレイヤー全体に効く。
## 3枚組になるとバフが数倍になり、手牌が完成していれば、全部の組のバフを役の倍率でさらに増やす。

## 数牌の種類 -> 職業の名前
const CLASS_LABELS := {"m": "ウォリアー", "p": "メイジ", "s": "ハンター"}
## 数牌の種類 -> 1〜3、4〜6、7〜9 のバフ（Stats の効果。on_hit は確率が増える）。値は仮のもので、遊びながら調整する
const NUMBER_EFFECTS := {
	"m": [
		{"type": "flat", "stat": "hp", "value": 3.0},
		{"type": "increased", "stat": "attack", "value": 10.0},
		{"type": "flat", "stat": "defense", "value": 2.0},
	],
	"p": [
		{"type": "increased", "stat": "range", "value": 8.0},
		# 順子に2枚入れば1発増える値
		{"type": "flat", "stat": "projectile_count", "value": 0.17},
		{"type": "on_hit", "apply": "poison", "chance": 5.0},
	],
	"s": [
		{"type": "increased", "stat": "speed", "value": 8.0},
		{"type": "flat", "stat": "crit_chance", "value": 5.0},
		{"type": "flat", "stat": "crit_damage", "value": 30.0},
	],
}
const NUMBER_GROUP_SIZE := 3
## 東南西北白發中のバフ。風牌は攻撃、三元牌は守り。刻子でしか組にならないので、数牌より少し強い
const HONOR_EFFECTS := [
	{"type": "increased", "stat": "speed", "value": 10.0},
	{"type": "on_hit", "apply": "poison", "chance": 6.0},
	{"type": "on_hit", "apply": "blind", "chance": 4.0},
	{"type": "flat", "stat": "pierce", "value": 0.15},
	{"type": "flat", "stat": "defense", "value": 3.0},
	{"type": "flat", "stat": "hp_regen", "value": 4.0},
	{"type": "flat", "stat": "hp", "value": 5.0},
]
## 風牌（東南西北）の数
const WINDS := 4
## 武器ではなくプレイヤー全体に効くステータス
const PLAYER_STATS: Array[String] = ["hp", "defense", "hp_regen"]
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


## プレイヤー全体に効くバフか。
static func is_for_player(effect: Dictionary) -> bool:
	return PLAYER_STATS.has(Stats.effect_stat(effect))


## 武器のある枠だけを、枠の順に返す。loadout は枠ごとの武器（Weapon.LIST の番号）。
static func list(hand: TileHand, loadout: Array[String]) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for slot in TileHand.MELD_SLOTS:
		if loadout[slot] == Weapon.NONE:
			continue
		var weapon: Dictionary = Weapon.LIST[loadout[slot]].duplicate()
		weapon["slot"] = slot
		weapon["suit"] = main_suit(hand.slot_tiles(slot))
		weapon["effects"] = effects(hand, slot).filter(func(e: Dictionary): return not is_for_player(e))
		weapons.append(weapon)
	return weapons


## 全部の枠の、プレイヤー全体に効くバフ。武器のない枠の分も含む。
static func player_effects(hand: TileHand) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in TileHand.MELD_SLOTS:
		result.append_array(effects(hand, slot).filter(is_for_player))
	return result


## 枠の3枚のバフ。組と役の倍率を掛け、同じステータスのものは1つにまとめる。
static func effects(hand: TileHand, slot: int) -> Array[Dictionary]:
	var tiles := hand.slot_tiles(slot)
	var merged := {}
	for tile in tiles:
		var effect := tile_effect(tile)
		var key: String = effect.get("stat", effect.get("apply"))
		if merged.has(key):
			merged[key][_amount_key(effect)] += effect[_amount_key(effect)]
		else:
			merged[key] = effect.duplicate()
	var result: Array[Dictionary] = []
	for effect: Dictionary in merged.values():
		result.append(scaled(effect, bonus(tiles) * Yaku.multiplier(hand)))
	return result


## 強さを ratio 倍にした効果。表示や切り捨てで1小さくならないよう、計算の誤差を丸める。
static func scaled(effect: Dictionary, ratio: float) -> Dictionary:
	var result := effect.duplicate()
	result[_amount_key(effect)] = snappedf(effect[_amount_key(effect)] * ratio, 0.01)
	return result


## 3枚の組み合わせでバフに掛かる倍率。
static func bonus(tiles: Array[int]) -> float:
	return BONUSES[MeldFinder.kind_of(tiles)]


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
