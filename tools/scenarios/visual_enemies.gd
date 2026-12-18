extends RefCounted
## 見た目確認用。ウェーブ（環境変数 STAGE、既定 8）を始めて SECONDS 秒（既定 15）ほど湧くに任せ、
## 突進の溜め・弾を撃つ敵・盲目と毒の敵を近くに置き、F3 のデバッグ表示を出す。プレイヤーは倒れないようにする。


func run(scene: Node) -> void:
	scene._stage_number = int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else 8
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	var seconds := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 15.0
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		stage.player_hp = stage.player_max_hp
		await scene.get_tree().physics_frame
	var p := stage.player_position
	stage.spawn_enemy(p + Vector2(-220, 40), "charger")
	stage.spawn_enemy(p + Vector2(0, -270), "shooter")
	var blind := stage.spawn_enemy(p + Vector2(180, 120))
	blind.statuses["blind"] = 100.0
	var poisoned := stage.spawn_enemy(p + Vector2(150, -120))
	poisoned.statuses["poison"] = 100.0
	scene._stage_view.debug_visible = true
	for i in 20:
		stage.player_hp = stage.player_max_hp
		await scene.get_tree().physics_frame
	var kinds := {}
	for enemy in stage.enemies:
		kinds[enemy.kind] = kinds.get(enemy.kind, 0) + 1
	print("[scenario] %.1f 秒　湧いた数 %d　画面上 %s　敵の弾 %d" % [stage.time, stage.spawned, kinds, stage.enemy_projectiles.size()])
