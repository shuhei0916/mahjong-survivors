extends RefCounted
## 見た目確認用。環境変数 HAND・BENCH（「123m55z」の表記）の牌を持たせて、合間の画面を出す。
## CLICK=1 なら、控えの最初の牌を本物のマウス入力でクリックし、前後の枚数を出力する（screenshot.sh で動かす）。


func run(scene: Node) -> void:
	var tiles: TileHand = scene._tiles
	tiles.hand = Tile.parse(OS.get_environment("HAND"))
	tiles.hand.sort()
	tiles.bench = Tile.parse(OS.get_environment("BENCH"))
	tiles.bench.sort()
	scene._show_intermission()
	for i in 3:
		await scene.get_tree().process_frame
	print("[scenario] 手牌 %d枚 控え %d枚 効果 %s" % [tiles.hand.size(), tiles.bench.size(), scene._hand_view.group_texts()])
	if OS.get_environment("CLICK") != "1":
		return
	var button: TileButton = scene._hand_view.bench_buttons()[0]
	# 入力イベントはウィンドウの座標で送る。画面の伸縮（stretch）の分を掛ける
	var pos: Vector2 = scene.get_viewport().get_final_transform() * button.get_global_transform_with_canvas() * (button.size / 2)
	for i in 3:
		var motion := InputEventMouseMotion.new()
		motion.position = pos + Vector2(i, 0)
		motion.global_position = motion.position
		Input.parse_input_event(motion)
		await scene.get_tree().process_frame
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = pos + Vector2(2, 0)
		click.global_position = click.position
		Input.parse_input_event(click)
		await scene.get_tree().process_frame
	print("[scenario] クリック後: 手牌 %d枚 控え %d枚" % [tiles.hand.size(), tiles.bench.size()])
