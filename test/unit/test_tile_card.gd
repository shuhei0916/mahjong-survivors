extends GutTest
## 牌にカーソルを重ねたときのカード。Brotato のアイテムのカードに倣う。

var card: TileCard


func before_each() -> void:
	card = TileCard.new()
	add_child_autofree(card)


func _show(text: String, meld := "") -> void:
	card.show_tile(Tile.parse(text)[0], Tile.parse(meld))


func test_組でなければ名前と職業と効果と組にしたときのボーナスを出す():
	_show("4m")

	assert_eq(card.lines(), ["4萬", "ウォリアー", "攻撃力 +3%", "順子の真ん中なら： 攻撃力 +18%", "刻子なら： 攻撃力 +36%"])
	assert_eq(card.bonus_color(), TileCard.COLOR_OFF)


func test_字牌には順子のボーナスを出さない():
	_show("1z")

	assert_eq(card.lines(), ["東", "風牌", "素早さ +3%", "刻子なら： 素早さ +36%"])


func test_組に入っていればその組のセットボーナスだけを光らせて出す():
	_show("3m", "345m")

	assert_eq(card.lines(), ["3萬", "ウォリアー", "HP +3", "順子ボーナス： 攻撃力 +18%"])
	assert_eq(card.bonus_color(), TileCard.COLOR_VALUE)

	_show("5m", "555m")
	assert_eq(card.lines()[-1], "刻子ボーナス： 攻撃力 +36%")


func test_余計な説明は付けない():
	for text in ["1m", "7p", "5z"]:
		_show(text)
		var all := "\n".join(card.lines())
		assert_false(all.contains("プレイヤー全体"), text)
		assert_false(all.contains("単体"), text)


func test_出し直すと前の牌の内容は残らない():
	_show("4m", "456m")
	_show("1z")

	assert_eq(card.lines().size(), 4)
	assert_eq(card.lines()[0], "東")


func test_どの牌の効果にもアイコンがある():
	for tile in Tile.KINDS:
		var path := Stats.effect_icon_path(HandBuffs.tile_effect(tile))
		assert_true(ResourceLoader.exists(path), path)
