class_name TileFace
extends RefCounted
## 牌の絵柄を描く。絵は assets/tiles の画像で、牌の表記（1m、7z など）がファイル名になっている。

## 縦横の比率（幅 / 高さ）
const ASPECT := 0.74
const COLOR_FACE := Color("f7f1dd")
const COLOR_BACK := Color("2f8f5b")
const COLOR_EDGE := Color("101114")
## 白には絵がない。空いた場所と間違えないよう、枠だけを描く
const HAKU := 31
const COLOR_HAKU := Color("7d97c4")

## 読み込んだ絵。描画の命令は画像を保持しないので、ここで持ち続けないと描かれる前に解放されて真っ白になる
static var _textures := {}


## 牌の絵。白なら null。
static func texture_of(tile: int) -> Texture2D:
	if tile == HAKU:
		return null
	if not _textures.has(tile):
		_textures[tile] = load("res://assets/tiles/%d%s.png" % [tile % Tile.SUIT_SIZE + 1, Tile.suit(tile)])
	return _textures[tile]


static func draw(canvas: CanvasItem, rect: Rect2, tile: int) -> void:
	canvas.draw_rect(rect.grow(1.5), COLOR_EDGE)
	canvas.draw_rect(rect, COLOR_BACK)
	# 下の端に背の緑を覗かせて厚みを出す
	var face := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.92))
	canvas.draw_rect(face, COLOR_FACE)
	var texture := texture_of(tile)
	if texture == null:
		canvas.draw_rect(face.grow(-face.size.x * 0.16), COLOR_HAKU, false, maxf(face.size.x * 0.06, 1.0))
		return
	var area := face.grow(-face.size.x * 0.06)
	var image_size := texture.get_size()
	image_size *= minf(area.size.x / image_size.x, area.size.y / image_size.y)
	canvas.draw_texture_rect(texture, Rect2(area.get_center() - image_size / 2.0, image_size), false)
