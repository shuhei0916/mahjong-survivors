class_name Weapon
extends RefCounted
## 武器の種類。牌とは別に枠ごとに持ち、同じ枠の3枚の牌がその武器だけを強くする（HandWeapons）。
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
