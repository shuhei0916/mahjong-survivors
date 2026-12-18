class_name StageRoute
extends RefCounted
## 1回のラン（ステージ1から最後のステージまで）の道のり。guildrun のルート表示に倣う。
## ステージの種類はまだ戦闘だけなので、番号と進み具合だけを持つ。

## 1回のランのステージ数。最後のステージをクリアすると完走
const LENGTH := 10


## ルート上の各ステージ。state は cleared（クリア済み）/ current（今）/ upcoming（これから）。
## final は最後のステージなら true。
static func entries(current: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for number in range(1, LENGTH + 1):
		var state := "upcoming"
		if number < current:
			state = "cleared"
		elif number == current:
			state = "current"
		result.append({"number": number, "state": state, "final": is_last(number)})
	return result


static func is_last(number: int) -> bool:
	return number == LENGTH
