class_name TileFace
extends RefCounted
## 牌の絵柄を描く。数牌は数字と種類の文字、字牌は1文字。種類は色でも見分けられる。

## 縦横の比率（幅 / 高さ）
const ASPECT := 0.74
const COLOR_FACE := Color("f7f1dd")
const COLOR_BACK := Color("2f8f5b")
const COLOR_EDGE := Color("101114")
const SUIT_COLORS := {"m": Color("c0302b"), "p": Color("1f5fb0"), "s": Color("1f7a3a"), "z": Color("23252b")}
const HATSU := 32
const CHUN := 33


static func color_of(tile: int) -> Color:
	if tile == HATSU:
		return SUIT_COLORS["s"]
	if tile == CHUN:
		return SUIT_COLORS["m"]
	return SUIT_COLORS[Tile.suit(tile)]


static func draw(canvas: CanvasItem, rect: Rect2, tile: int) -> void:
	canvas.draw_rect(rect.grow(1.5), COLOR_EDGE)
	canvas.draw_rect(rect, COLOR_BACK)
	# 下の端に背の緑を覗かせて厚みを出す
	var face := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.92))
	canvas.draw_rect(face, COLOR_FACE)
	var label := Tile.label(tile)
	var color := color_of(tile)
	if label.length() == 1:
		_draw_text(canvas, face, label, face.size.y * 0.55, 0.5, color)
	else:
		_draw_text(canvas, face, label[0], face.size.y * 0.5, 0.3, color)
		_draw_text(canvas, face, label[1], face.size.y * 0.36, 0.76, color)


## face の高さの ratio の位置を中心に、1文字を描く。
static func _draw_text(canvas: CanvasItem, face: Rect2, text: String, height: float, ratio: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var font_size := maxi(roundi(height), 1)
	var center := face.position.y + face.size.y * ratio
	var baseline := center + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	canvas.draw_string(font, Vector2(face.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, face.size.x, font_size, color)
