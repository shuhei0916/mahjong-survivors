class_name HandView
extends VBoxContainer
## 戦闘の合間の画面で、武器の枠4つ・ペアの枠・控えを並べる。牌はドラッグ＆ドロップで動かす。
## いっぱいの枠には、入れ替えたい牌の上に落とす。枠の下には武器の威力と、組になったボーナスか、待っている牌を出す。

## 牌を動かした
signal changed
## 枠がいっぱいで入れられなかった
signal denied

const COLOR_WEAPON := Color("7ee07e")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_NORMAL := Color("e8e8e8")
const COLOR_HINT := Color("8a8fa0")
const COLOR_SLOT := Color("14151a")
const SLOT_PADDING := 8

var _hand: TileHand
## 威力の表示に使う、プレイヤーの攻撃力
var _attack := 0.0
## 場所ごとの、牌を並べる入れ物
var _rows: Array[Container] = []
## 枠ごとの、下に出す文
var _statuses: Array[Label] = []
## 枠ごとの、威力の下に出すボーナスか待ち
var _bonuses: Array[Label] = []
var _summary := Label.new()
var _bench_title := Label.new()


func _init() -> void:
	add_theme_constant_override("separation", 10)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	add_child(slots)
	for i in TileHand.MELD_SLOTS:
		slots.add_child(_make_slot(i, "武器%d" % (i + 1)))
	slots.add_child(_make_slot(TileHand.PAIR, "ペア"))
	add_child(_summary)
	add_child(_bench_title)
	add_child(_make_bench())
	var types := PackedStringArray()
	for suit in HandWeapons.TYPES:
		var suit_name: String = Tile.SUIT_LABELS.get(suit, "字牌")
		types.append("%s=%s（%s）" % [suit_name, HandWeapons.TYPES[suit]["name"], HandWeapons.TYPES[suit]["trait"]])
	_add_hint("牌をドラッグして枠に入れると武器になる。同じ種類の連番なら威力×%s、同じ牌3枚なら×%s\n武器　%s"
		% [_number(HandWeapons.BONUSES["run"]), _number(HandWeapons.BONUSES["triplet"]), "　".join(types)])
	var yaku := PackedStringArray()
	for yaku_name in Yaku.YAKU:
		yaku.append("%s %d翻: %s" % [yaku_name, Yaku.YAKU[yaku_name]["han"], Yaku.YAKU[yaku_name]["condition"]])
	_add_hint("役　" + "　".join(yaku))


func _make_slot(area: int, title: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title_label)
	var panel := _make_panel(area)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.custom_minimum_size = Vector2(TileView.TILE_SIZE.x * TileHand.capacity(area), TileView.TILE_SIZE.y)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	_rows.append(row)
	column.add_child(panel)
	for labels in [_statuses, _bonuses]:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		labels.append(label)
		column.add_child(label)
	_bonuses[-1].add_theme_font_size_override("font_size", 14)
	return column


func _make_bench() -> Control:
	var panel := _make_panel(TileHand.BENCH)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 牌のない所に落としても、後ろの枠が受け取れるようにする
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 4)
	scroll.add_child(flow)
	_rows.append(flow)
	return panel


## 牌を落とせる場所。
func _make_panel(area: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_SLOT
	style.set_corner_radius_all(6)
	style.set_content_margin_all(SLOT_PADDING)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_drag_forwarding(Callable(), _can_drop, func(_at: Vector2, data: Variant): drop(data, area))
	return panel


func _add_hint(text: String) -> void:
	var hint := Label.new()
	hint.text = text
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", COLOR_HINT)
	add_child(hint)


func show_hand(hand: TileHand, attack: float) -> void:
	_hand = hand
	_attack = attack
	_refresh()


## その場所に並べている牌。
func tile_views(area: int) -> Array[TileView]:
	var views: Array[TileView] = []
	views.assign(_rows[area].get_children())
	return views


func status_text(area: int) -> String:
	return _statuses[area].text


func bonus_text(area: int) -> String:
	return _bonuses[area].text


func summary_text() -> String:
	return _summary.text


## ドラッグしてきた牌 {"tile", "from"} を area に落とす。onto は落とした先にあった牌。
func drop(data: Dictionary, area: int, onto := -1) -> void:
	if data["from"] == area:
		return
	if _hand.move(data["tile"], data["from"], area, onto):
		_refresh()
		changed.emit()
	else:
		denied.emit()


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("tile") and data.has("from")


func _refresh() -> void:
	for area in _rows.size():
		# ドラッグ元の牌の処理中にも呼ばれるので、その場では解放しない
		for child in _rows[area].get_children():
			_rows[area].remove_child(child)
			child.queue_free()
		for tile in _hand.areas[area]:
			_rows[area].add_child(_make_tile(tile, area))
	for area in _statuses.size():
		_refresh_status(area)
	_refresh_summary()
	_bench_title.text = "控え　%d枚" % _hand.areas[TileHand.BENCH].size()


func _make_tile(tile: int, area: int) -> TileView:
	var view := TileView.new(tile)
	view.set_drag_forwarding(_start_drag.bind(view, area), _can_drop,
		func(_at: Vector2, data: Variant): drop(data, area, tile))
	return view


func _start_drag(_at: Vector2, view: TileView, area: int) -> Dictionary:
	# 牌の中心をカーソルに合わせて見せる
	var preview := Control.new()
	var face := TileView.new(view.tile)
	face.position = -TileView.TILE_SIZE / 2.0
	preview.add_child(face)
	view.set_drag_preview(preview)
	return {"tile": view.tile, "from": area}


func _refresh_status(area: int) -> void:
	var tiles := _hand.areas[area]
	var kind := MeldFinder.kind_of(tiles)
	var bonus := ""
	var waits := MeldFinder.waits(tiles)
	if area == TileHand.PAIR:
		waits.clear()
		if tiles.size() == 1:
			waits.assign(tiles)
		bonus = "ペア！" if _hand.has_pair() else ""
	elif kind != "":
		bonus = "%s！ 威力×%s" % ["連番" if kind == "run" else "3枚揃い", _number(HandWeapons.BONUSES[kind])]
	var has_bonus := bonus != ""
	if not waits.is_empty():
		bonus = "待ち " + "・".join(PackedStringArray(waits.map(Tile.label)))
	_bonuses[area].text = bonus
	_bonuses[area].add_theme_color_override("font_color", COLOR_WEAPON if has_bonus else COLOR_COMPLETE)

	var weapon := {} if area == TileHand.PAIR else HandWeapons.of_slot(_hand, area)
	_statuses[area].text = "空き" if tiles.is_empty() else ""
	if not weapon.is_empty():
		_statuses[area].text = HandWeapons.describe(weapon, _attack)
	_statuses[area].add_theme_color_override("font_color",
		COLOR_HINT if tiles.is_empty() else (COLOR_WEAPON if has_bonus else COLOR_NORMAL))


## 2.0 は「2」、3.5 は「3.5」と表す。
func _number(value: float) -> String:
	return str(roundi(value)) if value == roundf(value) else str(value)


func _refresh_summary() -> void:
	var yaku := Yaku.list(_hand)
	_summary.add_theme_color_override("font_color", COLOR_HINT if yaku.is_empty() else COLOR_COMPLETE)
	if yaku.is_empty():
		_summary.text = "武器4つとペアが揃って完成すると、役に応じて全部の武器が強くなる"
		return
	var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_summary.text = "完成！　%s　→　全部の武器の威力 ×%.1f" % ["・".join(names), Yaku.multiplier(_hand)]
