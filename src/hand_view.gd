class_name HandView
extends VBoxContainer
## 戦闘の合間の画面。上に控え（拾った牌）、下の中央に手牌を並べ、牌をドラッグ＆ドロップで入れ替える。
## 手牌は3枚ずつの武器の枠4つとペアの枠に分け、組になった枠は縁を光らせ、下に得られる倍率を出す。

## 牌を動かした
signal changed
## 手牌が13枚より減るので動かせなかった
signal denied

const COLOR_BONUS := Color("7ee07e")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_PANEL := Color("14151a")
const PANEL_PADDING := 8
## 手牌の左右に空ける幅。右側には次へ進むボタンを置く
const SIDE_WIDTH := 170.0

var _hand: TileHand
var _bench_title := Label.new()
var _bench := HFlowContainer.new()
var _summary := Label.new()
## 枠ごとの、牌を並べる入れ物、その背景、下に出す倍率
var _rows: Array[HBoxContainer] = []
var _panels: Array[PanelContainer] = []
var _bonuses: Array[Label] = []
## 手牌の右側の、ボタンを置く場所
var _side := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_bench_title)
	add_child(_make_bench())
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_color_override("font_color", COLOR_COMPLETE)
	add_child(_summary)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	# 手牌が画面の中央に来るよう、右のボタンと同じ幅を左にも空ける
	var spacer := Control.new()
	spacer.custom_minimum_size.x = SIDE_WIDTH
	bottom.add_child(spacer)
	for slot in TileHand.PAIR + 1:
		bottom.add_child(_make_slot())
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


func _make_slot() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var panel := _make_panel()
	_panels.append(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	panel.add_child(row)
	_rows.append(row)
	column.add_child(panel)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", COLOR_BONUS)
	_bonuses.append(label)
	column.add_child(label)
	return column


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.set_corner_radius_all(6)
	style.set_content_margin_all(PANEL_PADDING)
	style.border_color = COLOR_BONUS
	panel.add_theme_stylebox_override("panel", style)
	return panel


## 手牌の右側に、次へ進むボタンなどを置く。
func add_side_control(control: Control) -> void:
	_side.add_child(control)


func show_hand(hand: TileHand) -> void:
	_hand = hand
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
	# ペアには単独の効果がないので、揃ったことを縁だけで示す
	var bonus := HandWeapons.bonus(_hand.slot_tiles(slot))
	_bonuses[slot].text = "威力 ×%d" % roundi(bonus) if bonus > 1.0 else ""
	var lit := bonus > 1.0 or (slot == TileHand.PAIR and _hand.has_pair())
	var style: StyleBoxFlat = _panels[slot].get_theme_stylebox("panel")
	style.set_border_width_all(2 if lit else 0)


## 完成したときだけ、役と倍率を出す。
func _refresh_summary() -> void:
	var yaku := Yaku.list(_hand)
	if yaku.is_empty():
		_summary.text = ""
		return
	var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_summary.text = "完成！　%s　→　全部の武器の威力 ×%.1f" % ["・".join(names), Yaku.multiplier(_hand)]
