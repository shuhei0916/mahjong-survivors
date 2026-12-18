extends GutTest
## 3枚組の見分けと、あと1枚で組になる牌（待ち）。


func test_3枚の牌がどの組になっているかを見分ける():
	for pair in [["123m", "run"], ["312m", "run"], ["555z", "triplet"], ["789s", "run"],
			["", ""], ["12m", ""], ["124m", ""], ["112m", ""], ["123z", ""], ["89m1p", ""], ["1111m", ""]]:
		assert_eq(MeldFinder.kind_of(Tile.parse(pair[0])), pair[1], pair[0])


func test_2枚ならあと1枚で組になる牌が分かる():
	for pair in [["45m", "36m"], ["12m", "3m"], ["89p", "7p"], ["46s", "5s"], ["55z", "5z"], ["33m", "3m"],
			["14m", ""], ["12z", ""], ["9m1p", ""]]:
		assert_eq(MeldFinder.waits(Tile.parse(pair[0])), Tile.parse(pair[1]), pair[0])


func test_2枚でなければ待ちはない():
	for text in ["", "1m", "124m", "123m"]:
		assert_eq(MeldFinder.waits(Tile.parse(text)), [], text)
