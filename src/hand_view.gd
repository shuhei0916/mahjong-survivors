class_name HandView
extends VBoxContainer
## 戦闘の合間の画面。上に控え（拾った牌）、下の中央に手牌を並べ、牌をドラッグ＆ドロップで入れ替える。
## 手牌は3枚ずつの武器の枠4つとペアの枠に分け、枠の下に武器の威力と、組になったボーナスか待っている牌を出す。

## 牌を動かした
signal changed
## 手牌が13枚より減るので動かせなかった
signal denied

const COLOR_BONUS := Color("7ee07e")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_NORMAL := Color("e8e8e8")
const COLOR_HINT := Color("8a8fa0")
const COLOR_PANEL := Color("14151a")
const PANEL_PADDING := 8
## 手牌の左右に空ける幅。右側には次へ進むボタンを置く
const SIDE_WIDTH := 170.0

var _hand: TileHand
## 威力の表示に使う、プレイヤーの攻撃力
var _attack := 0.0
var _bench_title := Label.new()
var _bench := HFlowContainer.new()
var _summary := Label.new()
## 枠ごとの、牌を並べる入れ物と、その下に出す威力・ボーナス
var _rows: Array[HBoxContainer] = []
var _statuses: Array[Label] = []
var _bonuses: Array[Label] = []
## 手牌の右側の、ボタンを置く場所
var _side := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_bench_title)
	add_child(_make_bench())
	_add_hints()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_summary)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	# 手牌が画面の中央に来るよう、右のボタンと同じ幅を左にも空ける
	var spacer := Control.new()
	spacer.custom_minimum_size.x = SIDE_WIDTH
	bottom.add_child(spacer)
	for slot in TileHand.MELD_SLOTS:
		bottom.add_child(_make_slot("武器%d" % (slot + 1)))
	bottom.add_child(_make_slot("ペア"))
	_side.custom_minimum_size.x = SIDE_WIDTH
	_side.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_side)


func _make_bench() -> Control:
	var panel := _make_panel()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# 牌のない所に落としたら、控えの空いている所に落としたことにする
	panel.set_drag_forwarding(Callable(), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["from"], TileHand.BENCH + _hand.bench.size()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	_bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench.mouse_filter = Control.MOUSE_FILTER_PASS
	_bench.alignment = FlowContainer.ALIGNMENT_CENTER
	_bench.add_theme_constant_override("h_separation", 2)
	_bench.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_bench)
	return panel


func _make_slot(title: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.add_child(_make_centered_label(title))
	var panel := _make_panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	panel.add_child(row)
	_rows.append(row)
	column.add_child(panel)
	for labels in [_statuses, _bonuses]:
		var label := _make_centered_label("")
		labels.append(label)
		column.add_child(label)
	_bonuses[-1].add_theme_font_size_override("font_size", 14)
	return column


func _make_centered_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.set_corner_radius_all(6)
	style.set_content_margin_all(PANEL_PADDING)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _add_hints() -> void:
	var types := PackedStringArray()
	for suit in HandWeapons.TYPES:
		var suit_name: String = Tile.SUIT_LABELS.get(suit, "字牌")
		types.append("%s=%s（%s）" % [suit_name, HandWeapons.TYPES[suit]["name"], HandWeapons.TYPES[suit]["trait"]])
	var yaku := PackedStringArray()
	for yaku_name in Yaku.YAKU:
		yaku.append("%s %d翻: %s" % [yaku_name, Yaku.YAKU[yaku_name]["han"], Yaku.YAKU[yaku_name]["condition"]])
	for text in [
		"牌をドラッグして重ねると入れ替わる。3枚が同じ種類の連番なら威力×%s、同じ牌なら×%s" \
			% [_number(HandWeapons.BONUSES["run"]), _number(HandWeapons.BONUSES["triplet"])],
		"武器　" + "　".join(types),
		"役　" + "　".join(yaku),
	]:
		var hint := _make_centered_label(text)
		hint.add_theme_font_size_override("font_size", 14)
		hint.add_theme_color_override("font_color", COLOR_HINT)
		add_child(hint)


## 手牌の右側に、次へ進むボタンなどを置く。
func add_side_control(control: Control) -> void:
	_side.add_child(control)


func show_hand(hand: TileHand, attack: float) -> void:
	_hand = hand
	_attack = attack
	_refresh()


## 手牌の13か所と14枚目の場所。
func hand_views() -> Array[TileView]:
	var views: Array[TileView] = []
	for row in _rows:
		for view in row.get_children():
			views.append(view)
	return views


func bench_views() -> Array[TileView]:
	var views: Array[TileView] = []
	views.assign(_bench.get_children())
	return views


func status_text(slot: int) -> String:
	return _statuses[slot].text


func bonus_text(slot: int) -> String:
	return _bonuses[slot].text


func summary_text() -> String:
	return _summary.text


## from の牌を to に落とす（場所の番号は TileHand を参照）。
func drop(from: int, to: int) -> void:
	if from == to or (from >= TileHand.BENCH and to >= TileHand.BENCH):
		return
	if _hand.move(from, to):
		_refresh()
		changed.emit()
	else:
		denied.emit()


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("from")


func _refresh() -> void:
	for container: Container in _rows + [_bench]:
		# ドラッグ元の牌の処理中にも呼ばれるので、その場では解放しない
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for place in TileHand.BENCH:
		_rows[mini(place / TileHand.MELD_SIZE, TileHand.PAIR)].add_child(_make_tile(place))
	for i in _hand.bench.size():
		_bench.add_child(_make_tile(TileHand.BENCH + i))
	_bench_title.text = "控え　%d枚（次のウェーブに進むと捨てられる）" % _hand.bench.size()
	for slot in _rows.size():
		_refresh_slot(slot)
	_refresh_summary()


func _make_tile(place: int) -> TileView:
	var view := TileView.new(_hand.tile_at(place))
	view.set_drag_forwarding(_start_drag.bind(view, place), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["from"], place))
	return view


func _start_drag(_at: Vector2, view: TileView, place: int) -> Variant:
	if view.tile == TileHand.NONE:
		return null
	# 牌の中心をカーソルに合わせて見せる
	var preview := Control.new()
	var face := TileView.new(view.tile)
	face.position = -TileView.TILE_SIZE / 2.0
	preview.add_child(face)
	view.set_drag_preview(preview)
	return {"from": place}


func _refresh_slot(slot: int) -> void:
	var tiles := _hand.slot_tiles(slot)
	var bonus := ""
	var waits: Array[int] = []
	if slot == TileHand.PAIR:
		if _hand.has_pair():
			bonus = "ペア！"
		elif tiles.size() == 1:
			waits = tiles
	else:
		var kind := MeldFinder.kind_of(tiles)
		if kind != "":
			bonus = "%s！ 威力×%s" % ["連番" if kind == "run" else "3枚揃い", _number(HandWeapons.BONUSES[kind])]
		waits = MeldFinder.waits(tiles)
		_statuses[slot].text = HandWeapons.describe(HandWeapons.of_slot(_hand, slot), _attack)
		_statuses[slot].add_theme_color_override("font_color", COLOR_NORMAL if bonus == "" else COLOR_BONUS)
	_bonuses[slot].add_theme_color_override("font_color", COLOR_COMPLETE if bonus == "" else COLOR_BONUS)
	if not waits.is_empty():
		bonus = "待ち " + "・".join(PackedStringArray(waits.map(Tile.label)))
	_bonuses[slot].text = bonus


func _refresh_summary() -> void:
	var yaku := Yaku.list(_hand)
	_summary.add_theme_color_override("font_color", COLOR_HINT if yaku.is_empty() else COLOR_COMPLETE)
	if yaku.is_empty():
		_summary.text = "武器4つが組になり、ペアも揃って完成すると、役に応じて全部の武器が強くなる"
		return
	var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_summary.text = "完成！　%s　→　全部の武器の威力 ×%.1f" % ["・".join(names), Yaku.multiplier(_hand)]


## 2.0 は「2」、3.5 は「3.5」と表す。
func _number(value: float) -> String:
	return str(roundi(value)) if value == roundf(value) else str(value)
