extends Control
## ゲームの進行と画面の切り替え。開始の画面からランを始め、終わると同じ画面に結果を出す。

const TITLE := "Mahjong Survivors"

var _stage_view: StageView
## 開始と結果の画面
var _menu: Control
var _title_label: Label
var _message_label: Label
var _start_button: Button
var _pause_menu: Control
## 一時停止メニューのボタンでも鳴るよう、Main と同じく一時停止中も動く
var _sound: SoundPlayer


func _ready() -> void:
	# 一時停止中も Esc を受け取れるようにする。ランだけは一時停止で止まる
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_show_menu(TITLE)


func _build_ui() -> void:
	_sound = SoundPlayer.new()
	_sound.name = "Sound"
	add_child(_sound)

	_menu = _make_menu()
	add_child(_menu)

	_stage_view = StageView.new()
	_stage_view.name = "StageView"
	_stage_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_view.finished.connect(_on_run_finished)
	_stage_view.sound = _sound
	_stage_view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage_view)

	_pause_menu = _make_pause_menu()
	add_child(_pause_menu)


func _make_menu() -> Control:
	var background := ColorRect.new()
	background.name = "Menu"
	background.color = Color("1b1d23")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	_title_label = _make_label("Title", 48)
	column.add_child(_title_label)
	_message_label = _make_label("Message", 20)
	column.add_child(_message_label)
	_start_button = _make_button("GO", _start_run)
	_start_button.name = "StartButton"
	_start_button.custom_minimum_size = Vector2(220, 64)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.add_theme_font_size_override("font_size", 28)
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


## 新しい山から13枚配り、ランを始める。
func _start_run() -> void:
	var wall := TileWall.new(randi())
	var dealt: Array[int] = []
	for i in TileHand.HAND_SIZE:
		dealt.append(wall.draw())
	var hand := TileHand.new()
	hand.deal(dealt)
	hand.sort()
	var stage := Stage.new([], randi(), wall, Weapon.equip(Weapon.START, ""))
	stage.hold(hand)
	_menu.hide()
	_stage_view.show()
	_stage_view.start(stage)


func _show_menu(title: String, message := "") -> void:
	_stage_view.stop()
	_stage_view.hide()
	_title_label.text = title
	_message_label.text = message
	_message_label.visible = message != ""
	_menu.show()


## 決着の演出は StageView が済ませてから finished を出す。
func _on_run_finished(stage: Stage) -> void:
	_show_menu("ラン完走！" if stage.state == Stage.State.CLEARED else "力尽きた", "生存 %s　%d体撃破　レベル %d" % [
		StageView.clock_text(stage.time), stage.kills, PlayerLevel.new().preview(stage.exp)["level"]])
