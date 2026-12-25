extends RefCounted
## 難しさと手牌の育ち方の確認用。敵から逃げながら牌を拾い、自動で捨てる操縦で1ランを通し、1分ごとの様子と結果を出す（ヘッドレスで動く）。
## 環境変数 TRIALS（回数、既定 4）、SEED（最初のシード、既定 1）、GOAL（tools/auto_hand.gd の方針。fast / flush / triplets。none なら牌を拾わない、既定 fast）、
## THINK（捨てる牌を決めるまでの秒数、既定 1.5）。

const AutoHand := preload("res://tools/auto_hand.gd")
const STEP := 1.0 / 20.0


func run(_scene: Node) -> void:
	var goal := _env("GOAL", "fast")
	var first := int(_env("SEED", "1"))
	for seed in range(first, first + int(_env("TRIALS", "4"))):
		_play(goal, seed, float(_env("THINK", "1.5")))


func _env(name: String, default: String) -> String:
	return OS.get_environment(name) if OS.has_environment(name) else default


func _play(goal: String, seed: int, think: float) -> void:
	var started := Time.get_ticks_msec()
	var wall := TileWall.new(seed)
	var hand := TileHand.new()
	var dealt: Array[int] = []
	for i in TileHand.HAND_SIZE:
		dealt.append(wall.draw())
	hand.deal(dealt)
	hand.sort()
	var stage := Stage.new([], seed, wall, Weapon.equip(Weapon.START, ""))
	stage.hold(hand)
	var next_report := 60.0
	var thinking := 0.0
	var completed_at := -1.0
	while stage.state == Stage.State.PLAYING:
		stage.step(STEP, _steer(stage, goal != "none"))
		if hand.has_drawn():
			thinking += STEP
			if thinking >= think:
				thinking = 0.0
				_discard(stage, goal)
		if completed_at < 0.0 and hand.can_complete():
			completed_at = stage.time
		if stage.time >= next_report - 0.0001:
			next_report += 60.0
			print("[run]   %s 敵%3d 撃破%4d HP%3d%% ツモ%3d 地面%3d 組%d DPM %d" % [StageView.clock_text(stage.time), stage.enemies.size(), stage.kills,
				roundi(100.0 * stage.player_hp / stage.player_max_hp), _drawn(hand), stage.drops.size(), hand.active().melds().size(), roundi(AutoHand.dpm(hand.active()))])
	print("[run] %s シード%d: %s 生存%s 撃破%d ツモ%d 組%d 完成%s %d翻（計算 %.0f秒）" % [goal, seed,
		"完走" if stage.state == Stage.State.CLEARED else "失敗", StageView.clock_text(stage.time), stage.kills, _drawn(hand),
		hand.active().melds().size(), "なし" if completed_at < 0.0 else StageView.clock_text(completed_at), Yaku.han(hand.active()),
		(Time.get_ticks_msec() - started) / 1000.0])


func _drawn(hand: TileHand) -> int:
	return hand.discards.size() + (1 if hand.has_drawn() else 0)


## 方針に合わない牌を1枚捨てる。完成していて残すと決めた14枚なら捨てない。
func _discard(stage: Stage, goal: String) -> void:
	var kept := AutoHand.choose(stage.hand.tiles, goal)
	for i in range(stage.hand.tiles.size() - 1, -1, -1):
		if kept.has(stage.hand.tiles[i]):
			kept.erase(stage.hand.tiles[i])
		else:
			stage.discard(i)
			return


## 近くの敵と敵の弾から離れ、壁ぎわに寄りすぎないよう中央へも少し引かれる。拾えるときは、いちばん近い牌へも引かれる。
func _steer(stage: Stage, collects: bool) -> Vector2:
	var p := stage.player_position
	var direction := (Stage.ARENA_SIZE / 2.0 - p) / 400.0
	for enemy in stage.enemies:
		direction += _away(p, enemy.position, 220.0)
	for projectile in stage.enemy_projectiles:
		direction += _away(p, projectile.position, 90.0)
	if collects and stage.hand.can_draw() and not stage.drops.is_empty():
		var nearest: StageDrop = stage.drops[0]
		for drop in stage.drops:
			if p.distance_squared_to(drop.position) < p.distance_squared_to(nearest.position):
				nearest = drop
		direction += p.direction_to(nearest.position) * 1.2
	return direction.limit_length(1.0)


func _away(from: Vector2, threat: Vector2, reach: float) -> Vector2:
	var offset := from - threat
	var distance := maxf(offset.length(), 1.0)
	return offset / distance * maxf(0.0, reach / distance - 1.0)
