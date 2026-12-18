extends GutTest


func _draw_all(wall: TileWall) -> Array[int]:
	var tiles: Array[int] = []
	while wall.remaining() > 0:
		tiles.append(wall.draw())
	return tiles


func test_34種類が4枚ずつ136枚入っている():
	var tiles := _draw_all(TileWall.new(1))

	assert_eq(tiles.size(), 136)
	for count in Tile.counts(tiles):
		assert_eq(count, 4)


func test_なくなったら牌なしを返す():
	var wall := TileWall.new(1)
	_draw_all(wall)

	assert_eq(wall.draw(), TileWall.EMPTY)


func test_シードが同じなら同じ順で違えば違う順():
	assert_eq(_draw_all(TileWall.new(1)), _draw_all(TileWall.new(1)))
	assert_ne(_draw_all(TileWall.new(1)), _draw_all(TileWall.new(2)))
