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


func test_枠の下に実際に付くバフを出し組なら目立たせる():
	_show("456m777s159m45m9p11z")

	assert_eq(view.bonus_text(0), "攻撃力 +90%")
	assert_eq(view.bonus_text(1), "クリダメージ +450%")
	assert_eq(view.bonus_text(2), "HP +3\n攻撃力 +10%\n防御力 +2")
	assert_eq(view.bonus_text(TileHand.PAIR), "")
	assert_eq(view._bonuses[0].get_theme_color("font_color"), HandView.COLOR_BONUS)
	assert_eq(view._bonuses[2].get_theme_color("font_color"), HandView.COLOR_LOOSE)


func test_完成すると枠の下のバフに役の倍率が含まれる():
	_show("456m123m789p123s11z")

	assert_eq(view.bonus_text(0), "攻撃力 +108%")


func test_完成したときだけ役と倍率を出す():
	_show("123m456m789m111m2m")
	assert_eq(view.summary_text(), "")

	_show("123m456m789m111m22m")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")


func test_枚数の警告は次へ進めなかったときだけ出て牌を動かすと消える():
	_show("124m456p789s555z1m", "39m")
	view.click(POOL, 0)
	assert_eq(view.error_text(), "")

	view.show_error()
	assert_string_contains(view.error_text(), "今は14枚")

	view.click(POOL, 0)
	assert_eq(view.error_text(), "")


func test_牌に重ねると1枚の効果と順子と刻子のボーナスが分かる():
	_show("456m159m789s555z1m", "3s")

	var lines := view.views(HAND)[0].description.split("\n")
	assert_eq(Array(lines), [
		"4萬（ウォリアー）",
		"単体：攻撃力 +10%",
		"順子ボーナス：攻撃力 +30%",
		"刻子ボーナス：攻撃力 +50%",
		"今の3枚の合計：攻撃力 +90%",
		"クリックで捨てる",
	])
	var picked := view.views(POOL)[0].description
	assert_string_contains(picked, "3索（ハンター）")
	assert_string_contains(picked, "刻子ボーナス：素早さ +40%")
	assert_string_contains(picked, "クリックで手牌へ")
	assert_false(picked.contains("今の3枚の合計"))
	assert_eq(view.views(HAND)[13].description, "")


func test_字牌には順子ボーナスを出さない():
	_show("456m159m789s111z1m")

	var honor := view.views(HAND)[9].description
	assert_string_contains(honor, "東（風牌）")
	assert_string_contains(honor, "刻子ボーナス：素早さ +50%")
	assert_false(honor.contains("順子"))


func test_守りの牌はプレイヤー全体に効くと分かる():
	_show("123m456m789s111z1m")

	assert_string_contains(view.views(HAND)[0].description, "単体：HP +3（プレイヤー全体）")
	assert_false(view.views(HAND)[3].description.contains("プレイヤー全体"))


func test_カーソルを重ねている間だけ手牌や枚数を隠さない所に説明を出す():
	view.size = Vector2(1112, 560)
	_show("123p159m789s555z1m", "3s")
	await wait_process_frames(2)
	var tile := view.views(HAND)[0]

	tile.mouse_entered.emit()
	await wait_process_frames(2)

	assert_true(view._tip.visible)
	assert_eq(view._tip_label.text, tile.description)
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


func test_枠ごとに持っている武器の名前を出す():
	_show("123p159m789s555z1m")

	assert_eq(range(4).map(view.weapon_text), ["Fist", "Fist", "Fist", "Fist"])

	var loadout: Array[String] = ["fist", "", "", ""]
	view.show_hand(hand, loadout)
	assert_eq(range(4).map(view.weapon_text), ["Fist", "武器なし", "武器なし", "武器なし"])
