class_name HandView
extends VBoxContainer
## 戦闘後の画面で、手牌と控えの牌を並べる。控えの牌を押すと手牌に入り、手牌の牌を押すと控えに戻る。
## 手牌は揃った組ごとにまとめ、その下に効果を出す。完成していれば役と倍率も出す。

## 牌を動かした
signal changed
## 手牌がいっぱいで入れられなかった
signal denied

const COLOR_EFFECT := Color("7ee07e")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_HINT := Color("8a8fa0")

var _tiles: TileHand
var _hand_title := Label.new()
var _groups := HBoxContainer.new()
## 役と倍率、または完成までの案内
var _summary := Label.new()
var _bench_title := Label.new()
var _bench := HFlowContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_hand_title)
	_groups.add_theme_constant_override("separation", 12)
	# 牌がないときも控えの位置が動かないよう、効果の行まで含めた高さを空けておく
	_groups.custom_minimum_size.y = TileButton.TILE_SIZE.y + 28
	add_child(_groups)
	add_child(_summary)
	add_child(_bench_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench.add_theme_constant_override("h_separation", 2)
	_bench.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_bench)
	_add_hint("牌をクリックで手牌と控えを入れ替え　3枚組（同じ種類の連番か、同じ牌3枚）を作ると強くなる")
	var yaku := PackedStringArray()
	for name in Yaku.YAKU:
		yaku.append("%s %d翻: %s" % [name, Yaku.YAKU[name]["han"], Yaku.YAKU[name]["condition"]])
	_add_hint("役　" + "　".join(yaku))


func _add_hint(text: String) -> void:
	var hint := Label.new()
	hint.text = text
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", COLOR_HINT)
	add_child(hint)


func show_tiles(tiles: TileHand) -> void:
	_tiles = tiles
	_refresh()


## 手牌のボタン。組になった牌が先、余りがあとに並ぶ。
func hand_buttons() -> Array[TileButton]:
	var buttons: Array[TileButton] = []
	for group in _groups.get_children():
		buttons.append_array(_buttons_in(group.get_child(0)))
	return buttons


func bench_buttons() -> Array[TileButton]:
	return _buttons_in(_bench)


## 組の下に出している効果。
func group_texts() -> Array[String]:
	var texts: Array[String] = []
	for group in _groups.get_children():
		if group.get_child_count() > 1:
			texts.append(group.get_child(1).text)
	return texts


func summary_text() -> String:
	return _summary.text


func _buttons_in(container: Node) -> Array[TileButton]:
	var buttons: Array[TileButton] = []
	buttons.assign(container.get_children())
	return buttons


func _refresh() -> void:
	_clear(_groups)
	_clear(_bench)
	_hand_title.text = "手牌　%d / %d" % [_tiles.hand.size(), HandJudge.HAND_SIZE]
	_bench_title.text = "控え　%d枚" % _tiles.bench.size()
	var found := HandEffects.split(_tiles.hand)
	for group in found["groups"]:
		_add_group(group["tiles"], Stats.describe([group["effect"]]))
	if not found["rest"].is_empty():
		_add_group(found["rest"], "")
	_refresh_summary()
	for tile in _tiles.bench:
		_bench.add_child(_make_button(tile, _equip))


func _refresh_summary() -> void:
	var yaku := Yaku.list(_tiles.hand)
	_summary.add_theme_color_override("font_color", COLOR_HINT if yaku.is_empty() else COLOR_COMPLETE)
	if not yaku.is_empty():
		var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
		_summary.text = "完成！　%s　→　効果 ×%.1f" % ["・".join(names), Yaku.multiplier(_tiles.hand)]
		return
	var missing := HandJudge.HAND_SIZE - _tiles.hand.size()
	var state := "あと%d枚" % missing if missing > 0 else "まだ完成していません"
	_summary.text = "%s　3枚組4つとペア1つ（またはペア7組）で完成し、役の倍率が付く" % state


func _add_group(tiles: Array[int], effect: String) -> void:
	var group := VBoxContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	group.add_child(row)
	for tile in tiles:
		row.add_child(_make_button(tile, _unequip))
	if effect != "":
		var label := Label.new()
		label.text = effect
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", COLOR_EFFECT)
		group.add_child(label)
	_groups.add_child(group)


func _make_button(tile: int, on_pressed: Callable) -> TileButton:
	var button := TileButton.new(tile)
	button.pressed.connect(on_pressed.bind(tile))
	return button


func _equip(tile: int) -> void:
	_moved(_tiles.equip(tile))


func _unequip(tile: int) -> void:
	_moved(_tiles.unequip(tile))


func _moved(success: bool) -> void:
	if success:
		_refresh()
		changed.emit()
	else:
		denied.emit()


## 押されたボタン自身の処理中にも呼ばれるので、その場では解放しない。
func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
