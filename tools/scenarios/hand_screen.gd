extends RefCounted
## 見た目確認用。環境変数 HAND（武器の枠4つとペアの枠をカンマ区切り）と BENCH の牌を持たせて、合間の画面を出す。
## TO=0〜4 なら、控えの最初の牌を本物のマウス入力でその枠へドラッグ＆ドロップし、前後の牌を出力する（screenshot.sh で動かす）。
## HOLD=1 なら落とす手前で止める（ドラッグ中の見た目の確認用）。


func run(scene: Node) -> void:
	var hand := TileHand.new()
	var slots := OS.get_environment("HAND").split(",")
	for i in mini(slots.size(), TileHand.BENCH):
		hand.areas[i].assign(Tile.parse(slots[i]))
	hand.gain(Tile.parse(OS.get_environment("BENCH")))
	scene._hand = hand
	scene._show_intermission()
	for i in 3:
		await scene.get_tree().process_frame
	_report("はじめ", hand)
	if not OS.has_environment("TO"):
		return
	var view: HandView = scene._hand_view
	var to := int(OS.get_environment("TO"))
	var target: Control = view._rows[to]
	if not view.tile_views(to).is_empty():
		target = view.tile_views(to)[-1]
	var from_pos := _window_center(scene, view.tile_views(TileHand.BENCH)[0])
	var to_pos := _window_center(scene, target)
	for i in 3:
		await _motion(scene, from_pos + Vector2(i, 0), 0)
	await _button(scene, from_pos, true)
	for i in 11:
		await _motion(scene, from_pos.lerp(to_pos, i / 10.0), MOUSE_BUTTON_MASK_LEFT)
	if OS.get_environment("HOLD") == "1":
		return
	await _button(scene, to_pos, false)
	_report("ドロップ後", hand)


func _report(title: String, hand: TileHand) -> void:
	print("[scenario] %s: %s" % [title, hand.areas.map(func(a: Array): return "".join(a.map(Tile.label)))])


## 入力イベントはウィンドウの座標で送る。画面の伸縮（stretch）の分を掛ける
func _window_center(scene: Node, control: Control) -> Vector2:
	return scene.get_viewport().get_final_transform() * control.get_global_transform_with_canvas() * (control.size / 2)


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
