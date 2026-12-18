extends RefCounted
## 見た目確認用。環境変数 HAND（13枚か14枚。書いた順に並ぶ）と BENCH の牌を持たせて、合間の画面を出す。
## DRAGS=14:2,0:5 のように「動かす場所:落とす場所」を並べると、本物のマウス入力で順にドラッグ＆ドロップし、
## そのたびに牌を出力する（screenshot.sh で動かす）。場所の番号は TileHand を参照。控えの空いている所も指定できる。


func run(scene: Node) -> void:
	var hand: TileHand = scene._hand
	hand.deal(Tile.parse(OS.get_environment("HAND")))
	hand.bench.clear()
	hand.gain(Tile.parse(OS.get_environment("BENCH")))
	scene._show_intermission()
	for i in 3:
		await scene.get_tree().process_frame
	_report("はじめ", hand)
	for drag in OS.get_environment("DRAGS").split(",", false):
		var places := drag.split(":")
		await _drag(scene, int(places[0]), int(places[1]))
		_report("%s のあと" % drag, hand)


func _drag(scene: Node, from: int, to: int) -> void:
	var from_pos := _window_position(scene, from)
	var to_pos := _window_position(scene, to)
	for i in 3:
		await _motion(scene, from_pos + Vector2(i, 0), 0)
	await _button(scene, from_pos, true)
	for i in 11:
		await _motion(scene, from_pos.lerp(to_pos, i / 10.0), MOUSE_BUTTON_MASK_LEFT)
	await _button(scene, to_pos, false)
	# 入れ替えたあとの並びが決まるのを待つ
	for i in 2:
		await scene.get_tree().process_frame


func _report(title: String, hand: TileHand) -> void:
	var slots := range(TileHand.PAIR + 1).map(func(slot: int): return "".join(hand.slot_tiles(slot).map(Tile.label)))
	print("[scenario] %s: 手牌 %s 控え [%s]" % [title, slots, "".join(hand.bench.map(Tile.label))])


## 場所の中心。入力イベントはウィンドウの座標で送るので、画面の伸縮（stretch）の分を掛ける
func _window_position(scene: Node, place: int) -> Vector2:
	var view: HandView = scene._hand_view
	var control: Control = view._bench.get_parent()
	var local := Vector2(control.size.x / 2.0, control.size.y - 4.0)
	if place < TileHand.BENCH:
		control = view.hand_views()[place]
		local = control.size / 2.0
	elif place - TileHand.BENCH < view.bench_views().size():
		control = view.bench_views()[place - TileHand.BENCH]
		local = control.size / 2.0
	return scene.get_viewport().get_final_transform() * control.get_global_transform_with_canvas() * local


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
