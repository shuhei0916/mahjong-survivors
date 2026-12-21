extends GutTest
## 戦闘の合間の画面で、牌をクリックして取ったり捨てたりし、ドラッグして並べ替える。

const HAND := TileHand.Area.HAND
const POOL := TileHand.Area.POOL

var hand: TileHand
var view: HandView


func before_each():
	hand = TileHand.new()
	view = add_child_autofree(HandView.new())
	watch_signals(view)


func _show(tiles: String, pool := "") -> void:
	hand.deal(Tile.parse(tiles))
	hand.pool.assign(Tile.parse(pool))
	view.show_hand(hand)


func _shown(area: TileHand.Area) -> Array:
	return view.views(area).map(func(v: TileView): return v.tile)


func test_手牌と14枚目の空きと拾った牌を並べる():
	_show("9m1z5p3m1z7s2m4p1m6p2z8s3z", "19s")

	assert_eq(_shown(HAND), Tile.parse("9m1z5p3m1z7s2m4p1m6p2z8s3z") + [TileHand.NONE])
	assert_eq(_shown(POOL), Tile.parse("19s"))


func test_場の牌をクリックすると手牌に入り手牌をクリックすると場に捨てる():
	_show("124m456p789s555z1m", "39m")

	view.views(POOL)[0].clicked.emit()
	view.views(POOL)[0].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("124m456p789s555z1m39m"))

	view.views(HAND)[14].clicked.emit()
	view.views(HAND)[2].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("123m456p789s555z1m") + [TileHand.NONE])
	assert_eq(_shown(POOL), Tile.parse("94m"))

	view.views(POOL)[0].clicked.emit()
	assert_eq(_shown(HAND), Tile.parse("123m456p789s555z19m"))
	assert_signal_emit_count(view, "changed", 5)


func test_空いた所をクリックしても何も起きない():
	_show("124m456p789s555z1m")

	view.views(HAND)[13].clicked.emit()

	assert_signal_not_emitted(view, "changed")
	assert_signal_not_emitted(view, "denied")


func test_これ以上取れないときは断られたことを知らせる():
	_show("123456789m123456789p123456s", "7s")

	view.click(POOL, 0)

	assert_signal_emit_count(view, "denied", 1)


func test_手牌の牌に重ねると入れ替わる():
	_show("124m456p789s555z1m", "3m")

	view.drop(POOL, 0, HAND, 2)
	assert_eq(_shown(HAND).slice(0, 3), Tile.parse("123m"))
	assert_eq(_shown(POOL), Tile.parse("4m"))

	view.drop(HAND, 0, HAND, 1)
	assert_eq(_shown(HAND).slice(0, 3), Tile.parse("213m"))


func test_手牌の空いた所に落とすと取り手牌から外に落とすと捨てる():
	_show("124m456p789s555z1m", "3m")

	view.drop(POOL, 0, HAND, 13)
	assert_eq(_shown(HAND), Tile.parse("124m456p789s555z13m"))

	view.drop(HAND, 13, POOL)
	assert_eq(_shown(POOL), Tile.parse("3m"))


func test_手牌の下に13枚のバフの合計を出す():
	_show("456m777s159m45m9p1z")

	var expected := HandBuffs.effects(hand).map(func(e: Dictionary): return EffectRow.new(e, 14, Color.WHITE, Color.WHITE, true))
	assert_eq(view.bonus_text(), "\n".join(expected.map(func(r: EffectRow): return r.text())))
	for row in expected:
		row.free()


func test_組になった牌に組ごとの色の印を付ける():
	_show("456m1z777s2p")

	var marks := view.views(HAND).slice(0, 8).map(func(v: TileView): return v.mark)
	var run: Color = HandView.GROUP_COLORS[0]
	var triplet: Color = HandView.GROUP_COLORS[1]
	var none := TileView.NO_MARK
	assert_eq(marks, [run, run, run, none, triplet, triplet, triplet, none])


func test_組の真ん中の牌の下にセットボーナスを出す():
	_show("456m1z777s2p")

	var captions := view.views(HAND).slice(0, 8).map(func(v: TileView): return v.caption)
	assert_eq(captions, ["", "攻撃力 +18%", "", "", "", "クリダメ +96%", "", ""])


func test_完成すると枠の下のバフに():
	_show("123m456m789m111m2m")
	assert_eq(view.summary_text(), "")

	_show("123m456m789m111m22m")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")


func test_枚数の警告は次へ進めなかったときだけ出て牌を動かすと消える():
	_show("124m456p789s555z1m", "39m")
	view.click(POOL, 1)
	assert_eq(view.error_text(), "")

	view.show_error()
	assert_string_contains(view.error_text(), "今は14枚")

	view.click(POOL, 0)
	assert_eq(view.error_text(), "")


func test_牌に重ねるとその牌とできている組のカードを出す():
	_show("456m777s19m46p29p1z", "3s")

	view.views(HAND)[0].mouse_entered.emit()
	assert_eq(view._tip.lines()[0], "4萬")
	assert_eq(view._tip.lines()[-1], "順子ボーナス： 攻撃力 +18%")

	view.views(HAND)[3].mouse_entered.emit()
	assert_eq(view._tip.bonus_color(), TileCard.COLOR_VALUE)

	view.views(HAND)[6].mouse_entered.emit()
	assert_eq(view._tip.bonus_color(), TileCard.COLOR_OFF)

	view.views(POOL)[0].mouse_entered.emit()
	assert_eq(view._tip.lines()[0], "3索")
	assert_eq(view._tip.bonus_color(), TileCard.COLOR_OFF)


func test_カーソルを重ねている間だけ手牌や枚数を隠さない所に説明を出す():
	view.size = Vector2(1112, 560)
	_show("123p159m789s555z1m", "3s")
	await wait_process_frames(2)
	var tile := view.views(HAND)[0]

	tile.mouse_entered.emit()
	await wait_process_frames(2)

	assert_true(view._tip.visible)
	assert_eq(view._tip.lines()[0], "1筒")
	assert_lt(view._tip.get_global_rect().end.y, view._error.get_global_rect().position.y)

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


func test_持っている武器の名前を出す():
	_show("123p159m789s555z1m")

	assert_string_contains(view.weapon_text(), "Fist ×4")

	var loadout: Array[String] = ["fist", "", "", ""]
	view.show_hand(hand, loadout)
	assert_false(view.weapon_text().contains("×"))


func test_整理すれば完成する14枚なら警告でそう伝える():
	_show("1m23m456p789s555z11m")
	hand.swap(HAND, 0, 5)
	view.show_hand(hand)

	view.show_error()
	assert_string_contains(view.error_text(), "整理すると完成")

	view.sort_button.pressed.emit()
	assert_true(hand.is_ready())


func test_整理ボタンで手牌だけが組ごとに並ぶ():
	_show("6m1z4m1m9p2m5s1m3m5m2s7z4p", "3s")

	view.sort_button.pressed.emit()

	assert_eq(_shown(HAND).slice(0, 6), Tile.parse("123456m"))
	assert_eq(_shown(POOL), Tile.parse("3s"))
	assert_signal_emit_count(view, "changed", 1)


func test_整理しても変わらないときは何も知らせない():
	_show("123m456p789s1234z")

	view.sort_button.pressed.emit()

	assert_signal_not_emitted(view, "changed")
	assert_signal_not_emitted(view, "denied")
