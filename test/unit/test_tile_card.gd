extends GutTest
## 牌にカーソルを重ねたときのカード。Brotato のアイテムのカードに倣う。

var card: TileCard


func before_each() -> void:
	card = TileCard.new()
	add_child_autofree(card)


func _show(text: String, kind := "") -> void:
	card.show_tile(Tile.parse(text)[0], kind)


func test_名前と職業と効果とボーナスを出す():
	_show("4m")

	assert_eq(card.lines(), ["4萬", "ウォリアー", "攻撃力 +10%", "順子ボーナス： +30%", "刻子ボーナス： +50%"])


func test_字牌には順子ボーナスを出さない():
	_show("1z")

	assert_eq(card.lines(), ["東", "風牌", "素早さ +10%", "刻子ボーナス： +50%"])


func test_余計な説明は付けない():
	for text in ["1m", "7p", "5z"]:
		_show(text)
		var all := "\n".join(card.lines())
		assert_false(all.contains("プレイヤー全体"), text)
		assert_false(all.contains("単体"), text)


func test_できている組のボーナスだけが光る():
	for kind in ["", "run", "triplet"]:
		_show("4m", kind)
		assert_eq(card.bonus_color("run"), TileCard.COLOR_VALUE if kind == "run" else TileCard.COLOR_OFF, kind)
		assert_eq(card.bonus_color("triplet"), TileCard.COLOR_VALUE if kind == "triplet" else TileCard.COLOR_OFF, kind)


func test_出し直すと前の牌の内容は残らない():
	_show("4m", "run")
	_show("1z")

	assert_eq(card.lines().size(), 4)
	assert_eq(card.lines()[0], "東")


func test_どの牌の効果にもアイコンがある():
	for tile in Tile.KINDS:
		var path := Stats.effect_icon_path(HandWeapons.tile_effect(tile))
		assert_true(ResourceLoader.exists(path), path)
