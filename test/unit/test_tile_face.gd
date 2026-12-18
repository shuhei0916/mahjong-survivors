extends GutTest


func test_白のほかの牌はそれぞれ別の絵柄を持つ():
	var paths := {}
	for tile in Tile.KINDS:
		if tile == TileFace.HAKU:
			continue
		var texture := TileFace.texture_of(tile)
		assert_not_null(texture, Tile.label(tile))
		if texture != null:
			paths[texture.resource_path] = tile
	assert_eq(paths.size(), Tile.KINDS - 1)


func test_絵柄は牌の表記と同じ名前のファイルから読む():
	for text in ["1m", "9p", "5s", "1z", "7z"]:
		var path := TileFace.texture_of(Tile.parse(text)[0]).resource_path
		assert_eq(path.get_file(), text + ".png")


func test_絵柄には透明な部分と色の付いた部分がある():
	for tile in Tile.KINDS:
		if tile == TileFace.HAKU:
			continue
		var image := Image.load_from_file(ProjectSettings.globalize_path(TileFace.texture_of(tile).resource_path))
		var clear := 0
		var inked := 0
		for y in range(0, image.get_height(), 4):
			for x in range(0, image.get_width(), 4):
				var color := image.get_pixel(x, y)
				if color.a < 0.1:
					clear += 1
				elif color.get_luminance() < 0.6:
					inked += 1
		assert_gt(clear, 50, Tile.label(tile))
		assert_gt(inked, 50, Tile.label(tile))


func test_絵柄は描画が終わるまで解放されないよう保持される():
	# 描画の命令は画像を保持しないので、すぐ解放されると真っ白に描かれる
	var id := TileFace.texture_of(0).get_instance_id()

	assert_true(is_instance_id_valid(id))
