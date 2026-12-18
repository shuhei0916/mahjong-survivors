extends GutTest
## 3枚組の見分けと、あと1枚で組になる牌（待ち）。


func test_3枚の牌がどの組になっているかを見分ける():
	for pair in [["123m", "run"], ["312m", "run"], ["555z", "triplet"], ["789s", "run"],
			["", ""], ["12m", ""], ["124m", ""], ["112m", ""], ["123z", ""], ["89m1p", ""], ["1111m", ""]]:
		assert_eq(MeldFinder.kind_of(Tile.parse(pair[0])), pair[1], pair[0])


func test_どれか1枚を替えれば組になる牌が分かる():
	for pair in [["45m9p", "36m"], ["12m1z", "3m"], ["89p1s", "7p"], ["124m", "3m"], ["135m", "24m"], ["112m", "13m"],
			["55z1m", "5z"], ["455m", "356m"], ["159m", ""], ["123z", ""], ["9m1p5s", ""]]:
		assert_eq(MeldFinder.waits(Tile.parse(pair[0])), Tile.parse(pair[1]), pair[0])


func test_もう組になっていれば待ちはない():
	for text in ["123m", "555z"]:
		assert_eq(MeldFinder.waits(Tile.parse(text)), [], text)
