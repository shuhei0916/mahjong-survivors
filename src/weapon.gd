class_name Weapon
extends RefCounted
## 武器の種類。手牌とは別に4つまで持ち、手牌のバフ（HandBuffs）はすべての武器に効く。
## 元にした値は docs/reference/brotato_weapons.md。

## 武器のない枠
const NONE := ""
## 武器の番号 -> 名前と性能。項目の意味は Stage.BASE_WEAPON と同じ
## fist: Brotato のティア1は威力8、0.78秒間隔、射程150。攻撃力10、射程300に掛ける倍率に直し、
## 4つ持って始めるので威力は半分にした。
## 近接の動きはまだなく、射程の短い弾で代用している（ノックバックと、複数の敵への同時攻撃もない）
const LIST := {
	"fist": {"name": "Fist", "power": 0.4, "rate": 1.28, "range": 0.5, "count": 1, "pierce": 0},
}
## ランの始めに、枠1から順に持っている武器
const START: Array[String] = ["fist", "fist", "fist", "fist"]


## 武器のある枠だけを、ウェーブで使う形（Stage.BASE_WEAPON と同じ）にして枠の順に返す。suit は弾の色分けに使う牌の種類。
static func equip(loadout: Array[String], suit: String) -> Array[Dictionary]:
	var weapons: Array[Dictionary] = []
	for slot in loadout.size():
		if loadout[slot] == NONE:
			continue
		var weapon: Dictionary = LIST[loadout[slot]].duplicate()
		weapon.merge({"slot": slot, "suit": suit, "effects": []})
		weapons.append(weapon)
	return weapons


## 「Fist ×4」のように、同じ武器をまとめた表示用の文字列。
static func describe(loadout: Array[String]) -> String:
	var counts := {}
	for key in loadout:
		if key != NONE:
			counts[key] = counts.get(key, 0) + 1
	if counts.is_empty():
		return "なし"
	return "・".join(PackedStringArray(counts.keys().map(func(key: String):
		return LIST[key]["name"] + (" ×%d" % counts[key] if counts[key] > 1 else ""))))
