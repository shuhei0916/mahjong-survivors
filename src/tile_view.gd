class_name TileView
extends Control
## 画面に並べる牌1枚。ドラッグの受け渡しは HandView が行う。

const TILE_SIZE := Vector2(42, 57)
const COLOR_HOVER := Color("f2c14e")

var tile: int
var _hovered := false


func _init(p_tile: int) -> void:
	tile = p_tile
	custom_minimum_size = TILE_SIZE
	size = TILE_SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))


func _set_hovered(value: bool) -> void:
	_hovered = value
	queue_redraw()


func _draw() -> void:
	TileFace.draw(self, Rect2(Vector2.ONE * 2.0, TILE_SIZE - Vector2.ONE * 4.0), tile)
	if _hovered:
		draw_rect(Rect2(Vector2.ZERO, TILE_SIZE), COLOR_HOVER, false, 3.0)
