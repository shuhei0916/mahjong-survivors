extends GutTest

# クリティカルが出ないようにして、ダメージを決定的にする
const NO_CRIT := {"type": "more", "stat": "crit_chance", "value": -100}


# 敵が自動では湧かないラン。テストで置いた敵だけを相手にする
func _stage(effects := []) -> Stage:
	var stage := Stage.new(effects, 1)
	stage.spawning = false
	return stage


func test_プレイヤーはアリーナの中央から始まり移動方向に移動する():
	var stage := _stage()
	var start := stage.player_position

	stage.step(1.0, Vector2.RIGHT)

	assert_eq(start, Stage.ARENA_SIZE / 2.0)
	assert_almost_eq(stage.player_position.x, start.x + Stats.BASE["move_speed"], 0.001)
	assert_almost_eq(stage.player_position.y, start.y, 0.001)


func test_斜め移動でも速さは変わらない():
	var stage := _stage()
	var start := stage.player_position

	stage.step(1.0, Vector2(1, 1))

	assert_almost_eq(stage.player_position.distance_to(start), Stats.BASE["move_speed"], 0.001)


func test_プレイヤーは移動速度のステータスに応じた速さで動く():
	var stage := _stage([{"type": "increased", "stat": "move_speed", "value": 50}])
	var start := stage.player_position

	stage.step(1.0, Vector2.RIGHT)

	assert_almost_eq(stage.player_position.x, start.x + 300.0, 0.001)


func test_プレイヤーはアリーナの外に出られない():
	var stage := _stage()

	for i in 100:
		stage.step(0.1, Vector2(-1, -1))

	assert_eq(stage.player_position, Vector2(Stage.PLAYER_RADIUS, Stage.PLAYER_RADIUS))


func test_敵はプレイヤーに向かって移動する():
	var stage := _stage()
	var enemy := stage.spawn_enemy(Vector2(100, stage.player_position.y))

	stage.step(1.0, Vector2.ZERO)

	assert_almost_eq(enemy.position.x, 100.0 + enemy.move_speed, 0.001)
	assert_almost_eq(enemy.position.y, stage.player_position.y, 0.001)


func test_敵がプレイヤーに触れるとダメージを与えしばらくは再びダメージを与えない():
	var stage := _stage()
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(20, 0))
	enemy.hp = 100000.0
	# 攻撃力8 × 100 / (100 + 防御10)
	var damage := 8.0 * 100.0 / 110.0

	stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage, 0.001)

	stage.step(0.5, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage, 0.001)

	stage.step(0.5, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage * 2, 0.001)


# 倒れない的。防御力0なのでダメージは攻撃力そのまま
func _target(stage: Stage, offset: Vector2) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset)
	enemy.hp = 100000.0
	enemy.max_hp = enemy.hp
	enemy.move_speed = 0.0
	enemy.attack = 0.0
	return enemy


func test_プレイヤーは射程内でいちばん近い敵を素早さに応じた間隔で攻撃する():
	var stage := _stage([NO_CRIT])
	var near := _target(stage, Vector2(100, 0))
	var far := _target(stage, Vector2(-200, 0))

	# 素早さ10なら1秒に1回。1.5秒なら1回だけ攻撃する
	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_almost_eq(near.max_hp - near.hp, 10.0, 0.001)
	assert_eq(far.hp, far.max_hp)


func test_射程内に敵がいなければ攻撃せず準備を溜めたまま待つ():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(Stats.BASE["range"] + 50, 0))

	for i in 30:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(enemy.hp, enemy.max_hp)

	# 射程に入ったらすぐに1発だけ撃ち、それが届く
	enemy.position = stage.player_position + Vector2(100, 0)
	stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	stage.step(0.2, Vector2.ZERO)
	assert_almost_eq(enemy.max_hp - enemy.hp, 10.0, 0.001)


func test_射程のステータスが伸びれば遠くの敵も狙う():
	# 射程 300 + 100 = 400。基礎の射程の外にいる敵が射程に入る
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "range", "value": 100}])
	_target(stage, Vector2(350, 0))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 1)


func test_HPが0になった敵は消えEXPが入る():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(100, 0))
	enemy.hp = 10.0
	enemy.exp = 3

	stage.step(1.0, Vector2.ZERO)

	assert_false(stage.enemies.has(enemy))
	assert_eq(stage.exp, 3)
	assert_eq(stage.kills, 1)


func test_倒した敵のEXPにEXP獲得量の倍率が掛かり端数は持ち越す():
	var stage := _stage([NO_CRIT, {"type": "increased", "stat": "exp_gain", "value": 50}])
	var first := _target(stage, Vector2(100, 0))
	first.hp = 10.0
	first.exp = 1

	stage.step(1.0, Vector2.ZERO)
	# 1 × 150% = 1.5。端数の 0.5 は持ち越す
	assert_eq(stage.exp, 1)

	var second := _target(stage, Vector2(100, 0))
	second.hp = 10.0
	second.exp = 1
	stage.step(1.0, Vector2.ZERO)
	assert_eq(stage.exp, 3)


func test_on_hitの状態異常は攻撃した敵に付き条件付き効果はその敵の状態で判定する():
	var effects := [
		NO_CRIT,
		{"type": "on_hit", "chance": 100, "apply": "blind"},
		{"type": "increased", "stat": "attack", "value": 100, "condition": "enemy_blinded"},
	]
	var stage := _stage(effects)
	var enemy := _target(stage, Vector2(100, 0))

	for i in 25:
		stage.step(0.1, Vector2.ZERO)

	# 1回目は盲目を付与する前なので10、2回目は20
	assert_true(enemy.statuses.has("blind"))
	assert_almost_eq(enemy.max_hp - enemy.hp, 30.0, 0.001)


func test_毒は時間経過で敵にダメージを与える():
	var stage := _stage([NO_CRIT, {"type": "on_hit", "chance": 100, "apply": "poison"}])
	var enemy := _target(stage, Vector2(100, 0))

	for i in 25:
		stage.step(0.1, Vector2.ZERO)

	# 攻撃2回で20。それに毒のダメージが加わる
	assert_gt(enemy.max_hp - enemy.hp, 20.0)


func test_盲目の敵は接触ダメージを外すことがある():
	var normal := _stage([NO_CRIT])
	var blinded := _stage([NO_CRIT, {"type": "on_hit", "chance": 100, "apply": "blind"}])
	for stage in [normal, blinded]:
		_target(stage, Vector2(20, 0)).attack = 1.0
		for i in 300:
			stage.step(0.1, Vector2.ZERO)

	assert_gt(blinded.player_hp, normal.player_hp)


# 接触ダメージ1の敵に30秒触れられ続けたあとの、プレイヤーが受けたダメージ（1秒に1回まで）
func _contact_damage_taken(effects: Array) -> float:
	var stage := _stage(effects)
	_target(stage, Vector2(20, 0)).attack = 1.0
	for i in 300:
		stage.step(0.1, Vector2.ZERO)
	return stage.player_max_hp - stage.player_hp


func test_回避率の確率で接触ダメージを避ける():
	var normal := _contact_damage_taken([NO_CRIT])
	var dodging := _contact_damage_taken([NO_CRIT, {"type": "flat", "stat": "dodge", "value": 50}])

	assert_gt(dodging, 0.0, "すべては避けない")
	assert_lt(dodging, normal * 0.8, "半分ほどは避ける")


func test_回避率は60パーセントを超えない():
	var normal := _contact_damage_taken([NO_CRIT])
	var capped := _contact_damage_taken([NO_CRIT, {"type": "flat", "stat": "dodge", "value": 100}])

	# 30回のうち4割ほどは当たる
	assert_gt(capped, normal * 0.2)


func test_HPは毎分のHP回復の分だけ回復し最大HPを超えない():
	var stage := _stage([{"type": "flat", "stat": "hp_regen", "value": 60}])
	# 最大HPまで回復しきるまで、ランが終わらないようにする
	stage.duration = 1000.0
	stage.player_hp = 50.0

	# 毎分60なので、毎秒1回復する
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 51.0, 0.001)

	for i in 600:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.player_hp, stage.player_max_hp)


func _on_edge(position: Vector2) -> bool:
	return is_zero_approx(position.x) or is_zero_approx(position.y) \
		or is_equal_approx(position.x, Stage.ARENA_SIZE.x) or is_equal_approx(position.y, Stage.ARENA_SIZE.y)


func test_時間とともに敵がアリーナの端に湧く():
	var stage := Stage.new([], 1)

	for i in 50:
		stage.step(0.1, Vector2.ZERO)
		if not stage.enemies.is_empty():
			break

	assert_eq(stage.enemies.size(), 1)
	assert_true(_on_edge(stage.enemies[0].position), "湧いた位置: %s" % stage.enemies[0].position)


func test_制限時間まで生き延びるとクリアし時間が止まる():
	var stage := _stage()
	stage.duration = 5.0
	assert_eq(stage.state, Stage.State.PLAYING)

	for i in 80:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_almost_eq(stage.time, 5.0, 0.001)


func test_HPが0になると失敗し時間が止まる():
	var stage := _stage()
	_target(stage, Vector2(20, 0)).attack = 1000.0

	stage.step(0.1, Vector2.ZERO)
	stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.FAILED)
	assert_eq(stage.player_hp, 0.0)
	assert_almost_eq(stage.time, 0.1, 0.001)


func _play(seed: int, seconds: float) -> Stage:
	var stage := Stage.new([], seed)
	for i in roundi(seconds / 0.1):
		# 円を描くように逃げ回る
		stage.step(0.1, Vector2.RIGHT.rotated(i * 0.1))
	return stage


func test_同じシード同じ操作なら同じ結果になる():
	var a := _play(7, 20.0)
	var b := _play(7, 20.0)

	assert_gt(a.kills, 0)
	assert_eq([a.player_hp, a.exp, a.kills, a.enemies.size()], [b.player_hp, b.exp, b.kills, b.enemies.size()])


func test_攻撃するといちばん近い敵に向かって弾を撃ち撃った時点ではダメージが入らない():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(0, -250))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 1)
	assert_almost_eq(stage.projectiles[0].velocity.normalized().y, -1.0, 0.001)
	assert_eq(enemy.hp, enemy.max_hp)


func test_弾は最初に触れた敵に当たって消える():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	# 撃った後に、弾の通り道へ別の敵が割り込む
	var blocker := _target(stage, Vector2(100, 0))

	stage.step(0.3, Vector2.ZERO)

	assert_almost_eq(blocker.max_hp - blocker.hp, 10.0, 0.001)
	assert_eq(target.hp, target.max_hp)
	assert_true(stage.projectiles.is_empty())


func test_弾は射程の一定倍率まで飛ぶと消える():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	# 撃った後に的が射程の外へ逃げる
	enemy.position = stage.player_position + Vector2(0, 2000)

	stage.step(Stats.BASE["range"] * Stage.PROJECTILE_RANGE_RATIO / Stage.PROJECTILE_SPEED + 0.01, Vector2.ZERO)

	assert_true(stage.projectiles.is_empty())


func test_射程が伸びれば弾の飛距離も伸びる():
	# 射程 300 + 100 = 400 なので、弾は 600 まで飛ぶ
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "range", "value": 100}])
	var enemy := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	enemy.position = stage.player_position + Vector2(0, 2000)

	# 基礎の射程なら消えている距離（450）を越えても、まだ飛んでいる
	stage.step(500.0 / Stage.PROJECTILE_SPEED, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)

	stage.step(110.0 / Stage.PROJECTILE_SPEED, Vector2.ZERO)
	assert_true(stage.projectiles.is_empty())


func test_投射物の数だけ狙った敵を中心に扇状に弾を撃つ():
	# 投射物の数 1 × 3 = 3
	var stage := _stage([NO_CRIT, {"type": "more", "stat": "projectile_count", "value": 200}])
	_target(stage, Vector2(250, 0))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 3)
	var angles: Array = stage.projectiles.map(func(p: StageProjectile): return p.velocity.angle())
	angles.sort()
	# 真ん中の弾は的（右）へ向かい、両側の弾は同じ角度だけ開く
	assert_almost_eq(angles[1], 0.0, 0.001)
	assert_gt(angles[2], 0.0)
	assert_almost_eq(angles[0], -angles[2], 0.001)


func test_弾は貫通の数だけ敵を貫く():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "pierce", "value": 1}])
	var enemies := [Vector2(100, 0), Vector2(160, 0), Vector2(220, 0)].map(
		func(offset: Vector2): return _target(stage, offset))

	# 1秒で1発撃ち、さらに0.5秒で 300 進む
	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	var damages: Array = enemies.map(func(e: StageEnemy): return e.max_hp - e.hp)
	assert_eq(damages, [10.0, 10.0, 0.0], "1体目を貫き、2体目で止まる")
	assert_true(stage.projectiles.is_empty())


func test_貫通した弾は同じ敵に二度当たらない():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "pierce", "value": 3}])
	var enemy := _target(stage, Vector2(100, 0))
	enemy.radius = 40.0

	# 1秒で1発撃つ。弾は 0.05 秒ごとに 30 ずつ進み、的の中を何度も通る
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	for i in 10:
		stage.step(0.05, Vector2.ZERO)

	assert_eq(enemy.max_hp - enemy.hp, 10.0)


func test_クリティカル率をoverrideで0にするとクリティカル率をいくら上げてもクリティカルが出ない():
	var stage := _stage([
		{"type": "flat", "stat": "crit_chance", "value": 200},
		{"type": "override", "stat": "crit_chance", "value": 0},
	])
	var target := _target(stage, Vector2(100, 0))

	# 10回攻撃する。クリティカルが1回でも出れば 10 を超えるダメージが入る
	for i in 105:
		stage.step(0.1, Vector2.ZERO)

	assert_almost_eq(target.max_hp - target.hp, 100.0, 0.001)


func test_弾が当たると当たった位置とダメージとクリティカルかどうかを記録し取り出すと空になる():
	var stage := _stage([{"type": "flat", "stat": "crit_chance", "value": 200}])
	var target := _target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	var hits: Array = stage.take_hits()
	assert_eq(hits.size(), 1)
	if hits.is_empty():
		return
	assert_eq(hits[0]["position"], target.position)
	assert_almost_eq(hits[0]["damage"], 15.0, 0.001)
	assert_true(hits[0]["crit"])
	assert_true(stage.take_hits().is_empty())


func test_毒のダメージは当たりとして記録しない():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(1000, 0))
	target.statuses["poison"] = 10.0
	target.poison_dps = 5.0

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_lt(target.hp, target.max_hp)
	assert_true(stage.take_hits().is_empty())


func test_クリアすると画面上の敵と弾を消し撃破数とEXPには入れない():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(250, 0))
	stage.step(stage.duration - 0.2, Vector2.ZERO)
	# 飛んでいる途中の弾
	stage.projectiles.append(StageProjectile.new(stage.player_position, Vector2.LEFT * Stage.PROJECTILE_SPEED))
	stage.projectiles[-1].max_distance = 10000.0
	var kills := stage.kills
	var exp := stage.exp

	stage.step(0.3, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_eq(stage.enemies.size(), 0)
	assert_eq(stage.projectiles.size(), 0)
	# 消えた敵は演出用に残す
	assert_eq(stage.despawned, [enemy])
	assert_eq(stage.kills, kills)
	assert_eq(stage.exp, exp)


func test_撃つと当たると倒すと出来事を記録し取り出すと空になる():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(100, 0))
	target.hp = 1.0

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["shoot", "hit", "kill"])
	assert_eq(stage.take_events(), [])


func test_クリティカルで当たると会心の出来事を記録する():
	var stage := _stage([{"type": "flat", "stat": "crit_chance", "value": 200}])
	_target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["shoot", "crit"])


func test_投射物が複数でも1回の攻撃で撃つ出来事は1つ():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 2}])
	_target(stage, Vector2(200, 0))

	for i in 11:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 1)


func test_接触ダメージを受けると被弾の出来事を記録する():
	var stage := _stage()
	_target(stage, Vector2(20, 0)).attack = 8.0

	stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["hurt"])


func test_クリアと失敗の出来事を記録する():
	var cleared := _stage()
	cleared.step(cleared.duration, Vector2.ZERO)
	var failed := _stage()
	_target(failed, Vector2(20, 0)).attack = 1000.0
	failed.step(0.1, Vector2.ZERO)

	assert_eq(cleared.take_events(), ["clear"])
	assert_eq(failed.take_events(), ["hurt", "fail"])


func test_敵を倒すとその場所に山から引いた牌が落ちる():
	var wall := TileWall.new(1)
	var expected := TileWall.new(1).draw()
	var stage := Stage.new([NO_CRIT], 1, wall)
	stage.tiles_per_second = INF
	var enemy := stage.spawn_enemy(Vector2(100, 100))

	stage._defeat(enemy)

	assert_eq(stage.drops.size(), 1)
	assert_eq(stage.drops[0].position, enemy.position)
	assert_eq(stage.drops[0].tile, expected)
	assert_eq(wall.remaining(), 135)


func test_ドロップ率が0なら牌は落ちない():
	var stage := _stage()
	stage.tiles_per_second = 0.0

	stage._defeat(stage.spawn_enemy(Vector2.ZERO))

	assert_eq(stage.drops.size(), 0)


func test_山がなくなったら牌は落ちない():
	var wall := TileWall.new(1)
	while wall.remaining() > 0:
		wall.draw()
	var stage := Stage.new([], 1, wall)
	stage.tiles_per_second = INF

	stage._defeat(stage.spawn_enemy(Vector2.ZERO))

	assert_eq(stage.drops.size(), 0)


func test_ランは10分():
	assert_eq(Stage.new([], 1).duration, 600.0)


func test_湧く敵をすべて倒せばいつでも同じ間隔で牌が落ちる():
	var stage := _stage()
	for t in [0.0, 300.0, 600.0]:
		assert_almost_eq(stage.drop_chance(t) * stage.spawn_rate(t), Stage.TILES_PER_SECOND, 0.001)


## 手牌を持ったラン
func _holding(tiles: String) -> Stage:
	var stage := _stage()
	var hand := TileHand.new()
	hand.deal(Tile.parse(tiles))
	stage.hold(hand)
	return stage


func _drop(stage: Stage, offset: Vector2, tile: String) -> void:
	stage.drops.append(StageDrop.new(stage.player_position + offset, Tile.parse(tile)[0]))


func test_落ちた牌に近づくとツモり出来事を記録する():
	var stage := _holding("123m456p789s1234z")
	_drop(stage, Vector2(200, 0), "5z")

	stage.step(0.1, Vector2.ZERO)
	assert_true(stage.hand.can_draw())

	# 移動速度200なので、1秒で拾える距離まで近づく
	stage.step(1.0, Vector2.RIGHT)
	assert_eq(stage.hand.tiles[-1], Tile.parse("5z")[0])
	assert_eq(stage.drops.size(), 0)
	assert_eq(stage.take_events(), ["pickup"])


func test_捨てるまで次の牌は拾えず地面に残り捨てると拾える():
	var stage := _holding("123m456p789s1234z")
	_drop(stage, Vector2.ZERO, "5z")
	_drop(stage, Vector2.ZERO, "6z")

	stage.step(0.1, Vector2.ZERO)
	stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.hand.count(), 14)
	assert_eq(stage.drops.size(), 1)

	assert_true(stage.discard(13))
	stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.hand.tiles[-1], Tile.parse("6z")[0])
	assert_eq(stage.drops.size(), 0)
	assert_eq(stage.take_events(), ["pickup", "equip", "pickup"])


func test_重なって落ちている牌はいちばん近いものから拾う():
	var stage := _holding("123m456p789s1234z")
	_drop(stage, Vector2(30, 0), "5z")
	_drop(stage, Vector2(5, 0), "6z")

	stage.step(0.01, Vector2.ZERO)

	assert_eq(stage.hand.tiles[-1], Tile.parse("6z")[0])


func test_捨てて組ができるとその場でバフが変わる():
	# 13萬に2萬が入って順子になり、最大HPが増える
	var stage := _holding("13m456p789s1234z9p")
	var before := stage.player_max_hp
	_drop(stage, Vector2.ZERO, "2m")
	stage.step(0.01, Vector2.ZERO)
	assert_eq(stage.player_max_hp, before, "捨てる牌を決めるまでは効かない")

	stage.discard(11)

	# 2萬の1枚分 +3 と、順子のセットボーナス +18
	assert_almost_eq(stage.player_max_hp, before + 21.0, 0.001)


func test_最大HPが変わっても残りHPの割合は変わらない():
	var stage := _holding("13m456p789s1234z9p")
	stage.player_hp = stage.player_max_hp * 0.5
	_drop(stage, Vector2.ZERO, "2m")
	stage.step(0.01, Vector2.ZERO)

	stage.discard(11)

	assert_almost_eq(stage.player_hp, stage.player_max_hp * 0.5, 0.001)


func test_捨てても撃つ準備は溜まったまま():
	var stage := _holding("123m456p789s1234z")
	_drop(stage, Vector2.ZERO, "5z")
	stage.step(0.5, Vector2.ZERO)
	var charge := stage.weapon_charge(0)
	assert_gt(charge, 0.0)

	stage.discard(13)

	assert_eq(stage.weapon_charge(0), charge)


func test_決着したあとは捨てられない():
	var stage := _holding("123m456p789s1234z")
	stage.hand.draw(0)
	stage.state = Stage.State.FAILED

	assert_false(stage.discard(0))


func _weapon(changes := {}) -> Dictionary:
	var weapon := Stage.BASE_WEAPON.duplicate()
	weapon.merge(changes, true)
	return weapon


func _armed_stage(weapons: Array[Dictionary]) -> Stage:
	var stage := Stage.new([NO_CRIT], 1, null, weapons)
	stage.spawning = false
	return stage


func test_武器がなくても基本の攻撃はする():
	assert_eq(_armed_stage([]).weapons, [Stage.BASE_WEAPON])


func test_武器を持つと基本の攻撃はなくなる():
	assert_eq(_armed_stage([_weapon({"slot": 1})]).weapons, [_weapon({"slot": 1})])


func test_武器はそれぞれ別に撃つ():
	var stage := _armed_stage([_weapon(), _weapon()])
	_target(stage, Vector2(250, 0))

	for i in 11:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 2)


func test_武器の威力は攻撃力に掛かる():
	var stage := _armed_stage([])
	stage.weapons = [_weapon({"power": 2.5})]
	_target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_almost_eq(stage.take_hits()[0]["damage"], 25.0, 0.001)


func test_武器の速さだけ多く撃つ():
	var stage := _armed_stage([])
	stage.weapons = [_weapon({"rate": 2.0})]
	_target(stage, Vector2(250, 0))

	for i in 21:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 4)


func test_武器ごとの弾の数と貫通はステータスの分に足される():
	var stage := Stage.new([NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 1},
		{"type": "flat", "stat": "pierce", "value": 1}], 1)
	stage.spawning = false
	stage.weapons = [_weapon({"count": 3, "pierce": 2})]
	_target(stage, Vector2(290, 0))

	while stage.projectiles.is_empty():
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 4)
	assert_eq(stage.projectiles[0].pierce_left, 3)


func test_弾の数と貫通の端数はその確率で1つ増える():
	var stage := Stage.new([NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 0.25},
		{"type": "flat", "stat": "pierce", "value": 1.5}], 1)
	stage.spawning = false
	for i in 400:
		stage._fire(Stage.BASE_WEAPON, Vector2.RIGHT)

	assert_between(stage.projectiles.size(), 460, 540)
	var pierces := stage.projectiles.map(func(p: StageProjectile): return p.pierce_left)
	assert_eq(pierces.count(1) + pierces.count(2), pierces.size())
	assert_between(pierces.count(2) / float(pierces.size()), 0.4, 0.6)


func test_射程の長い武器だけが遠くの敵を撃つ():
	var stage := _armed_stage([_weapon(), _weapon({"range": 1.5})])
	_target(stage, Vector2(400, 0))

	for i in 11:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 1)
	assert_eq(stage.longest_range(), 450.0)


func test_どの武器がどちらへ撃ったかを記録し取り出すと空になる():
	var stage := _armed_stage([_weapon({"slot": 0}), _weapon({"slot": 2})])
	_target(stage, Vector2(250, 0))

	for i in 11:
		stage.step(0.1, Vector2.ZERO)

	var shots := stage.take_shots()
	assert_eq(shots.map(func(s: Dictionary): return s["weapon"]["slot"]), [0, 2])
	assert_almost_eq(shots[0]["direction"], Vector2.RIGHT, Vector2.ONE * 0.001)
	assert_eq(stage.take_shots(), [])


func test_武器ごとに次に撃つまでの溜まり具合が分かる():
	var stage := _armed_stage([_weapon(), _weapon({"rate": 0.5})])
	assert_eq(stage.weapon_charge(1), 0.0)

	for i in 5:
		stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.weapon_charge(0), 0.5, 0.001)
	assert_almost_eq(stage.weapon_charge(1), 0.25, 0.001)

	# 敵がいなければ、溜まりきったまま待つ
	for i in 30:
		stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.weapon_charge(1), 1.0, 0.001)


func test_武器のバフはその武器の攻撃だけに効く():
	var buff := {"type": "increased", "stat": "attack", "value": 100}
	var stage := _armed_stage([_weapon({"effects": [buff]}), _weapon()])
	_target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	var damages := stage.take_hits().map(func(h: Dictionary): return roundi(h["damage"]))
	damages.sort()
	assert_eq(damages, [10, 20])


func test_武器のバフで速さと射程と弾の数と貫通が変わる():
	var stage := _armed_stage([_weapon({"effects": [
		{"type": "increased", "stat": "speed", "value": 100},
		{"type": "increased", "stat": "range", "value": 50},
		{"type": "flat", "stat": "projectile_count", "value": 1},
		{"type": "flat", "stat": "pierce", "value": 1},
	]})])
	assert_eq(stage.longest_range(), 450.0)
	_target(stage, Vector2(440, 0))

	for i in 6:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 1)
	assert_eq(stage.projectiles.size(), 2)
	assert_eq(stage.projectiles[0].pierce_left, 1)


func test_武器のバフの状態異常はその武器が当たったときに付く():
	var poison := {"type": "on_hit", "chance": 100, "apply": "poison"}
	for armed in [true, false]:
		var stage := _armed_stage([_weapon({"effects": [poison] if armed else []})])
		_target(stage, Vector2(100, 0))
		for i in 15:
			stage.step(0.1, Vector2.ZERO)
		assert_eq(stage.enemies[0].statuses.has("poison"), armed)
