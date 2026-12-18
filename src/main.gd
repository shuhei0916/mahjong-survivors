extends Control
## ゲームの進行と画面の切り替え。ステージ（戦闘）から始まり、合間の画面をはさんで次のステージへ進む。
## 合間の画面には結果の見出しとステータス、次のステージへ進むボタンを置く。麻雀の要素はここから足していく。

## プレイヤーにかかっている効果（Stats.calculate に渡す形）。ランをやり直すと空に戻る
var _effects: Array[Dictionary] = []
var _level := PlayerLevel.new()
## 次に挑むステージ
var _stage_number := 1

var _stage_view: StageView
var _intermission: Control
var _route_bar: RouteBar
var _title_label: Label
var _message_label: Label
var _level_label: Label
var _stat_panel: StatPanel
var _start_button: Button
var _pause_menu: Control
## 一時停止メニューのボタンでも鳴るよう、Main と同じく一時停止中も動く
var _sound: SoundPlayer


func _ready() -> void:
	# 一時停止中も Esc を受け取れるようにする。ステージだけは一時停止で止まる
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_start_stage()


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

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.custom_minimum_size.x = 360
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)

	_title_label = _make_label("Title", 32)
	column.add_child(_title_label)
	_message_label = _make_label("Message", 16)
	column.add_child(_message_label)
	_level_label = _make_label("Level", 16)
	column.add_child(_level_label)
	_stat_panel = StatPanel.new()
	_stat_panel.name = "Stats"
	column.add_child(_stat_panel)
	_start_button = _make_button("", _start_stage)
	_start_button.name = "StartButton"
	_start_button.custom_minimum_size.y = 56
	_start_button.add_theme_font_size_override("font_size", 24)
	column.add_child(_start_button)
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
	_intermission.hide()
	_stage_view.show()
	_stage_view.start(Stage.new(_effects, randi(), _stage_number), _level)


func _show_intermission() -> void:
	_stage_view.stop()
	_stage_view.hide()
	_route_bar.current = _stage_number
	_level_label.text = "レベル %d　（EXP %d / %d）" % [_level.level, _level.exp, _level.exp_to_next()]
	_stat_panel.show_stats(Stats.calculate(_effects))
	_start_button.text = "GO（ステージ %d / %d）" % [_stage_number, StageRoute.LENGTH]
	_intermission.show()


## 決着の演出は StageView が済ませてから finished を出す。
func _on_stage_finished(stage: Stage) -> void:
	if stage.state == Stage.State.FAILED:
		_reset_run()
		_title_label.text = "ステージ %d で力尽きた" % stage.number
		_message_label.text = "ステージ1からやり直します"
	elif StageRoute.is_last(stage.number):
		_reset_run()
		_title_label.text = "ラン完走！"
		_message_label.text = "全%dステージをクリア。ステージ1からやり直します" % StageRoute.LENGTH
	else:
		var gained := _level.add_exp(stage.exp)
		_stage_number = stage.number + 1
		_title_label.text = "ステージ %d クリア！" % stage.number
		_message_label.text = "%d体撃破　EXP +%d　レベル +%d" % [stage.kills, stage.exp, gained]
	_show_intermission()


func _reset_run() -> void:
	_effects = []
	_level = PlayerLevel.new()
	_stage_number = 1
