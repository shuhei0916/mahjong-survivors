class_name HandView
extends VBoxContainer
## 戦闘の合間の画面。上に場の牌（拾った牌と捨てた牌）、下の中央に手牌を並べる。
## 場の牌をクリックすると手牌に入り、手牌の牌をクリックすると場に捨てる。ドラッグで重ねると入れ替わる。
## 組になった枠は縁を光らせ、下に3枚のバフの合計を出す。枠の上には、その枠で持っている武器の名前を出す。牌にカーソルを重ねると説明が出る。

## 牌を動かした
signal changed
## これ以上は手牌に取れなかった
signal denied

const COLOR_BONUS := Color("7ee07e")
## 組になっていない枠のバフ
const COLOR_LOOSE := Color("8a8f9c")
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_ERROR := Color("ff6b6b")
const COLOR_PANEL := Color("14151a")
const COLOR_TIP := Color("2c303b")
## 説明と、牌や警告との間に空ける幅
const TIP_GAP := 6.0
const PANEL_PADDING := 8
const SLOT_PADDING := 4
const SLOT_GAP := 4
## 15枚目からの牌を、手牌から離す幅
const EXTRA_GAP := 8.0
## 枠の下のバフの文字の大きさと、3行分の高さ（行数が変わっても手牌が動かないよう空けておく）
const BONUS_FONT_SIZE := 14
const BONUS_HEIGHT := 66.0
## 次へ進むボタンの幅
const SIDE_WIDTH := 170.0
const AREA_HINTS := {
	TileHand.Area.HAND: "クリックで捨てる",
	TileHand.Area.POOL: "クリックで手牌へ（残すと捨てられる）",
}

var _hand: TileHand
## 枠ごとに持っている武器（Weapon.LIST の番号）
var _loadout: Array[String] = Weapon.START
var _pool := HFlowContainer.new()
var _summary := Label.new()
## 手牌の枚数が合わず、次へ進めなかったときの警告
var _error := Label.new()
## 枠ごとの、上に出す武器の名前、牌を並べる入れ物、その背景、下に出すバフ
var _weapons: Array[Label] = []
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
## 役・警告・次へ進むボタンの段
var _middle: Control
## 次へ進むボタンを置く場所
var _side := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_make_pool())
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
	_weapons.pop_back()

	_tip = _make_panel(PANEL_PADDING)
	_tip.get_theme_stylebox("panel").bg_color = COLOR_TIP
	# 並びの外に、ほかの物より手前に出す
	_tip.top_level = true
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.hide()
	_tip.add_child(_tip_label)
	add_child(_tip)


## 場の牌を並べる所。手牌の牌を落とすと捨てる。
func _make_pool() -> Control:
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = "場の牌"
	column.add_child(label)
	var panel := _make_panel(PANEL_PADDING)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.set_drag_forwarding(Callable(), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["area"], data["index"], TileHand.Area.POOL))
	column.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	_pool.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool.mouse_filter = Control.MOUSE_FILTER_PASS
	_pool.add_theme_constant_override("h_separation", 2)
	_pool.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_pool)
	return column


## 役と警告。右に次へ進むボタンを置き、文字が中央に来るよう左にも同じ幅を空ける。
func _make_middle() -> Control:
	var middle := HBoxContainer.new()
	var spacer := Control.new()
	spacer.custom_minimum_size.x = SIDE_WIDTH
	middle.add_child(spacer)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_END
	middle.add_child(texts)
	for label: Label in [_summary, _error]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texts.add_child(label)
	_summary.add_theme_color_override("font_color", COLOR_COMPLETE)
	_error.add_theme_font_size_override("font_size", 20)
	_error.add_theme_color_override("font_color", COLOR_ERROR)
	_side.custom_minimum_size.x = SIDE_WIDTH
	middle.add_child(_side)
	return middle


func _make_slot() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var weapon := Label.new()
	weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapons.append(weapon)
	column.add_child(weapon)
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
	label.add_theme_font_size_override("font_size", BONUS_FONT_SIZE)
	label.custom_minimum_size.y = BONUS_HEIGHT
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


func show_hand(hand: TileHand, loadout: Array[String] = Weapon.START) -> void:
	_hand = hand
	_loadout = loadout
	_refresh()


## 並んでいる牌。手牌は、13枚以下なら14枚目の空きも含む。
func views(area: TileHand.Area) -> Array[TileView]:
	var containers: Array = _rows + [_extra_row]
	if area == TileHand.Area.POOL:
		containers = [_pool]
	var result: Array[TileView] = []
	for container: Container in containers:
		for view in container.get_children():
			result.append(view)
	return result


func weapon_text(slot: int) -> String:
	return _weapons[slot].text


func bonus_text(slot: int) -> String:
	return _bonuses[slot].text


func summary_text() -> String:
	return _summary.text


func error_text() -> String:
	return _error.text


## 手牌の枚数が合わず、次へ進めないことを知らせる。牌を動かすと消える。
func show_error() -> void:
	_error.text = "手牌を%d枚にしてください（今は%d枚）" % [TileHand.HAND_SIZE, _hand.count()]


## 手牌の牌なら場に捨て、場の牌なら手牌に取る。
func click(area: TileHand.Area, index: int) -> void:
	if area == TileHand.Area.POOL:
		_finish_move(_hand.take(index))
	elif index < _hand.tiles.size() and _hand.tiles[index] != TileHand.NONE:
		_finish_move(_hand.discard(index))


## 牌を落とす。手牌の牌の上なら入れ替え、手牌の空いた所なら取り、場の上なら捨てる。
func drop(area: TileHand.Area, index: int, to_area: TileHand.Area, to_index := -1) -> void:
	var from_hand := area == TileHand.Area.HAND
	if to_area == TileHand.Area.POOL:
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
	_error.text = ""
	for container: Container in _rows + [_extra_row, _pool]:
		# クリックやドラッグをした牌の処理中にも呼ばれるので、その場では解放しない
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for i in maxi(_hand.tiles.size(), TileHand.COMPLETE_SIZE):
		var row: HBoxContainer = _extra_row if i >= TileHand.COMPLETE_SIZE else _rows[i / TileHand.MELD_SIZE]
		row.add_child(_make_tile(TileHand.Area.HAND, i))
	for i in _hand.pool.size():
		_pool.add_child(_make_tile(TileHand.Area.POOL, i))
	_reserve_extra_row()
	for slot in _rows.size():
		_refresh_slot(slot)
	_refresh_summary()


## 牌を取ったり捨てたりするたびに手牌が左右にずれて押し間違えないよう、全部取ったときの幅を先に空けておく。
func _reserve_extra_row() -> void:
	var total := _hand.count() + _hand.pool.size()
	var reserved := clampi(total, TileHand.COMPLETE_SIZE, TileHand.MAX_SIZE) - TileHand.COMPLETE_SIZE
	_extra_row.custom_minimum_size.x = TileView.TILE_SIZE.x * reserved
	_extra_column.visible = reserved > 0
	_extra_gap.visible = reserved > 0


func _make_tile(area: TileHand.Area, index: int) -> TileView:
	var tiles := _hand.tiles if area == TileHand.Area.HAND else _hand.pool
	var view := TileView.new(tiles[index] if index < tiles.size() else TileHand.NONE)
	view.description = _describe(area, index, view.tile)
	view.mouse_entered.connect(_show_tip.bind(view, area))
	view.mouse_exited.connect(_tip.hide)
	view.clicked.connect(click.bind(area, index))
	view.set_drag_forwarding(_start_drag.bind(view, area, index), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["area"], data["index"], area, index))
	return view


## 手牌の説明は、手牌と警告を隠さないようその上に、場の牌の説明は牌のすぐ下に出す。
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
	var effect := HandWeapons.tile_effect(tile)
	var scope := "（プレイヤー全体）" if HandWeapons.is_for_player(effect) else ""
	var lines := PackedStringArray(["%s（%s）" % [Tile.label(tile), HandWeapons.class_label(tile)]])
	lines.append("単体：%s%s" % [Stats.describe([effect]), scope])
	if tile < Tile.HONOR_START:
		lines.append("順子ボーナス：%s" % Stats.describe([HandWeapons.scaled(effect, HandWeapons.BONUSES["run"])]))
	lines.append("刻子ボーナス：%s" % Stats.describe([HandWeapons.scaled(effect, HandWeapons.BONUSES["triplet"])]))
	if area == TileHand.Area.HAND:
		var slot := index / TileHand.MELD_SIZE
		if slot < TileHand.MELD_SLOTS:
			lines.append("今の3枚の合計：%s" % Stats.describe(HandWeapons.effects(_hand, slot)).replace("\n", "、"))
		elif slot == TileHand.PAIR:
			lines.append("4つの枠が組で、ここが同じ牌2枚なら完成")
	lines.append(AREA_HINTS[area])
	return "\n".join(lines)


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
	var is_pair := slot == TileHand.PAIR
	var is_meld := not is_pair and MeldFinder.kind_of(_hand.slot_tiles(slot)) != ""
	if not is_pair:
		var armed := _loadout[slot] != Weapon.NONE
		_weapons[slot].text = Weapon.LIST[_loadout[slot]]["name"] if armed else "武器なし"
		_weapons[slot].modulate.a = 1.0 if armed else 0.4
		# 枠の幅に収まるよう短くする
		_bonuses[slot].text = Stats.describe(HandWeapons.effects(_hand, slot)).replace("クリティカル", "クリ")
		_bonuses[slot].add_theme_color_override("font_color", COLOR_BONUS if is_meld else COLOR_LOOSE)
	var lit := is_meld or (is_pair and _hand.has_pair())
	var style: StyleBoxFlat = _panels[slot].get_theme_stylebox("panel")
	style.set_border_width_all(2 if lit else 0)


## 完成したときだけ、役と倍率を出す。
func _refresh_summary() -> void:
	var yaku := Yaku.list(_hand)
	if yaku.is_empty():
		_summary.text = ""
		return
	var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_summary.text = "完成！　%s　→　全部の組のバフ ×%.1f" % ["・".join(names), Yaku.multiplier(_hand)]
