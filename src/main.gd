extends Control
## ゲームの進行と画面の切り替え。配られた牌を並べる画面から始まり、ウェーブ（戦闘）と交互に進む。
## 合間の画面では、場に並んだ拾った牌を手牌に取り、いらない牌を場に捨てて13枚に戻し、組を作って強くなる。

## 持っている牌と、敵が落とす牌の山。どちらもランをやり直すと新しくなる
var _hand: TileHand
## 枠ごとに持っている武器（Weapon.LIST の番号）。ランをやり直すと始めの武器に戻る
var _loadout: Array[String] = []
var _wall: TileWall
var _level := PlayerLevel.new()
## 次に挑むウェーブ
var _stage_number := 1

var _stage_view: StageView
var _intermission: Control
var _route_bar: RouteBar
var _title_label: Label
var _message_label: Label
var _level_label: Label
var _hand_view: HandView
var _start_button: Button
var _pause_menu: Control
## 一時停止メニューのボタンでも鳴るよう、Main と同じく一時停止中も動く
var _sound: SoundPlayer


func _ready() -> void:
	# 一時停止中も Esc を受け取れるようにする。ウェーブだけは一時停止で止まる
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_reset_run()
	_title_label.text = "配牌"
	_show_intermission()


func _build_ui() -> void:
	_sound = SoundPlayer.new()
	_sound.name = "Sound"
	add_child(_sound)

	_intermission = _make_intermission()
	add_child(_intermission)

	_stage_view = StageView.new()
	_stage_view.name = "StageView"
	_stage_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_view.finished.connect(_on_stage_finished)
	_stage_view.sound = _sound
	_stage_view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage_view)

	_pause_menu = _make_pause_menu()
	add_child(_pause_menu)


func _make_intermission() -> Control:
	var background := ColorRect.new()
	background.name = "Intermission"
	background.color = Color("1b1d23")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.hide()

	_route_bar = RouteBar.new()
	_route_bar.name = "RouteBar"
	_route_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	background.add_child(_route_bar)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	margin.add_theme_constant_override("margin_top", 60)
	background.add_child(margin)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	_title_label = _make_label("Title", 32)
	column.add_child(_title_label)
	_message_label = _make_label("Message", 16)
	column.add_child(_message_label)
	_level_label = _make_label("Level", 16)
	column.add_child(_level_label)

	_hand_view = HandView.new()
	_hand_view.name = "HandView"
	_hand_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hand_view.changed.connect(func():
		_sound.play("equip")
		_refresh_start_button())
	_hand_view.denied.connect(func(): _sound.play("deny"))
	column.add_child(_hand_view)
	_start_button = _make_button("", _start_stage)
	_start_button.name = "StartButton"
	_start_button.custom_minimum_size.y = 64
	_start_button.add_theme_font_size_override("font_size", 22)
	_hand_view.add_side_control(_start_button)
	return background


func _make_pause_menu() -> Control:
	# 半透明の幕で後ろの画面を覆い、クリックも通さない
	var overlay := ColorRect.new()
	overlay.name = "PauseMenu"
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.hide()

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 220
	menu.add_theme_constant_override("separation", 12)
	center.add_child(menu)
	var title := _make_label("Title", 20)
	title.text = "一時停止中"
	menu.add_child(title)
	menu.add_child(_make_button("再開", _toggle_pause))
	menu.add_child(_make_button("ゲームを終了", func(): get_tree().quit()))
	return overlay


func _make_label(node_name: String, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func(): _sound.play("click"))
	button.pressed.connect(on_pressed)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var paused := not _pause_menu.visible
	_pause_menu.visible = paused
	get_tree().paused = paused


func _start_stage() -> void:
	if not _hand.is_ready():
		_sound.play("deny")
		_hand_view.show_error()
		return
	_hand.clear_pool()
	_intermission.hide()
	_stage_view.show()
	_stage_view.start(Stage.new(HandBuffs.effects(_hand), randi(), _stage_number, _wall, Weapon.equip(_loadout, HandBuffs.main_suit(_hand.tiles))), _level, _hand)


func _show_intermission() -> void:
	_stage_view.stop()
	_stage_view.hide()
	_route_bar.current = _stage_number
	_message_label.visible = _message_label.text != ""
	_level_label.text = "レベル %d　（EXP %d / %d）" % [_level.level, _level.exp, _level.exp_to_next()]
	_hand_view.show_hand(_hand, _loadout)
	_start_button.text = "GO\nウェーブ %d / %d" % [_stage_number, StageRoute.LENGTH]
	_refresh_start_button()
	_intermission.show()


## 進めないときは暗くする。押せばエラーで理由が分かるよう、無効にはしない。
func _refresh_start_button() -> void:
	_start_button.modulate.a = 1.0 if _hand.is_ready() else 0.4


## 決着の演出は StageView が済ませてから finished を出す。
func _on_stage_finished(stage: Stage) -> void:
	if stage.state == Stage.State.FAILED:
		_reset_run()
		_title_label.text = "ウェーブ %d で力尽きた" % stage.number
		_message_label.text = "ウェーブ1からやり直します"
	elif StageRoute.is_last(stage.number):
		_reset_run()
		_title_label.text = "ラン完走！"
		_message_label.text = "全%dウェーブをクリア。ウェーブ1からやり直します" % StageRoute.LENGTH
	else:
		var gained := _level.add_exp(stage.exp)
		_hand.gain(stage.loot)
		_stage_number = stage.number + 1
		_title_label.text = "ウェーブ %d クリア！" % stage.number
		_message_label.text = "%d体撃破　EXP +%d　レベル +%d　牌 +%d" % [stage.kills, stage.exp, gained, stage.loot.size()]
	_show_intermission()


func _reset_run() -> void:
	_wall = TileWall.new(randi())
	_hand = TileHand.new()
	_loadout = Weapon.START.duplicate()
	var dealt: Array[int] = []
	for i in TileHand.HAND_SIZE:
		dealt.append(_wall.draw())
	_hand.deal(dealt)
	_level = PlayerLevel.new()
	_stage_number = 1
