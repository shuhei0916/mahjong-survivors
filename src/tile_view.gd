class_name TileView
extends Control
## 画面に並べる牌1枚、または牌を置ける空いた場所。ドラッグの受け渡しは HandView が行う。

const TILE_SIZE := Vector2(42, 57)
const COLOR_HOVER := Color("f2c14e")
const COLOR_EMPTY := Color("4a4e59")

## 牌の番号。空いた場所なら TileHand.NONE
var tile: int
var _hovered := false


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


func _set_hovered(value: bool) -> void:
	_hovered = value
	queue_redraw()


func _draw() -> void:
	var face := Rect2(Vector2.ONE * 2.0, TILE_SIZE - Vector2.ONE * 4.0)
	if tile == TileHand.NONE:
		draw_rect(face.grow(-1.0), COLOR_EMPTY, false, 2.0)
	else:
		TileFace.draw(self, face, tile)
	if _hovered:
		draw_rect(Rect2(Vector2.ZERO, TILE_SIZE), COLOR_HOVER, false, 3.0)
