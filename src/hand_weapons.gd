class_name HandWeapons
extends RefCounted
## 枠ごとの武器と牌を合わせて、ウェーブで使う武器（Stage.BASE_WEAPON と同じ形）にする。
## 牌は1枚ずつ弱いバフを持ち、同じ枠の武器だけに効く。3枚組になるとバフが数倍になり、
## 手牌が完成していれば、全部の組のバフを役の倍率でさらに増やす。

## 牌の種類 -> 1枚のバフ（Stats の効果。on_hit は確率が増える）。値は仮のもので、遊びながら調整する
const TILE_EFFECTS := {
	"m": [{"type": "increased", "stat": "attack", "value": 10.0}],
	"p": [{"type": "flat", "stat": "projectile_count", "value": 0.15}, {"type": "increased", "stat": "range", "value": 5.0}],
	"s": [{"type": "flat", "stat": "crit_chance", "value": 5.0}, {"type": "flat", "stat": "crit_damage", "value": 10.0}],
	"z": [{"type": "on_hit", "apply": "poison", "chance": 5.0}, {"type": "flat", "stat": "pierce", "value": 0.1}],
}
## 組の種類（MeldFinder.kind_of）-> バフに掛かる倍率。"" は組になっていないとき
const BONUSES := {"": 1.0, "run": 3.0, "triplet": 5.0}


## 武器のある枠だけを、枠の順に返す。loadout は枠ごとの武器（Weapon.LIST の番号）。
static func list(hand: TileHand, loadout: Array[String]) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for slot in TileHand.MELD_SLOTS:
		if loadout[slot] == Weapon.NONE:
			continue
		var weapon: Dictionary = Weapon.LIST[loadout[slot]].duplicate()
		weapon["slot"] = slot
		weapon["suit"] = main_suit(hand.slot_tiles(slot))
		weapon["effects"] = effects(hand, slot)
		weapons.append(weapon)
	return weapons


## 枠の3枚が武器に付けるバフ。組と役の倍率を掛け、同じステータスのものは1つにまとめる。
static func effects(hand: TileHand, slot: int) -> Array[Dictionary]:
	var tiles := hand.slot_tiles(slot)
	var scale := bonus(tiles) * Yaku.multiplier(hand)
	var merged := {}
	for tile in tiles:
		for effect: Dictionary in TILE_EFFECTS[Tile.suit(tile)]:
			var key: String = effect["type"] + Stats.effect_stat(effect)
			if merged.has(key):
				merged[key][_amount_key(effect)] += effect[_amount_key(effect)]
			else:
				merged[key] = effect.duplicate()
	var result: Array[Dictionary] = []
	for effect: Dictionary in merged.values():
		# 表示や切り捨てで1小さくならないよう、計算の誤差を丸める
		effect[_amount_key(effect)] = snappedf(effect[_amount_key(effect)] * scale, 0.01)
		result.append(effect)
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
