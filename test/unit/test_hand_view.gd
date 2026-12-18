extends GutTest
## 戦闘の合間の画面で、牌をクリックして取ったり捨てたりし、ドラッグして並べ替える。

const HAND := TileHand.Area.HAND
const BENCH := TileHand.Area.BENCH
const DISCARDS := TileHand.Area.DISCARDS

var hand: TileHand
var view: HandView


func before_each():
	hand = TileHand.new()
	view = add_child_autofree(HandView.new())
	watch_signals(view)


func _show(tiles: String, bench := "") -> void:
	hand.deal(Tile.parse(tiles))
	hand.bench.assign(Tile.parse(bench))
	view.show_hand(hand)


func _shown(area: TileHand.Area) -> Array:
	return view.views(area).map(func(v: TileView): return v.tile)


func test_手牌と14枚目の空きと拾った牌を並べる():
	_show("9m1z5p3m1z7s2m4p1m6p2z8s3z", "19s")

	assert_eq(_shown(HAND), Tile.parse("9m1z5p3m1z7s2m4p1m6p2z8s3z") + [TileHand.NONE])
	assert_eq(_shown(BENCH), Tile.parse("19s"))
	assert_eq(_shown(DISCARDS), [])


func test_拾った牌をクリックすると手牌に入り手牌をクリックすると捨て牌になる():
	_show("124m456p789s555z1m", "39m")

	view.views(BENCH)[0].clicked.emit()
	view.views(BENCH)[0].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("124m456p789s555z1m39m"))

	view.views(HAND)[14].clicked.emit()
	view.views(HAND)[2].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("123m456p789s555z1m") + [TileHand.NONE])
	assert_eq(_shown(DISCARDS), Tile.parse("94m"))

	view.views(DISCARDS)[0].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("123m456p789s555z19m"))
	assert_signal_emit_count(view, "changed", 5)


func test_空いた所をクリックしても何も起きない():
	_show("124m456p789s555z1m")

	view.views(HAND)[13].clicked.emit()

	assert_signal_not_emitted(view, "changed")
	assert_signal_not_emitted(view, "denied")


func test_これ以上取れないときは断られたことを知らせる():
	_show("123456789m123456789p123456s", "7s")

	view.click(BENCH, 0)

	assert_signal_emit_count(view, "denied", 1)


func test_手牌の牌に重ねると入れ替わる():
	_show("124m456p789s555z1m", "3m")

	view.drop(BENCH, 0, HAND, 2)
	assert_eq(_shown(HAND).slice(0, 3), Tile.parse("123m"))
	assert_eq(_shown(BENCH), Tile.parse("4m"))

	view.drop(HAND, 0, HAND, 1)
	assert_eq(_shown(HAND).slice(0, 3), Tile.parse("213m"))


func test_手牌の空いた所に落とすと取り手牌から外に落とすと捨てる():
	_show("124m456p789s555z1m", "3m")

	view.drop(BENCH, 0, HAND, 13)
	assert_eq(_shown(HAND), Tile.parse("124m456p789s555z13m"))

	view.drop(HAND, 13, DISCARDS)
	assert_eq(_shown(DISCARDS), Tile.parse("3m"))


func test_組になった枠だけに得られる倍率を出す():
	_show("123m777s159m45m9p11z")

	assert_eq(view.bonus_text(0), "威力 ×7")
	assert_eq(view.bonus_text(1), "威力 ×12")
	assert_eq(view.bonus_text(2), "")
	assert_eq(view.bonus_text(3), "")
	assert_eq(view.bonus_text(TileHand.PAIR), "")


func test_完成したときだけ役と倍率を出す():
	_show("123m456m789m111m2m")
	assert_eq(view.summary_text(), "")

	_show("123m456m789m111m22m")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")


func test_手牌の枚数とあと何枚捨てるかを出す():
	_show("124m456p789s555z1m", "39m")
	assert_eq(view.count_text(), "手牌 13枚")

	view.click(BENCH, 0)
	view.click(BENCH, 0)
	assert_eq(view.count_text(), "手牌 15枚　あと2枚捨てる")

	for i in 3:
		view.click(HAND, 0)
	assert_eq(view.count_text(), "手牌 12枚　あと1枚足りない")


func test_進めないときのエラーは牌を動かすと消える():
	_show("124m456p789s555z1m", "39m")
	view.click(BENCH, 0)

	view.show_error()
	assert_string_contains(view.count_text(), "13枚にしてください")

	view.click(HAND, 0)
	assert_eq(view.count_text(), "手牌 13枚")


func test_牌に重ねると武器の特徴と組の効果とクリックの働きが分かる():
	_show("123p159m789s555z1m", "3s")

	var meld := view.views(HAND)[0].description
	assert_string_contains(meld, "1筒")
	assert_string_contains(meld, HandWeapons.TYPES["p"]["trait"])
	assert_string_contains(meld, "威力 ×7")
	assert_string_contains(meld, "クリックで捨てる")
	var loose := view.views(HAND)[3].description
	assert_string_contains(loose, HandWeapons.TYPES["m"]["trait"])
	assert_string_contains(loose, "連番か同じ牌3枚")
	var picked := view.views(BENCH)[0].description
	assert_string_contains(picked, HandWeapons.TYPES["s"]["trait"])
	assert_string_contains(picked, "クリックで手牌へ")
	assert_eq(view.views(HAND)[13].description, "")


func test_カーソルを重ねている間だけ手牌や枚数を隠さない所に説明を出す():
	view.size = Vector2(1112, 560)
	_show("123p159m789s555z1m", "3s")
	await wait_process_frames(2)
	var tile := view.views(HAND)[0]

	tile.mouse_entered.emit()
	await wait_process_frames(2)

	assert_true(view._tip.visible)
	assert_eq(view._tip_label.text, tile.description)
	assert_lt(view._tip.get_global_rect().end.y, view._count.get_global_rect().position.y)

	tile.mouse_exited.emit()
	assert_false(view._tip.visible)


func test_空いた所では説明を出さず牌を動かすと説明は消える():
	_show("123p159m789s555z1m")

	view.views(HAND)[13].mouse_entered.emit()
	assert_false(view._tip.visible)

	view.views(HAND)[0].mouse_entered.emit()
	assert_true(view._tip.visible)
	view.click(HAND, 0)
	assert_false(view._tip.visible)
