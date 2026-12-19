class_name Stats
extends RefCounted
## キャラクターのステータスの定義と計算。

const NAMES: Array[String] = [
	"hp", "attack", "defense", "speed", "crit_chance", "crit_damage", "move_speed", "range",
	"dodge", "hp_regen", "exp_gain", "projectile_count", "pierce",
]

const LABELS := {
	"hp": "HP",
	"attack": "攻撃力",
	"defense": "防御力",
	"speed": "素早さ",
	"crit_chance": "クリティカル率",
	"crit_damage": "クリティカルダメージ",
	"move_speed": "移動速度",
	"range": "射程",
	"dodge": "回避率",
	"hp_regen": "毎分のHP回復",
	"exp_gain": "EXP獲得量",
	"projectile_count": "投射物の数",
	"pierce": "貫通",
}

const BASE := {
	"hp": 100,
	"attack": 10,
	"defense": 10,
	"speed": 10,
	"crit_chance": 5,
	"crit_damage": 150,
	## ピクセル/秒
	"move_speed": 200,
	## ピクセル。弾はこの1.5倍まで飛ぶ
	"range": 300,
	## 接触ダメージを避ける確率（%）
	"dodge": 0,
	## 1分あたりに回復するHP
	"hp_regen": 0,
	## 倒した敵のEXPに掛ける倍率（%）
	"exp_gain": 100,
	## 1回の攻撃で撃つ弾の数
	"projectile_count": 1,
	## 弾が貫ける敵の数
	"pierce": 0,
}

## 整数で使うステータス。計算結果の小数点以下は切り捨てる
const INTEGER_STATS: Array[String] = ["projectile_count", "pierce"]

## ステータスの上限。計算の時点でこの値に収める
const CAPS := {"dodge": 60.0}

## 百分率で表示するステータス
const PERCENT_STATS: Array[String] = ["crit_chance", "crit_damage", "dodge", "exp_gain"]

## 条件付き効果の条件。戦闘中の状況（context）に同じキーで true が入っていれば成立する。
const CONDITION_LABELS := {
	"enemy_blinded": "敵が盲目のとき",
	"enemy_poisoned": "敵が毒のとき",
	"low_hp": "HPが半分以下のとき",
}

## on_hit で敵に付与する状態異常
const STATUS_LABELS := {
	"blind": "盲目",
	"poison": "毒",
}


## ステータスや状態異常のアイコン（assets/icons/<名前>.svg）
static func icon_path(stat: String) -> String:
	return "res://assets/icons/%s.svg" % stat


## 効果がかかるステータス。変換は変換先、状態異常の付与は ""。
static func effect_stat(effect: Dictionary) -> String:
	match effect["type"]:
		"convert":
			return effect["to"]
		"on_hit":
			return ""
	return effect["stat"]


## 値を基礎値と比べて、高ければ 1、同じなら 0、低ければ -1 を返す。表示に合わせて整数に丸めて比べる。
static func compare_to_base(stat: String, value: float) -> int:
	return signi(roundi(value) - roundi(BASE[stat]))


## ステータスの値を「100」「5%」「60%（上限）」のような表示用の文字列にする。
static func format_value(stat: String, value: float) -> String:
	var text := "%d%%" % roundi(value) if PERCENT_STATS.has(stat) else str(roundi(value))
	if CAPS.has(stat) and value >= CAPS[stat]:
		text += "（上限）"
	return text


## 効果1つのアイコン。状態異常の付与なら、その状態異常のもの。
static func effect_icon_path(effect: Dictionary) -> String:
	return icon_path(effect["apply"] if effect["type"] == "on_hit" else effect_stat(effect))


## 効果1つの名前と値（「攻撃力」と「+10%」）。flat・increased・on_hit だけに使う。
static func effect_name(effect: Dictionary) -> String:
	if effect["type"] == "on_hit":
		return "%sの確率" % STATUS_LABELS[effect["apply"]]
	return LABELS[effect["stat"]]


static func effect_value(effect: Dictionary) -> String:
	if effect["type"] == "on_hit":
		return "+%s%%" % _format_number(effect["chance"])
	var percent: bool = effect["type"] == "increased" or PERCENT_STATS.has(effect["stat"])
	return "+%s%s" % [_format_number(effect["value"]), "%" if percent else ""]


## 効果を「攻撃力 +3」「攻撃力 +10%」「攻撃力 ×1.3」のような表示用の文字列にする。
static func describe(effects: Array) -> String:
	var lines: Array[String] = []
	for effect in effects:
		lines.append(_describe_one(effect))
	return "\n".join(lines)


static func _describe_one(effect: Dictionary) -> String:
	if effect["type"] == "on_hit":
		return "攻撃時 %d%%で%sを付与" % [effect["chance"], STATUS_LABELS[effect["apply"]]]
	if effect["type"] == "convert":
		var unit := "%" if PERCENT_STATS.has(effect["from"]) else ""
		return "%sを%sに変換する（1%sにつき%s +%s）" % [LABELS[effect["from"]], LABELS[effect["to"]],
			unit, LABELS[effect["to"]], _format_number(effect["ratio"] / 100.0)]
	if effect["type"] == "override":
		return "%sは常に%s" % [LABELS[effect["stat"]], format_value(effect["stat"], effect["value"])]
	var label: String = LABELS[effect["stat"]]
	var text := ""
	match effect["type"]:
		"flat":
			var unit := "%" if PERCENT_STATS.has(effect["stat"]) else ""
			text = "%s +%s%s" % [label, _format_number(effect["value"]), unit]
		"increased":
			text = "%s +%d%%" % [label, effect["value"]]
		"more":
			text = "%s ×%s" % [label, snappedf(1.0 + effect["value"] / 100.0, 0.01)]
	if effect.has("condition"):
		text = "%s %s" % [CONDITION_LABELS[effect["condition"]], text]
	return text


## stat の内訳を「基礎 10」「出どころの名前　+5、+10%」の行にする。sources は {"label", "effects"} の配列。
## 同じ名前の出どころはまとめ、flat と increased は足し、more は掛け合わせて1つにする。
## 変換・上書き・条件付きの効果は1つずつ出す。stat に効かない出どころは出さない。
static func breakdown(stat: String, sources: Array) -> Array[String]:
	var labels: Array[String] = []
	var totals := {}
	var others := {}
	for source in sources:
		var label: String = source["label"]
		for effect in source["effects"]:
			var piece := _breakdown_piece(stat, effect)
			if piece == "" and not _is_plain(stat, effect):
				continue
			if not labels.has(label):
				labels.append(label)
				totals[label] = {"flat": 0.0, "increased": 0.0, "more": 1.0}
				others[label] = []
			if piece != "":
				others[label].append(piece)
			elif effect["type"] == "more":
				totals[label]["more"] *= 1.0 + effect["value"] / 100.0
			else:
				totals[label][effect["type"]] += effect["value"]
	var lines: Array[String] = ["基礎 %s" % format_value(stat, BASE[stat])]
	for label in labels:
		var pieces: Array[String] = []
		var total: Dictionary = totals[label]
		if total["flat"] != 0.0:
			pieces.append("%s%s" % [_signed(total["flat"]), "%" if PERCENT_STATS.has(stat) else ""])
		if total["increased"] != 0.0:
			pieces.append("%s%%" % _signed(total["increased"]))
		if not is_equal_approx(total["more"], 1.0):
			pieces.append("×%s" % _format_number(total["more"]))
		pieces.append_array(others[label])
		lines.append("%s　%s" % [label, "、".join(pieces)])
	return lines


## 条件のない flat / increased / more で stat に効くもの（内訳でまとめられる効果）
static func _is_plain(stat: String, effect: Dictionary) -> bool:
	return ["flat", "increased", "more"].has(effect["type"]) and effect["stat"] == stat \
		and not effect.has("condition")


## まとめられない効果の内訳での表し方。stat に効かないかまとめられる効果なら ""。
static func _breakdown_piece(stat: String, effect: Dictionary) -> String:
	match effect["type"]:
		"on_hit":
			return ""
		"convert":
			if effect["from"] == stat:
				return "%sに変換されて0になる" % LABELS[effect["to"]]
			if effect["to"] == stat:
				var unit := "%" if PERCENT_STATS.has(effect["from"]) else ""
				return "%sから変換（1%sにつき +%s）" % [LABELS[effect["from"]], unit, _format_number(effect["ratio"] / 100.0)]
			return ""
	if effect["stat"] != stat:
		return ""
	if effect["type"] == "override":
		return "常に%s" % format_value(stat, effect["value"])
	if effect.has("condition"):
		# 「敵が毒のとき 防御力 +20%」からステータス名を除く
		return _describe_one(effect).replace("%s " % LABELS[stat], "")
	return ""


## 正の数には + を付ける
static func _signed(value: float) -> String:
	return ("+" if value > 0 else "") + _format_number(value)


## 2.0 は「2」、1.5 は「1.5」のように、余計な小数点を付けずに表す。
static func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return str(snappedf(value, 0.01))


## 効果を集計して最終的なステータスを返す。
## 最終値 = (基礎 + Σflat) × (1 + Σincreased%) × Π(1 + more%)
## convert は from の値（上限を掛ける前）の ratio% を to の flat に足し、from を0にする。
## override はほかの効果に関係なく、そのステータスを指定の値にする。
## 条件付き効果は、context でその条件が true のときだけ含める。
static func calculate(effects: Array, context := {}) -> Dictionary:
	var flat := {}
	var increased := {}
	var more := {}
	var overrides := {}
	var converts := []
	for stat in NAMES:
		flat[stat] = float(BASE[stat])
		increased[stat] = 1.0
		more[stat] = 1.0
	for effect in effects:
		if effect["type"] == "on_hit":
			continue
		if effect.has("condition") and not context.get(effect["condition"], false):
			continue
		if effect["type"] == "convert":
			converts.append(effect)
			continue
		var stat: String = effect["stat"]
		match effect["type"]:
			"flat":
				flat[stat] += effect["value"]
			"increased":
				increased[stat] += effect["value"] / 100.0
			"more":
				more[stat] *= 1.0 + effect["value"] / 100.0
			"override":
				overrides[stat] = float(effect["value"])
	var converted_away := {}
	for convert in converts:
		var from: String = convert["from"]
		flat[convert["to"]] += flat[from] * increased[from] * more[from] * convert["ratio"] / 100.0
		converted_away[from] = true
	var result := {}
	for stat in NAMES:
		result[stat] = flat[stat] * increased[stat] * more[stat]
		if converted_away.has(stat):
			result[stat] = 0.0
		if overrides.has(stat):
			result[stat] = overrides[stat]
		if INTEGER_STATS.has(stat):
			# 1.0 が 0.9999… になって切り捨てで減らないよう、わずかに足してから切り捨てる
			result[stat] = floorf(result[stat] + 0.0001)
		if CAPS.has(stat):
			result[stat] = minf(result[stat], CAPS[stat])
	return result
