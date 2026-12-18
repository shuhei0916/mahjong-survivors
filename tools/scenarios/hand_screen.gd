extends RefCounted
## 見た目確認用。環境変数 HAND（書いた順に並ぶ）と BENCH（拾った牌）の牌を持たせて、合間の画面を出す。
## ACTIONS=b0,h3,b0>h2,h1>d,go を本物のマウス入力で順に行い、そのたびに牌を出力する（screenshot.sh で動かす）。
## h は手牌、b は拾った牌、d は捨て牌、数字は左からの番号。1つならクリック、> でつなぐとドラッグ＆ドロップ、go は次へ進むボタン。
## HOVER=h0 なら、最後にその牌へカーソルを重ねて説明を出す。

const AREAS := {"h": TileHand.Area.HAND, "b": TileHand.Area.BENCH, "d": TileHand.Area.DISCARDS}


func run(scene: Node) -> void:
	var hand: TileHand = scene._hand
	hand.deal(Tile.parse(OS.get_environment("HAND")))
	hand.clear_leftovers()
	hand.gain(Tile.parse(OS.get_environment("BENCH")))
	scene._show_intermission()
	for i in 3:
		await scene.get_tree().process_frame
	_report("はじめ", scene)
	for action in OS.get_environment("ACTIONS").split(",", false):
		var points := action.split(">")
		await _drag(scene, _position(scene, points[0]), _position(scene, points[-1]))
		_report(action, scene)
	if OS.has_environment("HOVER"):
		var position := _position(scene, OS.get_environment("HOVER"))
		for i in 3:
			await _motion(scene, position + Vector2(i, 0), 0)


## 押して動かして離す。from と to が同じならクリックになる。
func _drag(scene: Node, from: Vector2, to: Vector2) -> void:
	for i in 3:
		await _motion(scene, from + Vector2(i, 0), 0)
	await _button(scene, from, true)
	if from != to:
		for i in 11:
			await _motion(scene, from.lerp(to, i / 10.0), MOUSE_BUTTON_MASK_LEFT)
	await _button(scene, to, false)
	# 動かしたあとの並びが決まるのを待つ
	for i in 2:
		await scene.get_tree().process_frame


func _report(title: String, scene: Node) -> void:
	var hand: TileHand = scene._hand
	var tiles := hand.tiles.map(func(tile: int): return "□" if tile == TileHand.NONE else Tile.label(tile))
	print("[scenario] %s: 手牌 %s 拾った牌 [%s] 捨て牌 [%s] 「%s」 戦闘中 %s" % [title, "".join(tiles), "".join(hand.bench.map(Tile.label)),
		"".join(hand.discards.map(Tile.label)), scene._hand_view.count_text(), scene._stage_view.visible])


## 牌やボタンの中心。入力イベントはウィンドウの座標で送るので、画面の伸縮（stretch）の分を掛ける
func _position(scene: Node, point: String) -> Vector2:
	var view: HandView = scene._hand_view
	var control: Control
	if point == "go":
		control = scene._start_button
	elif point == "d":
		control = view._discards.get_parent()
	else:
		control = view.views(AREAS[point[0]])[int(point.substr(1))]
	return scene.get_viewport().get_final_transform() * control.get_global_transform_with_canvas() * (control.size / 2.0)


func _motion(scene: Node, pos: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.global_position = pos
	event.relative = Vector2(5, 5)
	event.button_mask = mask
	Input.parse_input_event(event)
	await scene.get_tree().process_frame


func _button(scene: Node, pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	Input.parse_input_event(event)
	await scene.get_tree().process_frame
