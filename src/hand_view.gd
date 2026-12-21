class_name HandView
extends VBoxContainer
## 戦闘の合間の画面。上に場の牌（拾った牌と捨てた牌）、下の中央に手牌を並べる。
## 場の牌をクリックすると手牌に入り、手牌の牌をクリックすると場に捨てる。ドラッグで重ねると入れ替わる。
## 隣り合って組になった牌には組ごとの色の印を付け、真ん中の牌の下にセットボーナスを出す。手牌の上に持っている武器、下に13枚のバフの合計を出す。牌にカーソルを重ねるとカード（TileCard）が出る。

## 牌を動かした
signal changed
## これ以上は手牌に取れなかった
signal denied

## 組の印の色。4組とペアの順
const GROUP_COLORS: Array[Color] = [Color("7ee07e"), Color("5fb8ff"), Color("ff9d5c"), Color("d48cff"), Color("f2c14e")]
const COLOR_COMPLETE := Color("f2c14e")
const COLOR_ERROR := Color("ff6b6b")
const COLOR_PANEL := Color("14151a")
## カードと、牌や警告との間に空ける幅
const TIP_GAP := 6.0
const PANEL_PADDING := 8
## 15枚目からの牌を、手牌から離す幅
const EXTRA_GAP := 12
## 手牌の下のバフの文字の大きさと、2行分の高さ（行数が変わっても手牌が動かないよう空けておく）
const BONUS_FONT_SIZE := 16
const BONUS_HEIGHT := 56.0
## 次へ進むボタンの幅
const SIDE_WIDTH := 170.0

## 手牌を組ごとに並べ直すボタン
var sort_button := Button.new()

var _hand: TileHand
## 枠ごとに持っている武器（Weapon.LIST の番号）
var _loadout: Array[String] = Weapon.START
var _pool := HFlowContainer.new()
var _summary := Label.new()
## 手牌の枚数が合わず、次へ進めなかったときの警告
var _error := Label.new()
## 手牌の上に出す武器の名前、手牌の14枚目までの入れ物、下に出すバフの合計
var _weapons := Label.new()
var _row: HBoxContainer
var _bonuses := HFlowContainer.new()
## 15枚目からの牌（捨てるまでの仮置き）
var _extra_panel: PanelContainer
var _extra_row: HBoxContainer
## カーソルを重ねた牌のカード
var _tip := TileCard.new()
## 役・警告・右側のボタンの段
var _middle: Control
## 整理と、次へ進むボタンを置く場所
var _side := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_make_pool())
	_middle = _make_middle()
	add_child(_middle)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", EXTRA_GAP)
	_weapons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_weapons)
	add_child(bottom)
	_row = _make_row(bottom)
	_extra_row = _make_row(bottom)
	_extra_panel = _extra_row.get_parent()
	_bonuses.alignment = FlowContainer.ALIGNMENT_CENTER
	_bonuses.add_theme_constant_override("h_separation", 24)
	_bonuses.add_theme_constant_override("v_separation", 2)
	_bonuses.custom_minimum_size.y = BONUS_HEIGHT
	add_child(_bonuses)

	# 並びの外に、ほかの物より手前に出す
	_tip.top_level = true
	_tip.hide()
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
	sort_button.text = "整理"
	sort_button.pressed.connect(_sort)
	_side.add_child(sort_button)
	middle.add_child(_side)
	return middle


## 手牌を並べる入れ物を背景つきで作り、parent に加える。
func _make_row(parent: Control) -> HBoxContainer:
	var panel := _make_panel(PANEL_PADDING)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.custom_minimum_size.y = TileView.TILE_SIZE.y + TileView.MARK_GAP + TileView.MARK_HEIGHT + TileView.CAPTION_HEIGHT
	panel.add_child(row)
	parent.add_child(panel)
	return row


func _make_panel(padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.set_corner_radius_all(6)
	style.set_content_margin_all(padding)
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
	var containers: Array = [_pool] if area == TileHand.Area.POOL else [_row, _extra_row]
	var result: Array[TileView] = []
	for container: Container in containers:
		for view in container.get_children():
			result.append(view)
	return result


func weapon_text() -> String:
	return _weapons.text


func bonus_text() -> String:
	return "\n".join(PackedStringArray(_bonuses.get_children().map(func(row: EffectRow): return row.text())))


func summary_text() -> String:
	return _summary.text


func error_text() -> String:
	return _error.text


## 手牌の枚数が合わず、次へ進めないことを知らせる。牌を動かすと消える。
func show_error() -> void:
	if _hand.can_complete():
		_error.text = "整理すると完成します"
		return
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


## 並びが変わらないときは、動かせなかったわけではないので何も知らせない。
func _sort() -> void:
	if _hand.sort():
		_finish_move(true)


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
	for container: Container in [_row, _extra_row, _pool, _bonuses]:
		# クリックやドラッグをした牌の処理中にも呼ばれるので、その場では解放しない
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for i in maxi(_hand.tiles.size(), TileHand.COMPLETE_SIZE):
		var row: HBoxContainer = _extra_row if i >= TileHand.COMPLETE_SIZE else _row
		row.add_child(_make_tile(TileHand.Area.HAND, i))
	for i in _hand.pool.size():
		_pool.add_child(_make_tile(TileHand.Area.POOL, i))
	_reserve_extra_row()
	_refresh_marks()
	_weapons.text = "武器　" + Weapon.describe(_loadout)
	for effect in HandBuffs.effects(_hand):
		_bonuses.add_child(EffectRow.new(effect, BONUS_FONT_SIZE, TileCard.COLOR_VALUE, EffectRow.COLOR_NAME, true))
	_refresh_summary()


## 牌を取ったり捨てたりするたびに手牌が左右にずれて押し間違えないよう、全部取ったときの幅を先に空けておく。
func _reserve_extra_row() -> void:
	var total := _hand.count() + _hand.pool.size()
	var reserved := clampi(total, TileHand.COMPLETE_SIZE, TileHand.MAX_SIZE) - TileHand.COMPLETE_SIZE
	_extra_row.custom_minimum_size.x = TileView.TILE_SIZE.x * reserved
	_extra_panel.visible = reserved > 0


func _make_tile(area: TileHand.Area, index: int) -> TileView:
	var tiles := _hand.tiles if area == TileHand.Area.HAND else _hand.pool
	var view := TileView.new(tiles[index] if index < tiles.size() else TileHand.NONE)
	view.mouse_entered.connect(_show_tip.bind(view, area, index))
	view.mouse_exited.connect(_tip.hide)
	view.clicked.connect(click.bind(area, index))
	view.set_drag_forwarding(_start_drag.bind(view, area, index), _can_drop,
		func(_at: Vector2, data: Variant): drop(data["area"], data["index"], area, index))
	return view


## 手牌のカードは、手牌と警告を隠さないようその上に、場の牌のカードは牌のすぐ下に出す。
func _show_tip(view: TileView, area: TileHand.Area, index: int) -> void:
	if view.tile == TileHand.NONE:
		return
	var id := _hand.group_ids()[index] if area == TileHand.Area.HAND else TileHand.NONE
	var in_meld := id != TileHand.NONE and id != TileHand.PAIR
	var meld: Array[int] = []
	if in_meld:
		meld = _hand.melds()[id]
	_tip.show_tile(view.tile, meld)
	_tip.show()
	_tip.reset_size()
	var tile_rect := view.get_global_rect()
	var right := get_global_rect().end.x - _tip.size.x
	_tip.global_position.x = clampf(tile_rect.get_center().x - _tip.size.x / 2.0, global_position.x, maxf(right, global_position.x))
	if area == TileHand.Area.HAND:
		_tip.global_position.y = _middle.global_position.y - _tip.size.y - TIP_GAP
	else:
		_tip.global_position.y = tile_rect.end.y + TIP_GAP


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


## 組になった牌に組ごとの色の印を付け、組の真ん中の牌の下にセットボーナスを出す。
func _refresh_marks() -> void:
	var ids := _hand.group_ids()
	var tiles := views(TileHand.Area.HAND)
	for i in ids.size():
		tiles[i].mark = TileView.NO_MARK if ids[i] == TileHand.NONE else GROUP_COLORS[ids[i]]
		var is_center := ids[i] != TileHand.NONE and ids[i] != TileHand.PAIR and i > 0 and ids[i - 1] == ids[i] and i + 1 < ids.size() and ids[i + 1] == ids[i]
		tiles[i].caption = EffectRow.short_text(HandBuffs.set_bonus(_hand.melds()[ids[i]])) if is_center else ""


## 完成したときだけ、役と倍率を出す。
func _refresh_summary() -> void:
	var yaku := Yaku.list(_hand)
	if yaku.is_empty():
		_summary.text = ""
		return
	var names := PackedStringArray(yaku.map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_summary.text = "完成！　%s　→　すべてのバフ ×%.1f" % ["・".join(names), Yaku.multiplier(_hand)]
