extends GutTest
## 敵どうしの押し合い、状態異常による動きの変化、敵の種類、湧き方。

const NO_CRIT := {"type": "more", "stat": "crit_chance", "value": -100}


func _stage(number := 1) -> Stage:
	var stage := Stage.new([NO_CRIT], 1, number)
	stage.spawning = false
	stage.duration = 1000.0
	return stage


# 倒れず攻撃しない敵
func _dummy(stage: Stage, offset: Vector2, kind := "chaser") -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset, kind)
	enemy.hp = 100000.0
	enemy.max_hp = enemy.hp
	enemy.attack = 0.0
	return enemy


func _run(stage: Stage, seconds: float, move := Vector2.ZERO) -> void:
	for i in roundi(seconds / 0.05):
		stage.step(0.05, move)


# --- 敵どうしの押し合い ---

func test_重なった敵どうしは押し合って離れる():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 4))
	a.move_speed = 0.0
	b.move_speed = 0.0

	_run(stage, 1.0)

	assert_gt(a.position.distance_to(b.position), (a.radius + b.radius) * 0.9)


func test_まったく同じ位置に重なった敵も離れる():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 0))
	a.move_speed = 0.0
	b.move_speed = 0.0

	_run(stage, 1.0)

	assert_gt(a.position.distance_to(b.position), (a.radius + b.radius) * 0.9)


func test_離れている敵は押し合わない():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 100))
	a.move_speed = 0.0
	b.move_speed = 0.0
	var a_start := a.position

	_run(stage, 1.0)

	assert_eq(a.position, a_start)


# --- 状態異常による動きの変化 ---

func test_盲目の敵はプレイヤーを見失いうろうろする():
	var normal := _stage()
	var blinded := _stage()
	var chaser := _dummy(normal, Vector2(-300, 0))
	var lost := _dummy(blinded, Vector2(-300, 0))
	lost.statuses["blind"] = 1000.0
	var lost_start := lost.position

	_run(normal, 2.0)
	_run(blinded, 2.0)

	var approached := 300.0 - normal.player_position.distance_to(chaser.position)
	var lost_approached := 300.0 - blinded.player_position.distance_to(lost.position)
	assert_almost_eq(approached, chaser.move_speed * 2.0, 1.0)
	assert_ne(lost.position, lost_start, "止まってはいない")
	assert_lt(lost_approached, approached * 0.6, "まっすぐは向かってこない")


func test_盲目の敵はうろつく向きをときどき変える():
	var stage := _stage()
	var lost := _dummy(stage, Vector2(-300, 0))
	lost.statuses["blind"] = 1000.0
	var directions := {}

	for i in 60:
		var before := lost.position
		stage.step(0.05, Vector2.ZERO)
		directions[before.direction_to(lost.position).snapped(Vector2(0.01, 0.01))] = true

	assert_gt(directions.size(), 1)


func test_毒の敵は動きが鈍る():
	var stage := _stage()
	var enemy := _dummy(stage, Vector2(-300, 0))
	enemy.statuses["poison"] = 1000.0
	enemy.poison_dps = 0.0
	var start := enemy.position

	_run(stage, 1.0)

	assert_almost_eq(start.distance_to(enemy.position), enemy.move_speed * Stage.POISON_SLOW, 1.0)


# --- 突進する敵 ---

func test_突進する敵は近づくと溜めてから一気に突っ込む():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")
	var start := charger.position

	_run(stage, Stage.CHARGE_WINDUP - 0.1)
	assert_eq(charger.position, start, "溜めている間は止まる")
	assert_eq(stage.take_events(), ["charge"])

	_run(stage, 0.2)
	assert_gt(start.distance_to(charger.position), charger.move_speed * Stage.CHARGE_WINDUP, "普段よりずっと速い")


func test_突進は溜めはじめたときの向きにまっすぐ進む():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")

	_run(stage, Stage.CHARGE_WINDUP - 0.1)
	# 溜めている間にプレイヤーが動いても、突進の向きは変わらない
	stage.player_position += Vector2(0, 150)
	_run(stage, 0.3)

	assert_almost_eq(charger.position.y, Stage.ARENA_SIZE.y / 2.0, 0.5)


func test_突進する敵は遠いうちはふつうに近づく():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-500, 0), "charger")
	var start := charger.position

	_run(stage, 1.0)

	assert_almost_eq(start.distance_to(charger.position), charger.move_speed, 1.0)
	assert_eq(stage.take_events(), [])


# --- 弾を撃つ敵 ---

func test_弾を撃つ敵は間合いを保ってプレイヤーに向けて弾を撃つ():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	var start := shooter.position

	_run(stage, Stage.SHOOT_INTERVAL + 0.1)

	assert_almost_eq(shooter.position.x, start.x, 1.0, "ちょうどよい間合いなら動かない")
	assert_eq(stage.enemy_projectiles.size(), 1)
	if stage.enemy_projectiles.size() == 1:
		assert_gt(stage.enemy_projectiles[0].velocity.x, 0.0, "プレイヤーの方へ飛ぶ")
	assert_true(stage.take_events().has("enemy_shoot"))


func test_弾を撃つ敵は近づかれると離れる():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-100, 0), "shooter")

	_run(stage, 0.5)

	assert_gt(stage.player_position.distance_to(shooter.position), 100.0)


func test_敵の弾に当たるとダメージを受けて弾は消える():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	shooter.attack = 10.0

	_run(stage, Stage.SHOOT_INTERVAL + Stage.SHOOTER_DISTANCE / Stage.ENEMY_PROJECTILE_SPEED + 0.2)

	# 攻撃力10 × 100 / (100 + 防御10)
	assert_almost_eq(stage.player_hp, stage.player_max_hp - 10.0 * 100.0 / 110.0, 0.01)
	assert_eq(stage.enemy_projectiles.size(), 0)


func test_敵の弾はよければ当たらず遠くまで飛ぶと消える():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	shooter.attack = 10.0

	_run(stage, Stage.SHOOT_INTERVAL + 0.05)
	stage.enemies.erase(shooter)
	# 横に逃げて弾をかわす
	_run(stage, 1.0, Vector2.DOWN)
	assert_eq(stage.enemy_projectiles.size(), 1, "まだ飛んでいる")
	_run(stage, 3.0)

	assert_eq(stage.player_hp, stage.player_max_hp)
	assert_eq(stage.enemy_projectiles.size(), 0)


func test_盲目の敵は突進も射撃もしない():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")
	var shooter := _dummy(stage, Vector2(0, -Stage.SHOOTER_DISTANCE), "shooter")
	charger.statuses["blind"] = 1000.0
	shooter.statuses["blind"] = 1000.0

	_run(stage, 4.0)

	var events := stage.take_events()
	assert_false(events.has("charge"))
	assert_false(events.has("enemy_shoot"))
	assert_eq(stage.enemy_projectiles.size(), 0)


# --- 敵の種類の出方 ---

func test_序盤は追いかけてくる敵だけで中盤から突進と射撃の敵が加わる():
	assert_eq(Stage.kind_weights(1).keys(), ["chaser"])
	assert_eq(Stage.kind_weights(Stage.CHARGER_FROM - 1).keys(), ["chaser"])
	assert_true(Stage.kind_weights(Stage.CHARGER_FROM).has("charger"))
	assert_false(Stage.kind_weights(Stage.CHARGER_FROM).has("shooter"))
	assert_true(Stage.kind_weights(Stage.SHOOTER_FROM).has("shooter"))


func test_後のステージほど追いかけてくる敵以外の割合が増える():
	var mid := Stage.kind_weights(Stage.SHOOTER_FROM)
	var last := Stage.kind_weights(StageRoute.LENGTH)

	assert_gt(last["charger"] / last["chaser"], mid["charger"] / mid["chaser"])


func test_湧く敵は重みに応じた種類になる():
	var stage := Stage.new([], 3, StageRoute.LENGTH)
	stage.duration = 1000.0
	var kinds := {}
	for i in 1000:
		stage.step(0.1, Vector2.ZERO)
		for enemy in stage.enemies:
			kinds[enemy.kind] = true
		stage.enemies.clear()

	assert_eq(kinds.keys().size(), 3, "湧いた種類: %s" % [kinds.keys()])


func test_種類ごとに強さが違う():
	var stage := _stage()
	var chaser := stage.spawn_enemy(Vector2.ZERO)
	var charger := stage.spawn_enemy(Vector2.ZERO, "charger")
	var shooter := stage.spawn_enemy(Vector2.ZERO, "shooter")

	assert_gt(charger.max_hp, chaser.max_hp)
	assert_lt(shooter.max_hp, chaser.max_hp)


# --- 湧き方 ---

func test_毎秒の湧く数はステージの終わりに向けて指数関数的に増える():
	var stage := Stage.new([], 1)
	var start := stage.spawn_rate(0.0)
	var middle := stage.spawn_rate(stage.duration / 2.0)
	var end := stage.spawn_rate(stage.duration)

	assert_almost_eq(end / start, Stage.SPAWN_RATE_END / Stage.SPAWN_RATE_START, 0.001)
	assert_almost_eq(middle / start, end / middle, 0.001, "同じ時間で同じ倍率だけ増える")


func test_後のステージほど同じ時刻に湧く数が多い():
	var first := Stage.new([], 1, 1)
	var third := Stage.new([], 1, 3)
	var last := Stage.new([], 1, StageRoute.LENGTH)
	# 時間の長さの違いを除くため、同じ時刻の割合で比べる
	for ratio in [0.0, 0.5, 1.0]:
		var rate_first := first.spawn_rate(first.duration * ratio)
		assert_almost_eq(third.spawn_rate(third.duration * ratio), rate_first * Stage.count_multiplier(3), 0.0001)
		assert_almost_eq(last.spawn_rate(last.duration * ratio), rate_first * Stage.count_multiplier(StageRoute.LENGTH), 0.0001)
	assert_gt(Stage.count_multiplier(3), Stage.count_multiplier(1))
	assert_eq(Stage.count_multiplier(1), 1.0)


func test_実際に湧いた数は予定の累計に沿う():
	var stage := Stage.new([], 1)
	var half := stage.duration / 2.0
	_run_until(stage, half)
	var first_half := stage.spawned

	assert_almost_eq(float(first_half), stage.expected_spawns(half), 1.0)
	_run_until(stage, stage.duration - 0.05)
	assert_almost_eq(float(stage.spawned), stage.expected_spawns(stage.duration - 0.05), 1.0)
	assert_gt(stage.spawned - first_half, first_half * 2, "後半は前半よりずっと多く湧く")


func _run_until(stage: Stage, time: float) -> void:
	while stage.time < time - 0.0001:
		stage.step(0.05, Vector2.ZERO)
		# 倒されないよう、湧いた敵はすぐ片付ける（湧く数だけを見る）
		stage.enemies.clear()


func test_時間ごとの湧いた数と画面上の敵の数を記録する():
	var stage := Stage.new([], 1)
	stage.spawning = false
	stage.duration = 1000.0
	stage.spawn_enemy(Vector2(100, 100))
	_run(stage, 1.0)
	stage.spawn_enemy(Vector2(100, 700))
	_run(stage, 1.0)

	var last: Dictionary = stage.history[-1]
	assert_almost_eq(last["time"], 2.0, Stage.HISTORY_INTERVAL)
	assert_eq(last["alive"], 2)
	assert_gt(stage.history.size(), 3)
	assert_eq(stage.history[0]["alive"], 1)
