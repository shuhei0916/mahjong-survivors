class_name HandView
extends VBoxContainer
## 戦闘の合間の画面。上に拾った牌と捨て牌、下の中央に手牌を並べる。
## 拾った牌や捨て牌をクリックすると手牌に入り、手牌の牌をクリックすると捨てる。ドラッグで重ねると入れ替わる。
## 組になった枠は縁を光らせ、下に得られる倍率を出す。牌にカーソルを重ねると説明が出る。

## 牌を動かした
signal changed
## これ以上は手牌に取れなかった
signal denied

const COLOR_BONUS := Color("7ee07e")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_TEXT := Color("e8e8e8")
const COLOR_ERROR := Color("ff6b6b")
const COLOR_PANEL := Color("14151a")
const COLOR_TIP := Color("2c303b")
## 説明と、牌や枚数の表示との間に空ける幅
const TIP_GAP := 6.0
const PANEL_PADDING := 8
const SLOT_PADDING := 4
const SLOT_GAP := 4
## 15枚目からの牌を、手牌から離す幅
const EXTRA_GAP := 8.0
## 捨て牌を並べる列の数。本物の麻雀と同じく6枚ずつ
const DISCARD_COLUMNS := 6
## 次へ進むボタンの幅
const SIDE_WIDTH := 170.0
const AREA_HINTS := {
	TileHand.Area.HAND: "クリックで捨てる",
	TileHand.Area.BENCH: "クリックで手牌へ",
	TileHand.Area.DISCARDS: "クリックで手牌に戻す",
}

var _hand: TileHand
var _bench := HFlowContainer.new()
var _discards := GridContainer.new()
var _summary := Label.new()
var _count := Label.new()
## 枠ごとの、牌を並べる入れ物、その背景、下に出す倍率
var _rows: Array[HBoxContainer] = []
var _panels: Array[PanelContainer] = []
var _bonuses: Array[Label] = []
## 15枚目からの牌（捨てるまでの仮置き）
var _extra_gap := Control.new()
var _extra_column: Control
var _extra_row: HBoxContainer
## カーソルを重ねた牌の説明
var _tip: PanelContainer
var _tip_label := Label.new()
## 役・枚数・次へ進むボタンの段
var _middle: Control
## 次へ進むボタンを置く場所
var _side := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_theme_constant_override("separation", 12)
	add_child(top)
	_bench.add_theme_constant_override("h_separation", 2)
	_bench.add_theme_constant_override("v_separation", 4)
	top.add_child(_make_pool("拾った牌", _bench))
	_discards.columns = DISCARD_COLUMNS
	_discards.add_theme_constant_override("h_separation", 2)
	_discards.add_theme_constant_override("v_separation", 4)
	top.add_child(_make_pool("捨て牌", _discards))

	_middle = _make_middle()
	add_child(_middle)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", SLOT_GAP)
	add_child(bottom)
	for slot in TileHand.PAIR + 1:
		bottom.add_child(_make_slot())
	_extra_gap.custom_minimum_size.x = EXTRA_GAP
	bottom.add_child(_extra_gap)
	_extra_column = _make_slot()
	bottom.add_child(_extra_column)
	_extra_row = _rows.pop_back()
	_panels.pop_back()
	_bonuses.pop_back()

	_tip = _make_panel(PANEL_PADDING)
	_tip.get_theme_stylebox("panel").bg_color = COLOR_TIP
	# 並びの外に、ほかの物より手前に出す
	_tip.top_level = true
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.hide()
	_tip.add_child(_tip_label)
	add_child(_tip)


## 拾った牌や捨て牌を並べる所。手牌の牌を落とすと捨てる。
func _make_pool(title: String, container: Container) -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = title
	column.add_child(label)
	var panel := _make_panel(PANEL_PADDING)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.set_drag_forwarding(Callable(), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["area"], data["index"], TileHand.Area.DISCARDS))
	column.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(container)
	return column


## 役と手牌の枚数。右に次へ進むボタンを置き、文字が中央に来るよう左にも同じ幅を空ける。
func _make_middle() -> Control:
	var middle := HBoxContainer.new()
	var spacer := Control.new()
	spacer.custom_minimum_size.x = SIDE_WIDTH
	middle.add_child(spacer)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_END
	middle.add_child(texts)
	for label: Label in [_summary, _count]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texts.add_child(label)
	_summary.add_theme_color_override("font_color", COLOR_COMPLETE)
	_count.add_theme_font_size_override("font_size", 20)
	_side.custom_minimum_size.x = SIDE_WIDTH
	middle.add_child(_side)
	return middle


func _make_slot() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var panel := _make_panel(SLOT_PADDING)
	_panels.append(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.custom_minimum_size.y = TileView.TILE_SIZE.y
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


func _make_panel(padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.set_corner_radius_all(6)
	style.set_content_margin_all(padding)
	style.border_color = COLOR_BONUS
	panel.add_theme_stylebox_override("panel", style)
	return panel


## 手牌の右上に、次へ進むボタンを置く。
func add_side_control(control: Control) -> void:
	_side.add_child(control)


func show_hand(hand: TileHand) -> void:
	_hand = hand
	_refresh()


## 並んでいる牌。手牌は、13枚以下なら14枚目の空きも含む。
func views(area: TileHand.Area) -> Array[TileView]:
	var containers: Array = _rows + [_extra_row]
	if area == TileHand.Area.BENCH:
		containers = [_bench]
	elif area == TileHand.Area.DISCARDS:
		containers = [_discards]
	var result: Array[TileView] = []
	for container: Container in containers:
		for view in container.get_children():
			result.append(view)
	return result


func bonus_text(slot: int) -> String:
	return _bonuses[slot].text


func summary_text() -> String:
	return _summary.text


func count_text() -> String:
	return _count.text


## 手牌の枚数が合わず、次へ進めないことを知らせる。牌を動かすと消える。
func show_error() -> void:
	_count.text = "手牌を%d枚にしてください（今は%d枚）" % [TileHand.HAND_SIZE, _hand.count()]
	_count.add_theme_color_override("font_color", COLOR_ERROR)


## 手牌の牌なら捨て、ほかの牌なら手牌に取る。
func click(area: TileHand.Area, index: int) -> void:
	if area != TileHand.Area.HAND:
		_finish_move(_hand.take(area, index))
	elif index < _hand.tiles.size() and _hand.tiles[index] != TileHand.NONE:
		_finish_move(_hand.discard(index))


## 牌を落とす。手牌の牌の上なら入れ替え、手牌の空いた所なら取り、手牌の外なら捨てる。
func drop(area: TileHand.Area, index: int, to_area: TileHand.Area, to_index := -1) -> void:
	var from_hand := area == TileHand.Area.HAND
	if to_area != TileHand.Area.HAND:
		if from_hand:
			click(area, index)
	elif to_index < _hand.tiles.size():
		if not (from_hand and index == to_index):
			_finish_move(_hand.swap(area, index, to_index))
	elif not from_hand:
		click(area, index)


func _finish_move(moved: bool) -> void:
	if moved:
		_refresh()
		changed.emit()
	else:
		denied.emit()


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("area")


func _refresh() -> void:
	_tip.hide()
	for container: Container in _rows + [_extra_row, _bench, _discards]:
		# クリックやドラッグをした牌の処理中にも呼ばれるので、その場では解放しない
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for i in maxi(_hand.tiles.size(), TileHand.COMPLETE_SIZE):
		var row: HBoxContainer = _extra_row if i >= TileHand.COMPLETE_SIZE else _rows[i / TileHand.MELD_SIZE]
		row.add_child(_make_tile(TileHand.Area.HAND, i))
	for i in _hand.bench.size():
		_bench.add_child(_make_tile(TileHand.Area.BENCH, i))
	for i in _hand.discards.size():
		_discards.add_child(_make_tile(TileHand.Area.DISCARDS, i))
	_reserve_extra_row()
	for slot in _rows.size():
		_refresh_slot(slot)
	_refresh_summary()
	_refresh_count()


## 牌を取ったり捨てたりするたびに手牌が左右にずれて押し間違えないよう、全部取ったときの幅を先に空けておく。
func _reserve_extra_row() -> void:
	var total := _hand.count() + _hand.bench.size() + _hand.discards.size()
	var reserved := clampi(total, TileHand.COMPLETE_SIZE, TileHand.MAX_SIZE) - TileHand.COMPLETE_SIZE
	_extra_row.custom_minimum_size.x = TileView.TILE_SIZE.x * reserved
	_extra_column.visible = reserved > 0
	_extra_gap.visible = reserved > 0


func _make_tile(area: TileHand.Area, index: int) -> TileView:
	var tiles := _hand.tiles
	if area == TileHand.Area.BENCH:
		tiles = _hand.bench
	elif area == TileHand.Area.DISCARDS:
		tiles = _hand.discards
	var view := TileView.new(tiles[index] if index < tiles.size() else TileHand.NONE)
	view.description = _describe(area, index, view.tile)
	view.mouse_entered.connect(_show_tip.bind(view, area))
	view.mouse_exited.connect(_tip.hide)
	view.clicked.connect(click.bind(area, index))
	view.set_drag_forwarding(_start_drag.bind(view, area, index), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["area"], data["index"], area, index))
	return view


## 手牌の説明は、手牌と枚数を隠さないようその上に、ほかの牌の説明は牌のすぐ下に出す。
func _show_tip(view: TileView, area: TileHand.Area) -> void:
	if view.description == "":
		return
	_tip_label.text = view.description
	_tip.show()
	_tip.reset_size()
	var tile_rect := view.get_global_rect()
	var right := get_global_rect().end.x - _tip.size.x
	_tip.global_position.x = clampf(tile_rect.get_center().x - _tip.size.x / 2.0, global_position.x, maxf(right, global_position.x))
	if area == TileHand.Area.HAND:
		_tip.global_position.y = _middle.global_position.y - _tip.size.y - TIP_GAP
	else:
		_tip.global_position.y = tile_rect.end.y + TIP_GAP


## 牌にカーソルを重ねたときの説明。
func _describe(area: TileHand.Area, index: int, tile: int) -> String:
	if tile == TileHand.NONE:
		return ""
	var lines := PackedStringArray([Tile.label(tile)])
	var slot := index / TileHand.MELD_SIZE
	if area == TileHand.Area.HAND and slot < TileHand.MELD_SLOTS:
		var tiles := _hand.slot_tiles(slot)
		lines.append("この3枚は%s" % _describe_weapon(HandWeapons.main_suit(tiles)))
		match MeldFinder.kind_of(tiles):
			"run":
				lines.append("連番なので威力 ×%d" % roundi(HandWeapons.BONUSES["run"]))
			"triplet":
				lines.append("同じ牌3枚なので威力 ×%d" % roundi(HandWeapons.BONUSES["triplet"]))
			_:
				lines.append("左から順の連番か同じ牌3枚にすると強くなる")
	elif area == TileHand.Area.HAND and index < TileHand.COMPLETE_SIZE:
		lines.append("武器4つが組で、ここが同じ牌2枚なら完成")
	else:
		lines.append(_describe_weapon(Tile.suit(tile)))
	lines.append(AREA_HINTS[area])
	return "\n".join(lines)


func _describe_weapon(suit: String) -> String:
	return "%sの武器: %s" % [HandWeapons.TYPES[suit]["name"], HandWeapons.TYPES[suit]["trait"]]


func _start_drag(_at: Vector2, view: TileView, area: TileHand.Area, index: int) -> Variant:
	if view.tile == TileHand.NONE:
		return null
	view.cancel_click()
	# 牌の中心をカーソルに合わせて見せる
	var preview := Control.new()
	var face := TileView.new(view.tile)
	face.position = -TileView.TILE_SIZE / 2.0
	preview.add_child(face)
	view.set_drag_preview(preview)
	return {"area": area, "index": index}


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


func _refresh_count() -> void:
	var surplus := _hand.count() - TileHand.HAND_SIZE
	_count.text = "手牌 %d枚" % _hand.count()
	if not _hand.is_ready():
		_count.text += "　あと%d枚捨てる" % surplus if surplus > 0 else "　あと%d枚足りない" % -surplus
	_count.add_theme_color_override("font_color", COLOR_TEXT if _hand.is_ready() else COLOR_COMPLETE)
