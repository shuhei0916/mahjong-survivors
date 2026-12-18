extends RefCounted
## 見た目確認用。射程と素早さを伸ばした状態でステージを始め、射程の端に倒れない的を置いて弾を撃たせる。
## 射程の円の大きさと、飛んでいる弾の描画を撮るために使う。
## 環境変数 RANGE で射程に足す値（既定 200）、PROJECTILES で投射物の数（既定 1）、PIERCE で貫通（既定 0）を変えられる。


func run(scene: Node) -> void:
	var bonus := int(OS.get_environment("RANGE")) if OS.has_environment("RANGE") else 200
	var effects := [
		{"type": "flat", "stat": "range", "value": bonus},
		{"type": "increased", "stat": "speed", "value": 200},
	]
	var projectiles := int(OS.get_environment("PROJECTILES")) if OS.has_environment("PROJECTILES") else 1
	if projectiles > 1:
		effects.append({"type": "flat", "stat": "projectile_count", "value": projectiles - 1})
	var pierce := int(OS.get_environment("PIERCE")) if OS.has_environment("PIERCE") else 0
	if pierce > 0:
		effects.append({"type": "flat", "stat": "pierce", "value": pierce})
	scene._start_stage()
	var stage := Stage.new(effects, 1)
	stage.spawning = false
	scene._stage_view.start(stage)
	var distance := stage.attack_range() - 20.0
	for direction in [Vector2.RIGHT, Vector2(-1, -0.5).normalized()]:
		var enemy := stage.spawn_enemy(stage.player_position + direction * distance)
		enemy.hp = 100000.0
		enemy.max_hp = enemy.hp
		enemy.move_speed = 0.0
		enemy.attack = 0.0
	print("[scenario] 射程 %d、的までの距離 %d" % [stage.attack_range(), distance])
