class_name EffectRow
extends HBoxContainer
## 効果1つを「アイコン・名前・値」の1行で出す（Brotato のアイテムの効果に倣う）。

const COLOR_NAME := Color.WHITE

var _name := Label.new()
var _value := Label.new()


func _init(effect: Dictionary, font_size: int, value_color: Color, name_color := COLOR_NAME, short := false) -> void:
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = load(Stats.effect_icon_path(effect))
	icon.custom_minimum_size = Vector2.ONE * font_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	_name.text = short_name(effect) if short else Stats.effect_name(effect)
	_value.text = Stats.effect_value(effect)
	for label: Label in [_name, _value]:
		label.add_theme_font_size_override("font_size", font_size)
		add_child(label)
	_name.add_theme_color_override("font_color", name_color)
	_value.add_theme_color_override("font_color", value_color)


## 狭い所に出すための短い名前。
static func short_name(effect: Dictionary) -> String:
	return Stats.effect_name(effect).replace("クリティカル", "クリ").replace("ダメージ", "ダメ")


## 「攻撃力 +18%」のような短い1行。
static func short_text(effect: Dictionary) -> String:
	return "%s %s" % [short_name(effect), Stats.effect_value(effect)]


func text() -> String:
	return "%s %s" % [_name.text, _value.text]


func value_color() -> Color:
	return _value.get_theme_color("font_color")
