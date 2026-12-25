class_name Stage
extends RefCounted
## 1回のランの戦闘のロジック。時間とともに敵が増え、制限時間まで生き延びればクリア。描画からは切り離し、step で時間を進める。
## ダメージ = 攻撃力 × (クリティカルならクリティカルダメージ%) × 100 / (100 + 相手の防御力)

enum State { PLAYING, CLEARED, FAILED }

const ARENA_SIZE := Vector2(1200, 800)
const PLAYER_RADIUS := 16.0
## 弾の速さ（ピクセル/秒）と当たり判定の半径。弾は射程のこの倍率まで飛ぶと消える
const PROJECTILE_SPEED := 600.0
const PROJECTILE_RADIUS := 4.0
const PROJECTILE_RANGE_RATIO := 1.5
## 投射物が複数あるとき、隣り合う弾の間の角度（ラジアン）
const PROJECTILE_SPREAD := deg_to_rad(12.0)
## 攻撃ゲージがこの値まで溜まると1回攻撃する。素早さ10なら1秒に1回
const ACTION_GAUGE := 100.0
## 武器を1つも持っていないときの、基本の攻撃。武器も同じ形で表す。
## slot は武器の枠の番号（基本の攻撃は -1）。
## power は攻撃力、rate は撃つ速さ、range は射程に掛ける倍率。count は弾の数、pierce は貫通する数。suit は弾の色分けに使う牌の種類。
## effects はこの武器の攻撃だけに効くバフ（Stats の効果）
const BASE_WEAPON := {"slot": -1, "suit": "", "power": 1.0, "rate": 1.0, "range": 1.0, "count": 1, "pierce": 0, "effects": []}
## HPがこの割合以下なら low_hp の条件が成立する
const LOW_HP_RATIO := 0.5
## 盲目: 敵はプレイヤーを見失ってうろつき、接触ダメージも一定確率で外れる。突進や射撃もしない
const BLIND_MISS_CHANCE := 0.5
## 盲目の敵がうろつく速さ（移動速度に対する割合）と、向きを変えるまでの秒数の範囲
const BLIND_WANDER_SPEED := 0.6
const BLIND_WANDER_TIME := Vector2(0.4, 1.0)
## 毒: 毒の敵は弱って動きが鈍る（移動速度に対する割合）
const POISON_SLOW := 0.6
## 毒: 付与時の攻撃力に対するこの割合のダメージを毎秒与える
const POISON_DAMAGE_RATIO := 0.3
## 状態異常の持続時間（秒）。重ねがけすると持続時間が戻る。
const STATUS_DURATION := {"blind": 3.0, "poison": 4.0}
## 敵が一度接触ダメージを与えてから、次に与えられるようになるまでの秒数
const CONTACT_COOLDOWN := 1.0
## 1回のランの長さ（秒）
const RUN_DURATION := 600.0
## 毎秒湧く敵の数。ランの始めから終わりにかけて指数関数的に増える（同じ時間ごとに同じ倍率）。
## 敵の強さは変えない。敵が強くなると、こちらが強くなっても火力が伸びた実感がないため、難しさは数で上げる
const SPAWN_RATE_START := 0.5
const SPAWN_RATE_END := 4.0
## 画面上の敵の上限。これより増える分は湧かない（あとからまとめて湧くこともない）
const MAX_ENEMIES := 100
## 敵どうしが重なったとき、重なりのうち1秒あたりに押し戻す割合（多少の重なりは残る）
const SEPARATION_RATE := 10.0
## 突進する敵: この距離まで近づくと溜め、溜めたあと一直線に突進し、しばらく突進しない
const CHARGE_RANGE := 260.0
const CHARGE_WINDUP := 0.6
const CHARGE_SPEED := 480.0
const CHARGE_DURATION := 0.45
const CHARGE_COOLDOWN := 2.5
## 弾を撃つ敵: プレイヤーとこの距離を保とうとし（前後 SHOOTER_BAND までは動かない）、一定間隔で撃つ
const SHOOTER_DISTANCE := 280.0
const SHOOTER_BAND := 40.0
const SHOOT_INTERVAL := 2.2
const ENEMY_PROJECTILE_SPEED := 260.0
const ENEMY_PROJECTILE_RADIUS := 6.0
const ENEMY_PROJECTILE_RANGE := 700.0
## 突進する敵と弾を撃つ敵が出はじめる時刻（秒）と、それぞれの出はじめの重み、1分ごとに増える重み
const CHARGER_FROM := 120.0
const SHOOTER_FROM := 240.0
const SPECIAL_WEIGHT := 0.2
const SPECIAL_WEIGHT_PER_MINUTE := 0.06
## 湧いた数と画面上の敵の数を記録する間隔（秒）。デバッグ表示のグラフに使う
const HISTORY_INTERVAL := 1.0
## 湧く敵をすべて倒したときに、1秒あたりに落ちる牌の数。落ちる確率は、敵の増え方に合わせてここから決める
const TILES_PER_SECOND := 0.2
## 落ちた牌を拾える、プレイヤーの縁からの距離
const PICKUP_RADIUS := 24.0

var state := State.PLAYING
var duration := RUN_DURATION
var time := 0.0
## false にすると敵が自動では湧かない（テスト用）
var spawning := true
var player_position := ARENA_SIZE / 2.0
var player_hp: float
var player_max_hp: float
var enemies: Array[StageEnemy] = []
var projectiles: Array[StageProjectile] = []
## 敵が撃った弾
var enemy_projectiles: Array[StageProjectile] = []
## 湧いた敵の数
var spawned := 0
## 一定間隔で記録した {time, alive（画面上の敵の数）, spawned（それまでに湧いた数）}
var history: Array[Dictionary] = []
## ランで得たEXPと倒した敵の数
var exp := 0
var kills := 0
## 持っている武器（なければ基本の攻撃）。それぞれが別々に敵を狙って撃つ
var weapons: Array[Dictionary] = []
## 1秒あたりに落ちる牌の数（テストで変えられる）
var tiles_per_second := TILES_PER_SECOND
## 地面に落ちている牌
var drops: Array[StageDrop] = []
## プレイヤーの手牌。null なら牌を拾わない。hold で持たせる
var hand: TileHand
## クリアしたときに画面から消した敵（消える演出用）。倒したことにはしない
var despawned: Array[StageEnemy] = []

var _effects: Array
var _rng := RandomNumberGenerator.new()
## 落ちる牌を引く山
var _wall: TileWall
## ドロップ用の乱数。戦闘の乱数とは分け、ドロップの有無で戦闘の結果が変わらないようにする
var _loot_rng := RandomNumberGenerator.new()
## 武器ごとの攻撃ゲージ（weapons と同じ並び）
var _gauges: Array[float] = []
## 自動で湧かせた敵の数
var _auto_spawned := 0
var _next_history_time := HISTORY_INTERVAL
## EXP獲得量の倍率を掛けたときの、まだ exp に足していない端数
var _exp_fraction := 0.0
## 表示用に記録した、弾が当たったときの位置・ダメージ・クリティカルかどうか。take_hits で取り出す
var _hits: Array[Dictionary] = []
## 表示用に記録した、撃った武器と向き {"weapon", "direction"}。take_shots で取り出す
var _shots: Array[Dictionary] = []
## 効果音用に記録した出来事（shoot / hit / crit / kill / hurt / charge / enemy_shoot / pickup / clear / fail）。take_events で取り出す
var _events: Array[String] = []


func _init(player_effects: Array, seed: int, wall: TileWall = null, p_weapons: Array[Dictionary] = []) -> void:
	weapons = p_weapons.duplicate()
	if weapons.is_empty():
		weapons.append(BASE_WEAPON.duplicate())
	_effects = player_effects
	_rng.seed = seed
	_loot_rng.seed = seed + 1
	_wall = wall if wall != null else TileWall.new(seed)
	player_max_hp = Stats.calculate(_effects)["hp"]
	player_hp = player_max_hp


## 手牌を持たせる。以後、拾った牌はこの手牌に入り、手牌のバフが効く。
func hold(p_hand: TileHand) -> void:
	hand = p_hand
	_apply_hand()


## 山に残っている牌の数。
func tiles_left() -> int:
	return _wall.remaining()


## 手牌の index 番目の牌を捨てる。ツモっていないときと、決着したあとは捨てられない。
func discard(index: int) -> bool:
	if state != State.PLAYING or hand == null or not hand.discard(index):
		return false
	_events.append("equip")
	_apply_hand()
	return true


## いまの手牌のバフと弾の色を反映する。最大HPが変わっても、残りHPの割合は変えない（入れ替えで回復したり力尽きたりしないように）。
func _apply_hand() -> void:
	var active := hand.active()
	_effects = HandBuffs.effects(active)
	var suit := HandBuffs.main_suit(active.tiles)
	for weapon in weapons:
		weapon["suit"] = suit
	var ratio := player_hp / player_max_hp
	player_max_hp = Stats.calculate(_effects)["hp"]
	player_hp = player_max_hp * ratio


func spawn_enemy(position: Vector2, kind := "chaser") -> StageEnemy:
	var enemy := StageEnemy.new(position, kind)
	if kind == "shooter":
		enemy.cooldown = SHOOT_INTERVAL
	enemies.append(enemy)
	spawned += 1
	return enemy


## 時刻 t の、湧く敵の種類の重み。始めは追いかけてくる敵だけで、あとから突進と射撃の敵が加わり、だんだん増える
static func kind_weights(t: float) -> Dictionary:
	var weights := {"chaser": 1.0}
	if t >= CHARGER_FROM:
		weights["charger"] = SPECIAL_WEIGHT + SPECIAL_WEIGHT_PER_MINUTE * (t - CHARGER_FROM) / 60.0
	if t >= SHOOTER_FROM:
		weights["shooter"] = SPECIAL_WEIGHT + SPECIAL_WEIGHT_PER_MINUTE * (t - SHOOTER_FROM) / 60.0
	return weights


## 時刻 t の、毎秒湧く敵の数。
func spawn_rate(t: float) -> float:
	return SPAWN_RATE_START * pow(SPAWN_RATE_END / SPAWN_RATE_START, t / duration)


## 時刻 t に、敵を倒したときに牌が落ちる確率。
func drop_chance(t: float) -> float:
	return minf(tiles_per_second / spawn_rate(t), 1.0)


## 時刻 t までに湧く予定の敵の数（spawn_rate を0から t まで積分したもの）。
func expected_spawns(t: float) -> float:
	var growth := log(SPAWN_RATE_END / SPAWN_RATE_START)
	return SPAWN_RATE_START * duration / growth * (pow(SPAWN_RATE_END / SPAWN_RATE_START, t / duration) - 1.0)


## delta 秒だけ時間を進める。move はプレイヤーの移動方向。
func step(delta: float, move: Vector2) -> void:
	if state != State.PLAYING:
		return
	time += delta
	player_position += move.limit_length(1.0) * Stats.calculate(_effects)["move_speed"] * delta
	player_position = player_position.clamp(Vector2.ONE * PLAYER_RADIUS, ARENA_SIZE - Vector2.ONE * PLAYER_RADIUS)
	_pick_up()
	_regenerate(delta)
	_player_attack(delta)
	_move_projectiles(delta)
	_enemies_act(delta)
	if state == State.FAILED:
		return
	_move_enemy_projectiles(delta)
	if state == State.FAILED:
		return
	_record_history()
	# 0.1 を足し続けたときの誤差で1回分ずれないよう、わずかな差は到達とみなす
	if time >= duration - 0.0001:
		time = duration
		state = State.CLEARED
		_events.append("clear")
		_clear_field()
		return
	if spawning:
		_spawn(delta)


func _regenerate(delta: float) -> void:
	var per_minute: float = Stats.calculate(_effects)["hp_regen"]
	player_hp = minf(player_hp + per_minute / 60.0 * delta, player_max_hp)


## 予定の累計（四捨五入）に追いつくまで湧かせる。
func _spawn(_delta: float) -> void:
	while _auto_spawned < roundi(expected_spawns(time)):
		_auto_spawned += 1
		if enemies.size() < MAX_ENEMIES:
			spawn_enemy(_random_edge_position(), _random_kind())


func _random_kind() -> String:
	var weights := kind_weights(time)
	var total := 0.0
	for w in weights.values():
		total += w
	var roll := _rng.randf() * total
	for kind in weights:
		roll -= weights[kind]
		if roll < 0.0:
			return kind
	return "chaser"


func _record_history() -> void:
	while time >= _next_history_time - 0.0001:
		history.append({"time": _next_history_time, "alive": enemies.size(), "spawned": spawned})
		_next_history_time += HISTORY_INTERVAL


## アリーナの外周上のランダムな点。
func _random_edge_position() -> Vector2:
	var w := ARENA_SIZE.x
	var h := ARENA_SIZE.y
	var d := _rng.randf() * (w + h) * 2.0
	if d < w:
		return Vector2(d, 0)
	d -= w
	if d < h:
		return Vector2(w, d)
	d -= h
	if d < w:
		return Vector2(w - d, h)
	return Vector2(0, h - (d - w))


func _player_attack(delta: float) -> void:
	_gauges.resize(weapons.size())
	for i in weapons.size():
		var weapon := weapons[i]
		_gauges[i] += Stats.calculate(_effects + weapon["effects"])["speed"] * 10.0 * weapon["rate"] * delta
		while _gauges[i] >= ACTION_GAUGE:
			var target := _nearest_enemy_within(attack_range(weapon))
			if target == null:
				# 敵が来るまで次の1回分の準備を持ち越す
				_gauges[i] = ACTION_GAUGE
				break
			_gauges[i] -= ACTION_GAUGE
			_fire(weapon, player_position.direction_to(target.position))


## 狙った方向を中心に、弾の数だけ扇状に撃つ。弾の数と貫通は、武器の分とステータスで増えた分を足す。
func _fire(weapon: Dictionary, direction: Vector2) -> void:
	_events.append("shoot")
	_shots.append({"weapon": weapon, "direction": direction})
	var stats := Stats.calculate(_effects + weapon["effects"])
	var count: int = weapon["count"] + _roll_count(stats["projectile_count"]) - 1
	for i in count:
		var angle := (i - (count - 1) / 2.0) * PROJECTILE_SPREAD
		var projectile := StageProjectile.new(player_position, direction.rotated(angle) * PROJECTILE_SPEED)
		projectile.max_distance = attack_range(weapon) * PROJECTILE_RANGE_RATIO
		projectile.pierce_left = weapon["pierce"] + _roll_count(stats["pierce"])
		projectile.power = weapon["power"]
		projectile.suit = weapon["suit"]
		projectile.effects = weapon["effects"]
		projectiles.append(projectile)


## 小数の分は、その確率で1つ増やして整数にする（1.25 なら4回に1回だけ 2）。
func _roll_count(amount: float) -> int:
	# 計算の誤差で 1.0 が 0.9999… になっても減らないよう、わずかに足す
	var whole := floori(amount + 0.0001)
	var fraction := amount - whole
	return whole + (1 if fraction > 0.0001 and _rng.randf() < fraction else 0)


func _move_projectiles(delta: float) -> void:
	for projectile in projectiles.duplicate():
		var from: Vector2 = projectile.position
		projectile.position += projectile.velocity * delta
		projectile.traveled += projectile.velocity.length() * delta
		if _hit_enemies_on_path(projectile, from):
			projectiles.erase(projectile)
		elif projectile.traveled >= projectile.max_distance:
			projectiles.erase(projectile)


## 弾が from から今の位置まで動く間に触れた敵に、近い順に当てる。弾が止まったら true を返す。
func _hit_enemies_on_path(projectile: StageProjectile, from: Vector2) -> bool:
	while true:
		var hit := _first_enemy_on_segment(from, projectile.position, projectile.hit_enemies)
		if hit == null:
			return false
		projectile.hit_enemies.append(hit)
		_hit(hit, projectile.power, projectile.effects)
		if projectile.pierce_left <= 0:
			return true
		projectile.pierce_left -= 1
	return false


## from から to へ動いた弾が触れる敵のうち、from にいちばん近いもの。exclude の敵は除く。
func _first_enemy_on_segment(from: Vector2, to: Vector2, exclude: Array[StageEnemy] = []) -> StageEnemy:
	var first: StageEnemy = null
	var first_distance := INF
	for enemy in enemies:
		if exclude.has(enemy):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(enemy.position, from, to)
		if closest.distance_to(enemy.position) > enemy.radius + PROJECTILE_RADIUS:
			continue
		var distance := from.distance_to(closest)
		if distance < first_distance:
			first = enemy
			first_distance = distance
	return first


## 弾が当たった敵にダメージと on_hit を与える。weapon_effects は撃った武器のバフ。条件付き効果はその敵の状態で判定する。
func _hit(enemy: StageEnemy, power: float, weapon_effects: Array) -> void:
	var effects := _effects + weapon_effects
	var stats := Stats.calculate(effects, _context(enemy))
	var damage: float = stats["attack"] * power
	var crit: bool = _rng.randf() * 100.0 < stats["crit_chance"]
	if crit:
		damage *= stats["crit_damage"] / 100.0
	var dealt := _damage(damage, enemy.defense)
	enemy.hp -= dealt
	_hits.append({"position": enemy.position, "damage": dealt, "crit": crit})
	_events.append("crit" if crit else "hit")
	for on_hit in effects:
		if on_hit["type"] == "on_hit" and _rng.randf() * 100.0 < on_hit["chance"]:
			_apply_status(enemy, on_hit["apply"], stats)
	if enemy.hp <= 0.0:
		_defeat(enemy)


## 条件付き効果の判定に使う状況。敵の状態は、いま相手にしている敵で判定する。
## 敵の弾のように、相手の敵がいないときは enemy を null にする。
func _context(enemy: StageEnemy) -> Dictionary:
	return {
		"enemy_blinded": enemy != null and enemy.statuses.has("blind"),
		"enemy_poisoned": enemy != null and enemy.statuses.has("poison"),
		"low_hp": player_hp <= player_max_hp * LOW_HP_RATIO,
	}


## 重ねがけすると持続時間が戻る。
func _apply_status(enemy: StageEnemy, status: String, stats: Dictionary) -> void:
	enemy.statuses[status] = STATUS_DURATION[status]
	if status == "poison":
		enemy.poison_dps = stats["attack"] * POISON_DAMAGE_RATIO


func _defeat(enemy: StageEnemy) -> void:
	enemies.erase(enemy)
	_events.append("kill")
	# EXP獲得量の倍率を掛ける。整数にならない分は次の撃破に持ち越す
	_exp_fraction += enemy.exp * Stats.calculate(_effects)["exp_gain"] / 100.0
	var whole := floori(_exp_fraction + 0.0001)
	exp += whole
	_exp_fraction -= whole
	kills += 1
	if _wall.remaining() > 0 and _loot_rng.randf() < drop_chance(time):
		drops.append(StageDrop.new(enemy.position, _wall.draw()))


## 手の届く牌のうち、いちばん近い1枚を手牌に取る。捨てる牌を決めるまで次は拾えない。
func _pick_up() -> void:
	if hand == null or not hand.can_draw():
		return
	var nearest: StageDrop = null
	var nearest_distance := INF
	for drop in drops:
		var distance := drop.position.distance_to(player_position)
		if distance <= PLAYER_RADIUS + PICKUP_RADIUS and distance < nearest_distance:
			nearest = drop
			nearest_distance = distance
	if nearest == null:
		return
	drops.erase(nearest)
	hand.draw(nearest.tile)
	_events.append("pickup")
	_apply_hand()


## クリアしたときの後片付け。画面上の敵と弾を消す。
func _clear_field() -> void:
	despawned = enemies.duplicate()
	enemies.clear()
	projectiles.clear()
	enemy_projectiles.clear()


## 前回取り出してから弾が当たった記録を返し、記録を空にする（ダメージの数値の表示用）。
## 毒のような継続ダメージは、毎フレーム出ると数字で埋まるので記録しない。
func take_hits() -> Array[Dictionary]:
	var hits := _hits
	_hits = []
	return hits


## 前回取り出してから撃った武器と向きを返し、記録を空にする（発射の演出用）。
func take_shots() -> Array[Dictionary]:
	var shots := _shots
	_shots = []
	return shots


## weapons の index 番目の武器が、次に撃つまでにどれだけ溜まっているか（0〜1）。
func weapon_charge(index: int) -> float:
	return clampf(_gauges[index] / ACTION_GAUGE, 0.0, 1.0) if index < _gauges.size() else 0.0


## 前回取り出してから起きた出来事を起きた順に返し、記録を空にする（効果音用）。
func take_events() -> Array[String]:
	var events := _events
	_events = []
	return events


## 武器の射程。この距離以内の敵を狙う
func attack_range(weapon := BASE_WEAPON) -> float:
	return Stats.calculate(_effects + weapon["effects"])["range"] * weapon["range"]


## 持っている武器のうち、いちばん長い射程（表示用）
func longest_range() -> float:
	return weapons.map(attack_range).max()


func _nearest_enemy_within(reach: float) -> StageEnemy:
	var nearest: StageEnemy = null
	var nearest_distance := reach
	for enemy in enemies:
		var distance := enemy.position.distance_to(player_position)
		if distance <= nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


func _enemies_act(delta: float) -> void:
	# 倒した敵はリストから消えるので、複製を回す
	for enemy in enemies.duplicate():
		if enemy.statuses.has("poison"):
			enemy.hp -= enemy.poison_dps * delta
			if enemy.hp <= 0.0:
				_defeat(enemy)
				continue
		for status in enemy.statuses.keys():
			enemy.statuses[status] -= delta
			if enemy.statuses[status] <= 0.0:
				enemy.statuses.erase(status)
		_move_enemy(enemy, delta)
		enemy.contact_cooldown = maxf(enemy.contact_cooldown - delta, 0.0)
		if enemy.attack > 0.0 and enemy.contact_cooldown <= 0.0 and _touches_player(enemy):
			enemy.contact_cooldown = CONTACT_COOLDOWN
			if enemy.statuses.has("blind") and _rng.randf() < BLIND_MISS_CHANCE:
				continue
			_hurt_player(enemy.attack, _context(enemy))
			if state == State.FAILED:
				return
	_separate_enemies(delta)


## 種類と状態異常に応じて敵を動かす。
func _move_enemy(enemy: StageEnemy, delta: float) -> void:
	var speed := enemy.move_speed * (POISON_SLOW if enemy.statuses.has("poison") else 1.0)
	enemy.cooldown = maxf(enemy.cooldown - delta, 0.0)
	if enemy.statuses.has("blind"):
		# 見失ったので、溜めていた突進もやめる
		enemy.action = ""
		_wander(enemy, speed * BLIND_WANDER_SPEED, delta)
		return
	match enemy.kind:
		"charger":
			_act_charger(enemy, speed, delta)
		"shooter":
			_act_shooter(enemy, speed, delta)
		_:
			enemy.position = enemy.position.move_toward(player_position, speed * delta)


## 盲目の敵は、ときどき向きを変えながらでたらめな方向に歩く。
func _wander(enemy: StageEnemy, speed: float, delta: float) -> void:
	enemy.wander_timer -= delta
	if enemy.wander_timer <= 0.0:
		enemy.wander_direction = Vector2.from_angle(_rng.randf() * TAU)
		enemy.wander_timer = _rng.randf_range(BLIND_WANDER_TIME.x, BLIND_WANDER_TIME.y)
	enemy.position = _clamp_to_arena(enemy.position + enemy.wander_direction * speed * delta, enemy.radius)


func _act_charger(enemy: StageEnemy, speed: float, delta: float) -> void:
	if enemy.action == "":
		if enemy.cooldown <= 0.0 and enemy.position.distance_to(player_position) <= CHARGE_RANGE:
			enemy.action = "windup"
			enemy.action_timer = CHARGE_WINDUP
			enemy.dash_direction = enemy.position.direction_to(player_position)
			_events.append("charge")
		else:
			enemy.position = enemy.position.move_toward(player_position, speed * delta)
		return
	if enemy.action == "windup":
		enemy.action_timer -= delta
		if enemy.action_timer > 0.0001:
			return
		# 溜め終わったフレームから突進する
		enemy.action = "dash"
		enemy.action_timer = CHARGE_DURATION
	enemy.position = _clamp_to_arena(enemy.position + enemy.dash_direction * CHARGE_SPEED * delta, enemy.radius)
	enemy.action_timer -= delta
	if enemy.action_timer <= 0.0001:
		enemy.action = ""
		enemy.cooldown = CHARGE_COOLDOWN


func _act_shooter(enemy: StageEnemy, speed: float, delta: float) -> void:
	var distance := enemy.position.distance_to(player_position)
	if distance > SHOOTER_DISTANCE + SHOOTER_BAND:
		enemy.position = enemy.position.move_toward(player_position, speed * delta)
	elif distance < SHOOTER_DISTANCE - SHOOTER_BAND:
		var away := player_position.direction_to(enemy.position)
		if away == Vector2.ZERO:
			away = Vector2.LEFT
		enemy.position = _clamp_to_arena(enemy.position + away * speed * delta, enemy.radius)
	if enemy.cooldown <= 0.0 and distance <= SHOOTER_DISTANCE + SHOOTER_BAND * 2.0:
		enemy.cooldown = SHOOT_INTERVAL
		var projectile := StageProjectile.new(enemy.position, enemy.position.direction_to(player_position) * ENEMY_PROJECTILE_SPEED)
		projectile.max_distance = ENEMY_PROJECTILE_RANGE
		projectile.damage = enemy.attack
		enemy_projectiles.append(projectile)
		_events.append("enemy_shoot")


func _move_enemy_projectiles(delta: float) -> void:
	for projectile in enemy_projectiles.duplicate():
		projectile.position += projectile.velocity * delta
		projectile.traveled += projectile.velocity.length() * delta
		if projectile.position.distance_to(player_position) <= PLAYER_RADIUS + ENEMY_PROJECTILE_RADIUS:
			enemy_projectiles.erase(projectile)
			_hurt_player(projectile.damage, _context(null))
			if state == State.FAILED:
				return
		elif projectile.traveled >= projectile.max_distance:
			enemy_projectiles.erase(projectile)


## 敵の攻撃をプレイヤーに当てる。回避率の確率で避ける。
func _hurt_player(attack: float, context: Dictionary) -> void:
	var stats := Stats.calculate(_effects, context)
	if stats["dodge"] > 0.0 and _rng.randf() * 100.0 < stats["dodge"]:
		return
	player_hp -= _damage(attack, stats["defense"])
	_events.append("hurt")
	if player_hp <= 0.0:
		player_hp = 0.0
		state = State.FAILED
		_events.append("fail")


## 重なった敵どうしを押し離す。一度に全部は戻さないので、群れると多少は重なる。
func _separate_enemies(delta: float) -> void:
	var ratio := minf(SEPARATION_RATE * delta, 1.0)
	for i in enemies.size():
		var a := enemies[i]
		for j in range(i + 1, enemies.size()):
			var b := enemies[j]
			var offset := b.position - a.position
			var reach := a.radius + b.radius
			var distance := offset.length()
			if distance >= reach:
				continue
			# まったく同じ位置なら、組み合わせごとに決まった向きに離す
			var direction := offset / distance if distance > 0.001 else Vector2.from_angle(i * 2.4 + j)
			var push := direction * (reach - distance) * ratio / 2.0
			a.position = _clamp_to_arena(a.position - push, a.radius)
			b.position = _clamp_to_arena(b.position + push, b.radius)


func _clamp_to_arena(position: Vector2, radius: float) -> Vector2:
	return position.clamp(Vector2.ONE * radius, ARENA_SIZE - Vector2.ONE * radius)


func _touches_player(enemy: StageEnemy) -> bool:
	return enemy.position.distance_to(player_position) <= PLAYER_RADIUS + enemy.radius


func _damage(attack: float, target_defense: float) -> float:
	return attack * 100.0 / (100.0 + target_defense)
