extends GutTest
## 3枚組の見分け。


func test_3枚の牌がどの組になっているかを見分ける():
	for pair in [["123m", "run"], ["312m", ""], ["798m", ""], ["987m", ""], ["555z", "triplet"], ["789s", "run"],
			["", ""], ["12m", ""], ["124m", ""], ["112m", ""], ["123z", ""], ["89m1p", ""], ["1111m", ""]]:
		assert_eq(MeldFinder.kind_of(Tile.parse(pair[0])), pair[1], pair[0])
