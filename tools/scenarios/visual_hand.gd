extends RefCounted
## 見た目と操作の確認用。環境変数 HAND（既定 12m456p789s1234z9p）の手牌でランを始め、DRAWN（既定 3m）を足元に落として拾わせる。
## 地面にも牌を並べる。CLICK=11 なら、その番号（左から0始まり）の牌を本物のマウス入力で捨てる。HOVER=0 なら最後にカーソルを重ねる（screenshot.sh で動かす）。


func run(scene: Node) -> void:
	scene._start_run()
	var view: StageView = scene._stage_view
	var stage := view.stage
	stage.spawning = false
	var hand := TileHand.new()
	hand.deal(Tile.parse(_env("HAND", "12m456p789s1234z9p")))
	hand.sort()
	stage.hold(hand)
	stage.drops.append(StageDrop.new(stage.player_position, Tile.parse(_env("DRAWN", "3m"))[0]))
	for i in 5:
		stage.drops.append(StageDrop.new(stage.player_position + Vector2(-200 + 100 * i, -150), Tile.parse("19m5p7s6z")[i]))
	for i in 3:
		await scene.get_tree().physics_frame
	_report("ツモ後", stage)
	if OS.has_environment("CLICK"):
		await _move(scene, int(OS.get_environment("CLICK")))
		await _press(scene, int(OS.get_environment("CLICK")))
		_report("捨てた後", stage)
	if OS.has_environment("HOVER"):
		await _move(scene, int(OS.get_environment("HOVER")))
	print("[scenario] 説明「%s」 完成「%s」" % [view.hover_text(), view.complete_text()])


func _env(name: String, default: String) -> String:
	return OS.get_environment(name) if OS.has_environment(name) else default


func _report(title: String, stage: Stage) -> void:
	print("[scenario] %s: 手牌 %s 捨て牌 %s 最大HP %.0f" % [title, " ".join(stage.hand.tiles.map(Tile.label)),
		" ".join(stage.hand.discards.map(Tile.label)), stage.player_max_hp])


## 入力イベントはウィンドウの座標で送るので、画面の伸縮（stretch）の分を掛ける
func _position(scene: Node, index: int) -> Vector2:
	var view: StageView = scene._stage_view
	return scene.get_viewport().get_final_transform() * view.get_global_transform_with_canvas() * view.hand_tile_rect(index).get_center()


func _move(scene: Node, index: int) -> void:
	for i in 3:
		var event := InputEventMouseMotion.new()
		event.position = _position(scene, index) + Vector2(i, 0)
		event.global_position = event.position
		Input.parse_input_event(event)
		await scene.get_tree().process_frame


func _press(scene: Node, index: int) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = _position(scene, index)
		event.global_position = event.position
		Input.parse_input_event(event)
		await scene.get_tree().process_frame
