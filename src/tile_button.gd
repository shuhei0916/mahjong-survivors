class_name TileButton
extends Button
## 押せる牌1枚。

const TILE_SIZE := Vector2(42, 57)
const COLOR_HOVER := Color("f2c14e")

var tile: int


func _init(p_tile: int) -> void:
	tile = p_tile
	custom_minimum_size = TILE_SIZE
	flat = true
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	TileFace.draw(self, Rect2(Vector2.ONE * 2.0, TILE_SIZE - Vector2.ONE * 4.0), tile)
	if is_hovered():
		draw_rect(Rect2(Vector2.ZERO, TILE_SIZE), COLOR_HOVER, false, 3.0)
