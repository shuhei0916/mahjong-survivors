class_name TileView
extends Control
## 画面に並べる牌1枚、または牌を置ける空いた場所。クリックとドラッグの働きは HandView が決める。

signal clicked

const TILE_SIZE := Vector2(42, 57)
const COLOR_HOVER := Color("f2c14e")
## 組の印の太さと、牌との間隔
const MARK_HEIGHT := 4.0
const MARK_GAP := 2.0
const NO_MARK := Color.TRANSPARENT
## 印の下に出す文字（組のセットボーナス）の大きさと、そのための高さ
const CAPTION_SIZE := 13
const CAPTION_HEIGHT := 20.0
const COLOR_EMPTY := Color("4a4e59")

## 牌の番号。空いた場所なら TileHand.NONE
var tile: int
## 牌の下に引く、組の印の色。NO_MARK なら出さない
var mark := NO_MARK
## 印の下に、牌の中央にそろえて出す文字。印と同じ色。牌の幅をはみ出してよい
var caption := ""
var _hovered := false
var _pressed := false


func _init(p_tile: int) -> void:
	# 牌の絵は縮小して描くので、ミップマップを使って粗くならないようにする
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tile = p_tile
	custom_minimum_size = TILE_SIZE
	size = TILE_SIZE
	if tile != TileHand.NONE:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))


## 同じ牌の上で押して離したらクリックとする。
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var released: bool = _pressed and not event.pressed
	_pressed = event.pressed
	if released and Rect2(Vector2.ZERO, size).has_point(event.position):
		clicked.emit()


## ドラッグを始めたら、離してもクリックにしない。
func cancel_click() -> void:
	_pressed = false


func _set_hovered(value: bool) -> void:
	_hovered = value
	queue_redraw()


func _draw() -> void:
	var face := Rect2(Vector2.ONE * 2.0, TILE_SIZE - Vector2.ONE * 4.0)
	if tile == TileHand.NONE:
		draw_rect(face.grow(-1.0), COLOR_EMPTY, false, 2.0)
	else:
		TileFace.draw(self, face, tile)
	if mark != NO_MARK:
		draw_rect(Rect2(0, TILE_SIZE.y + MARK_GAP, TILE_SIZE.x, MARK_HEIGHT), mark)
	if caption != "":
		var font := get_theme_default_font()
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE).x
		draw_string(font, Vector2((TILE_SIZE.x - width) / 2.0, TILE_SIZE.y + MARK_GAP + MARK_HEIGHT + CAPTION_SIZE + 1.0),
			caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, mark)
	if _hovered:
		draw_rect(Rect2(Vector2.ZERO, TILE_SIZE), COLOR_HOVER, false, 3.0)
