class_name StageDrop
extends RefCounted
## ウェーブの地面に落ちている牌。

var position: Vector2
## 牌の番号（Tile）
var tile: int


func _init(p_position: Vector2, p_tile: int) -> void:
	position = p_position
	tile = p_tile
