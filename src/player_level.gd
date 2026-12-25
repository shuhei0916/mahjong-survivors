class_name PlayerLevel
extends RefCounted
## プレイヤーのレベルとEXP。レベルアップの報酬はまだない。

var level := 1
## 今のレベルになってから溜めたEXP
var exp := 0


## 次のレベルまでに必要なEXP。レベル1で5、以降1ずつ増える。
## 敵のEXPは時間がたっても増えない（後半は数が増える）ので、増え方は緩やかにしてある
func exp_to_next() -> int:
	return 4 + level


## EXPを加え、レベルが上がった回数を返す。
func add_exp(amount: int) -> int:
	exp += amount
	var gained := 0
	while exp >= exp_to_next():
		exp -= exp_to_next()
		level += 1
		gained += 1
	return gained


## EXP を amount だけ足したときのレベルと、次のレベルまでの割合（0〜1）を返す。自分は変えない。
## ラン中に、まだ確定していないEXPを含めてバーを出すのに使う。
func preview(amount: int) -> Dictionary:
	var copy := PlayerLevel.new()
	copy.level = level
	copy.exp = exp
	copy.add_exp(amount)
	return {"level": copy.level, "ratio": float(copy.exp) / copy.exp_to_next()}
