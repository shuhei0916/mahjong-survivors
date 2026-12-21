class_name TileCard
extends PanelContainer
## 牌にカーソルを重ねたときに出すカード（Brotato のアイテムのカードに倣う）。
## 牌の絵の横に名前と職業、その下に牌の効果、最後にセットボーナスを出す。
## 組に入っていればその組のセットボーナスを光らせ、入っていなければ組にしたときのものを灰色で出す。

## 効果の値と、発動しているボーナス
const COLOR_VALUE := Color("4be04b")
## 分類や項目の名前
const COLOR_LABEL := Color("ece5a8")
## 発動していないもの
const COLOR_OFF := Color("7f838d")
const COLOR_BACK := Color(0.02, 0.02, 0.03, 0.96)
const COLOR_BORDER := Color("4a4e59")
const COLOR_TILE_BACK := Color("2c2e35")
const WIDTH := 240.0
const PADDING := 12
const NAME_SIZE := 22
const TEXT_SIZE := 17
const BONUS_LABELS := {"run": "順子ボーナス：", "triplet": "刻子ボーナス："}
## 組に入っていないときに出す、組にしたときのボーナスの見出し
const HINT_LABELS := {"run": "順子の真ん中なら：", "triplet": "刻子なら："}

var _column := VBoxContainer.new()
## 上から順の、各行の文字
var _lines: Array[String] = []
## セットボーナスの行（色を調べるため）
var _bonus_row: EffectRow


func _init() -> void:
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _make_style(COLOR_BACK, PADDING, 2))
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 4)
	add_child(_column)


## meld は、その牌が今入っている組の3枚。組でなければ空。
func show_tile(tile: int, meld: Array[int] = []) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_lines.clear()
	_column.add_child(_make_header(tile))
	var effect := HandBuffs.tile_effect(tile)
	var row := EffectRow.new(effect, TEXT_SIZE, COLOR_VALUE)
	_column.add_child(row)
	_lines.append(row.text())
	_column.add_child(HSeparator.new())
	if not meld.is_empty():
		_column.add_child(_make_bonus(BONUS_LABELS[MeldFinder.kind_of(meld)], HandBuffs.set_bonus(meld), true))
		return
	for kind: String in HINT_LABELS:
		if kind == "triplet" or Tile.can_start_run(tile - 1):
			_column.add_child(_make_bonus(HINT_LABELS[kind], HandBuffs.set_bonus_of(tile, kind), false))


func lines() -> Array[String]:
	return _lines


## セットボーナスの値の色。最後に出したもの。
func bonus_color() -> Color:
	return _bonus_row.value_color()


func _make_header(tile: int) -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", _make_style(COLOR_TILE_BACK, 6, 0))
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := TileView.new(tile)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(face)
	header.add_child(back)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.add_child(_make_label(Tile.label(tile), NAME_SIZE, Color.WHITE))
	titles.add_child(_make_label(HandBuffs.class_label(tile), TEXT_SIZE, COLOR_LABEL))
	header.add_child(titles)
	_lines.append(Tile.label(tile))
	_lines.append(HandBuffs.class_label(tile))
	return header


func _make_bonus(title: String, effect: Dictionary, active: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_make_label(title, TEXT_SIZE, COLOR_LABEL if active else COLOR_OFF))
	_bonus_row = EffectRow.new(effect, TEXT_SIZE, COLOR_VALUE if active else COLOR_OFF, EffectRow.COLOR_NAME if active else COLOR_OFF)
	row.add_child(_bonus_row)
	_lines.append("%s %s" % [title, _bonus_row.text()])
	return row


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_style(color: Color, padding: int, border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(padding)
	style.border_color = COLOR_BORDER
	style.set_border_width_all(border)
	return style
