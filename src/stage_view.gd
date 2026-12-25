class_name StageView
extends Control
## ランを描画し、WASD／矢印キーの入力でプレイヤーを動かす。下に並べた手牌の牌をクリックすると捨てる。
## 決着したら敵を消して見出しを出し、END_DELAY 秒の演出のあとに finished を出す。演出の間も描画は続ける。
## F3 でデバッグ表示（湧き方のグラフと敵の内訳）を切り替える。
## アリーナは画面の高さいっぱいに拡大縮小して中央に描き、その上に HUD（左上の HP・EXP バー、上部の経過時間）を重ねる。

signal finished(stage: Stage)

const MARGIN := 8.0
const COLOR_OUTSIDE := Color("121317")
const COLOR_ARENA := Color("2b2d33")
const COLOR_ARENA_BORDER := Color("0d0e11")
const COLOR_ROCK := Color("383b43")
const COLOR_GRASS := Color("3b4a3c")
const COLOR_OUTLINE := Color("101114")
const COLOR_PLAYER := Color("f2c14e")
const COLOR_RANGE := Color(1, 1, 1, 0.05)
## 撃った武器の牌の種類ごとの、弾の色。"" は基本の攻撃
const PROJECTILE_COLORS := {"": Color("fff2b3"), "m": Color("ff6b5a"), "p": Color("3d9bff"), "s": Color("7be84a"), "z": Color("cf94ff")}
const COLOR_ENEMY := Color("9b6bd6")
## 種類ごとの敵の色
const ENEMY_COLORS := {"chaser": Color("9b6bd6"), "charger": Color("e0773f"), "shooter": Color("3fb6c9")}
const KIND_LABELS := {"chaser": "追跡", "charger": "突進", "shooter": "射撃"}
const COLOR_ENEMY_PROJECTILE := Color("ff7a5c")
const COLOR_CHARGE_WARNING := Color(1.0, 0.3, 0.2, 0.35)
## デバッグ表示
const DEBUG_PANEL_SIZE := Vector2(440, 330)
const DEBUG_GRAPH_HEIGHT := 170.0
const COLOR_DEBUG_BACK := Color(0, 0, 0, 0.6)
const COLOR_DEBUG_GRID := Color(1, 1, 1, 0.12)
const COLOR_DEBUG_EXPECTED := Color("8a8fa0")
const COLOR_DEBUG_SPAWNED := Color("f2c14e")
const COLOR_DEBUG_ALIVE := Color("e05a5a")
const COLOR_BLIND := Color("8a8fa0")
const COLOR_POISON := Color("7bd36a")
const COLOR_ENEMY_HP_BACK := Color("33373f")
const COLOR_ENEMY_HP := Color("e05a5a")
const COLOR_HP := Color("d03a3a")
const COLOR_EXP := Color("4cc552")
const COLOR_BAR_BACK := Color("2a2b30")
const COLOR_TEXT := Color.WHITE
const COLOR_CRIT := Color("ffd23f")
## 落ちている牌の高さ（アリーナの座標）
const DROP_HEIGHT := 48.0
## 左上の HP・EXP バーの大きさ
const BAR_SIZE := Vector2(260, 26)
## 下の中央に出す手牌の、牌の大きさ・ツモった牌を離す幅・武器のバーの間隔と高さ・画面の下に空ける高さ（バーを含む）
const HAND_TILE := Vector2(50, 68)
const DRAWN_GAP := 18.0
const WEAPON_BAR_GAP := 10.0
const WEAPON_BAR_HEIGHT := 6.0
const HAND_AREA_HEIGHT := 112.0
## カーソルを重ねた牌が浮く高さ
const HOVER_LIFT := 8.0
## 組の印の色（左の組から順に4つ）と太さ、印の下に出すセットボーナスの文字の大きさ
const GROUP_COLORS: Array[Color] = [Color("7ee07e"), Color("5fb8ff"), Color("ff9d5c"), Color("d48cff")]
const MARK_HEIGHT := 4.0
const CAPTION_SIZE := 13
const HAND_TEXT_SIZE := 18
const CLOCK_SIZE := 40
const COLOR_HAND_BACK := Color("14151a")
const COLOR_HIGHLIGHT := Color("f2c14e")
const COLOR_BREAK := Color("ff6b6b")
## 捨てるまで拾えない間、落ちている牌に重ねる影
const COLOR_DROP_SHADE := Color(0.07, 0.07, 0.09, 0.6)
## 武器を撃ったときにバーと銃口が光る秒数
const FLASH_TIME := 0.25
## ダメージの数値が浮いている秒数と、その間に上がる高さ
const DAMAGE_NUMBER_LIFETIME := 0.7
const DAMAGE_NUMBER_RISE := 36.0
## 地面の模様の数。アリーナの座標で一度だけ決める
const GROUND_DECORATIONS := 130
## 決着してから finished を出すまでの秒数と、そのうち消える敵の演出の秒数
const END_DELAY := 1.5
const DESPAWN_TIME := 0.4
const COLOR_CLEAR := Color("ffe680")
const COLOR_FAILED := Color("ff6b6b")

var stage: Stage
## ランで起きた出来事の効果音を鳴らす先。null なら鳴らさない
var sound: SoundPlayer
## F3 で切り替えるデバッグ表示
var debug_visible := false
## カーソルを重ねている手牌の牌の位置。なければ TileHand.NONE
var _hovered := TileHand.NONE
## 手牌から求めた表示の内容（牌ごとの組の番号、組の並び、完成の文字）と、求めたときの手牌。牌が動くまで使い回す
var _shown := {"tiles": null, "ids": [], "melds": [], "complete": ""}
## 浮いているダメージの数値: {position（アリーナの座標）, text, crit, age}
var _damage_numbers: Array[Dictionary] = []
## 撃ったときの光: {slot, suit, direction, age}
var _flashes: Array[Dictionary] = []
## 地面の模様: {position, kind, size, angle}
var _ground: Array[Dictionary] = []
## プレイヤーの目の向き（最後に動いた向き）
var _facing := Vector2.RIGHT
## 決着してからの秒数。まだ決着していなければ -1
var _end_time := -1.0
var _finished_emitted := false


func _init() -> void:
	# 牌の絵は縮小して描くので、ミップマップを使って粗くならないようにする
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(_set_hovered.bind(TileHand.NONE))
	_ground = _make_ground()


func start(p_stage: Stage) -> void:
	stage = p_stage
	_set_hovered(TileHand.NONE)
	_flashes.clear()
	_damage_numbers.clear()
	_end_time = -1.0
	_finished_emitted = false
	queue_redraw()


## 進行中のランを止める（結果の画面に移るとき）。
func stop() -> void:
	stage = null


func _physics_process(delta: float) -> void:
	if stage == null:
		return
	if stage.state == Stage.State.PLAYING:
		var direction := _input_direction()
		if direction != Vector2.ZERO:
			_facing = direction.normalized()
		stage.step(delta, direction)
		_play_sounds()
		if stage.state != Stage.State.PLAYING:
			_end_time = 0.0
	else:
		_end_time += delta
		if _end_time >= END_DELAY and not _finished_emitted:
			_finished_emitted = true
			# 受け取った側がその場で stop（stage を null に）することがあるので、ここで終える
			finished.emit(stage)
			return
	_update_damage_numbers(delta)
	_update_flashes(delta)
	queue_redraw()


func _play_sounds() -> void:
	for event in stage.take_events():
		if sound != null:
			sound.play(event)


## 決着後の演出で出す見出し。決着していなければ ""。
func ending_text() -> String:
	if stage == null or _end_time < 0.0:
		return ""
	return "生き延びた！" if stage.state == Stage.State.CLEARED else "力尽きた…"


func _update_flashes(delta: float) -> void:
	for flash in _flashes:
		flash["age"] += delta
	_flashes = _flashes.filter(func(f: Dictionary): return f["age"] < FLASH_TIME)
	for shot in stage.take_shots():
		_flashes.append({"slot": shot["weapon"]["slot"], "suit": shot["weapon"]["suit"], "direction": shot["direction"], "age": 0.0})


## 武器のバーの光の強さ。撃った瞬間が1で、FLASH_TIME 秒で0になる。
func flash_of(slot: int) -> float:
	var strength := 0.0
	for flash in _flashes:
		if flash["slot"] == slot:
			strength = maxf(strength, 1.0 - flash["age"] / FLASH_TIME)
	return strength


func _update_damage_numbers(delta: float) -> void:
	for number in _damage_numbers:
		number["age"] += delta
	_damage_numbers = _damage_numbers.filter(func(n: Dictionary): return n["age"] < DAMAGE_NUMBER_LIFETIME)
	for hit in stage.take_hits():
		_damage_numbers.append({"position": hit["position"], "text": str(maxi(roundi(hit["damage"]), 1)), "crit": hit["crit"], "age": 0.0})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		debug_visible = not debug_visible
		queue_redraw()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## デバッグ表示の文章。
func debug_lines() -> Array[String]:
	var counts := {}
	for kind in StageEnemy.KINDS:
		counts[kind] = 0
	for enemy in stage.enemies:
		counts[enemy.kind] += 1
	var alive := PackedStringArray()
	for kind in counts:
		alive.append("%s %d" % [KIND_LABELS[kind], counts[kind]])
	var weights := PackedStringArray()
	var kind_weights := Stage.kind_weights(stage.time)
	for kind in kind_weights:
		weights.append("%s %.2f" % [KIND_LABELS[kind], kind_weights[kind]])
	return [
		"デバッグ（F3）　%.1f / %.0f 秒" % [stage.time, stage.duration],
		"毎秒の湧く数 %.2f（始め %.2f → 終わり %.2f）" % [stage.spawn_rate(stage.time), stage.spawn_rate(0.0), stage.spawn_rate(stage.duration)],
		"湧いた数 %d（予定 %.1f / ラン全体 %.1f）" % [stage.spawned, stage.expected_spawns(stage.time), stage.expected_spawns(stage.duration)],
		"画面上の敵 %d（%s）" % [stage.enemies.size(), "　".join(alive)],
		"種類の重み %s" % "　".join(weights),
	]


## 入力マップを増やさずに済むよう、キーを直接見る。
func _input_direction() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direction.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direction.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direction.y += 1
	return direction


## アリーナを描ける領域。上の HUD はアリーナに重ねるが、手牌は敵を隠さないよう下に場所を空ける
func _arena_area() -> Rect2:
	var area := Rect2(Vector2.ONE * MARGIN, size - Vector2.ONE * MARGIN * 2.0)
	if stage != null and stage.hand != null:
		area.size.y -= HAND_AREA_HEIGHT - MARGIN
	return area


func _hand_width() -> float:
	return HAND_TILE.x * TileHand.COMPLETE_SIZE + DRAWN_GAP


## 手牌の index 番目の牌を描く場所。ツモった牌（14枚目）は少し離す。
func hand_tile_rect(index: int) -> Rect2:
	var left := (size.x - _hand_width()) / 2.0 + (DRAWN_GAP if index >= TileHand.HAND_SIZE else 0.0)
	return Rect2(Vector2(left + HAND_TILE.x * index, size.y - HAND_AREA_HEIGHT + 6.0), HAND_TILE)


## position にある手牌の牌の位置。なければ TileHand.NONE。
func _tile_at(position: Vector2) -> int:
	if stage != null and stage.hand != null:
		for i in stage.hand.tiles.size():
			if hand_tile_rect(i).has_point(position):
				return i
	return TileHand.NONE


## 戦いながら操作するので、離すのを待たず、押した瞬間に捨てる。
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_set_hovered(_tile_at(event.position))
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or _hovered == TileHand.NONE:
		return
	if stage.discard(_hovered):
		_set_hovered(_tile_at(event.position))
	elif sound != null:
		sound.play("deny")


func _set_hovered(index: int) -> void:
	_hovered = index
	queue_redraw()


## index 番目の牌を捨てたとき、今より組が増えるか完成するなら 1、減るか完成が崩れるなら -1、変わらなければ 0。
func discard_result(index: int) -> int:
	var after := TileHand.new()
	after.deal(stage.hand.tiles)
	if not after.discard(index):
		return 0
	return signi(_progress(after) - _progress(stage.hand.active()))


func _progress(hand: TileHand) -> int:
	return hand.melds().size() + (1 if hand.is_complete() else 0)


## カーソルを重ねた牌の、名前・効果・捨てたときの変化。重ねていなければ ""。
func hover_text() -> String:
	if stage == null or stage.hand == null or _hovered == TileHand.NONE or _hovered >= stage.hand.tiles.size():
		return ""
	var tile := stage.hand.tiles[_hovered]
	var parts := PackedStringArray([Tile.label(tile), EffectRow.short_text(HandBuffs.tile_effect(tile))])
	match discard_result(_hovered):
		1:
			parts.append("捨てると組ができる")
		-1:
			parts.append("捨てると組が崩れる")
	return "　".join(parts)


## 完成していれば、役と倍率。
func complete_text() -> String:
	_refresh_shown()
	return _shown["complete"]


func _refresh_shown() -> void:
	if _shown["tiles"] == stage.hand.tiles:
		return
	# ツモった牌は離れているので、隣り合っていても組の印は付けない
	var held := TileHand.new()
	held.deal(stage.hand.tiles.slice(0, TileHand.HAND_SIZE))
	var active := stage.hand.active()
	var names := PackedStringArray(Yaku.list(active).map(func(y: Dictionary): return "%s %d翻" % [y["name"], y["han"]]))
	_shown = {
		"tiles": stage.hand.tiles.duplicate(), "ids": held.group_ids(), "melds": held.melds(),
		"complete": "" if names.is_empty() else "完成！　%s　→　すべてのバフ ×%.1f" % ["・".join(names), Yaku.multiplier(active)],
	}


## 秒数を「1:05」の形にする。
static func clock_text(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## 武器の溜まり具合のバーを描く場所。手牌のすぐ下に、手牌の幅で並べる。
func weapon_bar_rect(index: int) -> Rect2:
	var count := Weapon.START.size()
	var first := hand_tile_rect(0)
	var width := (_hand_width() - WEAPON_BAR_GAP * (count - 1)) / count
	return Rect2(first.position.x + (width + WEAPON_BAR_GAP) * index, size.y - WEAPON_BAR_HEIGHT - 5.0, width, WEAPON_BAR_HEIGHT)


func _view_scale() -> float:
	var available := _arena_area().size
	return maxf(minf(available.x / Stage.ARENA_SIZE.x, available.y / Stage.ARENA_SIZE.y), 0.01)


func to_screen(arena_pos: Vector2) -> Vector2:
	var area := _arena_area()
	var arena_on_screen := Stage.ARENA_SIZE * _view_scale()
	return area.position + (area.size - arena_on_screen) / 2.0 + arena_pos * _view_scale()


## 毎回同じ模様になるよう、乱数のシードを固定して決める。
func _make_ground() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	var result: Array[Dictionary] = []
	for i in GROUND_DECORATIONS:
		result.append({
			# 模様がアリーナの枠の外にはみ出さないよう、端から少し内側に置く
			"position": Vector2(rng.randf_range(20.0, Stage.ARENA_SIZE.x - 20.0), rng.randf_range(20.0, Stage.ARENA_SIZE.y - 20.0)),
			"kind": "rock" if rng.randf() < 0.55 else "grass",
			"size": rng.randf_range(4.0, 9.0),
			"angle": rng.randf_range(-0.4, 0.4),
		})
	return result


func _draw() -> void:
	if stage == null:
		return
	var view_scale := _view_scale()
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_OUTSIDE)
	var arena := Rect2(to_screen(Vector2.ZERO), Stage.ARENA_SIZE * view_scale)
	draw_rect(arena, COLOR_ARENA)
	_draw_ground(view_scale)
	draw_rect(arena, COLOR_ARENA_BORDER, false, 4.0)

	var player := to_screen(stage.player_position)
	_draw_range(player, stage.longest_range() * view_scale, arena)
	for drop in stage.drops:
		var drop_size := Vector2(TileFace.ASPECT, 1.0) * DROP_HEIGHT * view_scale
		var drop_rect := Rect2(to_screen(drop.position) - drop_size / 2.0, drop_size)
		TileFace.draw(self, drop_rect, drop.tile)
		if stage.hand != null and not stage.hand.can_draw():
			draw_rect(drop_rect.grow(1.5), COLOR_DROP_SHADE)
	for enemy in stage.enemies:
		_draw_enemy(enemy, view_scale)
	_draw_despawned(view_scale)
	_draw_player(player, view_scale)
	_draw_muzzles(player, view_scale)
	for projectile in stage.enemy_projectiles:
		var center := to_screen(projectile.position)
		draw_circle(center, (Stage.ENEMY_PROJECTILE_RADIUS + 2.0) * view_scale, COLOR_OUTLINE)
		draw_circle(center, Stage.ENEMY_PROJECTILE_RADIUS * view_scale, COLOR_ENEMY_PROJECTILE)
	for projectile in stage.projectiles:
		var tip := to_screen(projectile.position)
		# 進行方向に短い尾を引いて、飛んでいる向きが分かるようにする
		var tail := tip - projectile.velocity.normalized() * 10.0 * view_scale
		draw_line(tail, tip, PROJECTILE_COLORS[projectile.suit], Stage.PROJECTILE_RADIUS * view_scale)
		draw_circle(tip, Stage.PROJECTILE_RADIUS * view_scale, PROJECTILE_COLORS[projectile.suit])
	_draw_damage_numbers()
	_draw_hud()
	if stage.hand != null:
		_draw_hand()
	if debug_visible:
		_draw_debug()
	_draw_ending()


func _draw_ground(view_scale: float) -> void:
	for deco in _ground:
		var center := to_screen(deco["position"])
		var s: float = deco["size"] * view_scale
		if deco["kind"] == "rock":
			_draw_ellipse(center, Vector2(s, s * 0.65), COLOR_ROCK)
		else:
			for i in 3:
				var angle: float = deco["angle"] + (i - 1) * 0.45
				draw_line(center, center + Vector2.UP.rotated(angle) * s * 1.4, COLOR_GRASS, 2.0)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 12:
		var t := TAU * i / 12.0
		points.append(center + Vector2(cos(t) * radius.x, sin(t) * radius.y))
	draw_colored_polygon(points, color)


## 射程の円は、アリーナの外にはみ出す部分を切り取って描く。
func _draw_range(center: Vector2, radius: float, arena: Rect2) -> void:
	var circle := PackedVector2Array()
	for i in 64:
		circle.append(center + Vector2.from_angle(TAU * i / 64.0) * radius)
	var rect := PackedVector2Array([arena.position, Vector2(arena.end.x, arena.position.y), arena.end, Vector2(arena.position.x, arena.end.y)])
	for polygon in Geometry2D.intersect_polygons(circle, rect):
		draw_colored_polygon(polygon, COLOR_RANGE)


func _draw_player(center: Vector2, view_scale: float) -> void:
	var radius := Stage.PLAYER_RADIUS * view_scale
	draw_circle(center, radius + 2.5, COLOR_OUTLINE)
	draw_circle(center, radius, COLOR_PLAYER)
	_draw_eyes(center, radius, _facing)


## 撃った瞬間、武器の色の光を撃った向きに出す。
func _draw_muzzles(center: Vector2, view_scale: float) -> void:
	for flash in _flashes:
		var strength: float = 1.0 - flash["age"] / FLASH_TIME
		var color := Color(PROJECTILE_COLORS[flash["suit"]], strength)
		var angle: float = flash["direction"].angle()
		draw_arc(center, (Stage.PLAYER_RADIUS + 14.0 - 8.0 * strength) * view_scale, angle - 0.6, angle + 0.6, 12, color, 5.0 * view_scale)


## 下の中央に手牌を並べ、組の印とセットボーナスを付ける。いちばん下のバーは武器ごとに次に撃つまでの溜まり具合で、撃つと光る。
func _draw_hand() -> void:
	_refresh_shown()
	var font := ThemeDB.fallback_font
	var tiles := stage.hand.tiles
	draw_rect(hand_tile_rect(0).merge(hand_tile_rect(TileHand.COMPLETE_SIZE - 1)).grow(4.0), COLOR_HAND_BACK)
	for i in tiles.size():
		if tiles[i] == TileHand.NONE:
			continue
		var rect := hand_tile_rect(i)
		if i == _hovered:
			rect.position.y -= HOVER_LIFT
		TileFace.draw(self, rect.grow(-2.0), tiles[i])
		if i == _hovered and stage.hand.has_drawn():
			draw_rect(rect, COLOR_BREAK if discard_result(i) < 0 else COLOR_HIGHLIGHT, false, 3.0)
		elif i >= TileHand.HAND_SIZE:
			draw_rect(rect, COLOR_HIGHLIGHT, false, 2.0)
	var ids: Array = _shown["ids"]
	for i in ids.size():
		if ids[i] == TileHand.NONE or ids[i] == TileHand.PAIR:
			continue
		var rect := hand_tile_rect(i)
		var color := GROUP_COLORS[ids[i]]
		draw_rect(Rect2(rect.position.x, rect.end.y + 2.0, rect.size.x, MARK_HEIGHT), color)
		if i > 0 and i + 1 < ids.size() and ids[i - 1] == ids[i] and ids[i + 1] == ids[i]:
			draw_string(font, Vector2(rect.position.x - rect.size.x, rect.end.y + MARK_HEIGHT + CAPTION_SIZE + 2.0),
				EffectRow.short_text(HandBuffs.set_bonus(_shown["melds"][ids[i]])), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x * 3.0, CAPTION_SIZE, color)
	var text := hover_text()
	var text_color := COLOR_TEXT
	if text == "":
		text = _shown["complete"]
		text_color = COLOR_HIGHLIGHT
	if text != "":
		var baseline := Vector2(0, hand_tile_rect(0).position.y - HOVER_LIFT - 10.0)
		draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, HAND_TEXT_SIZE, 6, COLOR_OUTLINE)
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, HAND_TEXT_SIZE, text_color)
	for i in stage.weapons.size():
		var slot: int = stage.weapons[i]["slot"]
		if slot < 0:
			continue
		var bar := weapon_bar_rect(slot)
		var color: Color = PROJECTILE_COLORS[stage.weapons[i]["suit"]]
		var flash := flash_of(slot)
		if flash > 0.0:
			draw_rect(bar.grow(1.0 + 3.0 * flash), Color(color, flash))
		draw_rect(bar.grow(1.0), COLOR_OUTLINE)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * stage.weapon_charge(i), bar.size.y)), color)


## 白目と黒目。黒目は looking の向きに寄せる。
func _draw_eyes(center: Vector2, radius: float, looking: Vector2) -> void:
	var side := Vector2(-looking.y, looking.x)
	for side_sign: float in [-1.0, 1.0]:
		var eye: Vector2 = center + looking * radius * 0.35 + side * side_sign * radius * 0.35
		draw_circle(eye, radius * 0.26, Color.WHITE)
		draw_circle(eye + looking * radius * 0.1, radius * 0.13, COLOR_OUTLINE)


func _draw_enemy(enemy: StageEnemy, view_scale: float) -> void:
	var center := to_screen(enemy.position)
	var radius := enemy.radius * view_scale
	var color: Color = ENEMY_COLORS[enemy.kind]
	var blind := enemy.statuses.has("blind")
	# 盲目ならうろついている向き、そうでなければプレイヤーを見る
	var looking := enemy.wander_direction if blind and enemy.wander_direction != Vector2.ZERO \
		else enemy.position.direction_to(stage.player_position)
	if enemy.action == "windup":
		# 突進の溜め: 進む先を赤く示し、震わせる
		var reach := Stage.CHARGE_SPEED * Stage.CHARGE_DURATION * view_scale
		draw_line(center, center + enemy.dash_direction * reach, COLOR_CHARGE_WARNING, radius * 2.0)
		center += Vector2(sin(enemy.action_timer * 90.0), cos(enemy.action_timer * 70.0)) * 2.0 * view_scale
		color = color.lerp(Color.WHITE, 0.5 * (1.0 - enemy.action_timer / Stage.CHARGE_WINDUP))
		looking = enemy.dash_direction
	if blind:
		color = color.lerp(COLOR_BLIND, 0.6)
	draw_circle(center, radius + 2.5, COLOR_OUTLINE)
	match enemy.kind:
		"charger":
			# 頭の角
			var side := Vector2(-looking.y, looking.x)
			for side_sign: float in [-1.0, 1.0]:
				var base := center + looking * radius * 0.5 + side * side_sign * radius * 0.6
				draw_colored_polygon(PackedVector2Array([base - side * side_sign * radius * 0.3, base + side * side_sign * radius * 0.25,
					base + (looking * 0.9 + side * side_sign * 0.5) * radius * 0.8]), COLOR_OUTLINE.lerp(color, 0.3))
		"shooter":
			# 砲身
			draw_line(center, center + looking * radius * 1.5, COLOR_OUTLINE, radius * 0.7)
			draw_line(center, center + looking * radius * 1.4, color.darkened(0.3), radius * 0.45)
	draw_circle(center, radius, color)
	_draw_eyes(center, radius, looking)
	if blind:
		var font := ThemeDB.fallback_font
		var mark := center + Vector2(-radius, -radius - 6.0)
		draw_string_outline(font, mark, "?", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 18, 4, COLOR_OUTLINE)
		draw_string(font, mark, "?", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 18, Color.WHITE)
	if enemy.statuses.has("poison"):
		draw_arc(center, radius + 4.0, 0.0, TAU, 24, COLOR_POISON, 2.0)
	if enemy.hp < enemy.max_hp:
		var top_left := center + Vector2(-radius, -radius - 8.0)
		draw_rect(Rect2(top_left, Vector2(radius * 2.0, 4.0)), COLOR_ENEMY_HP_BACK)
		draw_rect(Rect2(top_left, Vector2(radius * 2.0 * clampf(enemy.hp / enemy.max_hp, 0.0, 1.0), 4.0)), COLOR_ENEMY_HP)


## クリアで消した敵。縮みながら薄くなり、白い輪が広がって消える。
func _draw_despawned(view_scale: float) -> void:
	if _end_time < 0.0 or _end_time >= DESPAWN_TIME:
		return
	var t := _end_time / DESPAWN_TIME
	for enemy in stage.despawned:
		var center := to_screen(enemy.position)
		var radius := enemy.radius * view_scale
		draw_circle(center, radius * (1.0 - t), Color(ENEMY_COLORS[enemy.kind], 1.0 - t))
		draw_arc(center, radius * (1.0 + t), 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - t)), 2.0)


## 決着後の見出し。最初に少し大きく出てから落ち着く。
func _draw_ending() -> void:
	var text := ending_text()
	if text == "":
		return
	var font := ThemeDB.fallback_font
	var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - _end_time / 0.2)
	var font_size := roundi(64 * pop)
	var color := COLOR_CLEAR if stage.state == Stage.State.CLEARED else COLOR_FAILED
	var position := Vector2(0, size.y * 0.45 + font_size * 0.35)
	draw_string_outline(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 10, COLOR_OUTLINE)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


## 当たった位置から浮き上がり、消える直前に薄くなる。クリティカルは黄色で大きく出す。
func _draw_damage_numbers() -> void:
	var font := ThemeDB.fallback_font
	for number in _damage_numbers:
		var t: float = number["age"] / DAMAGE_NUMBER_LIFETIME
		var font_size := 22 if number["crit"] else 16
		var color: Color = COLOR_CRIT if number["crit"] else COLOR_TEXT
		color.a = clampf((1.0 - t) * 3.0, 0.0, 1.0)
		var outline := COLOR_OUTLINE
		outline.a = color.a
		var position := to_screen(number["position"]) + Vector2(-20, -10.0 - DAMAGE_NUMBER_RISE * t)
		draw_string_outline(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40, font_size, 4, outline)
		draw_string(font, position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40, font_size, color)


func _draw_hud() -> void:
	var top_left := Vector2(20, 16)
	_draw_big_bar(top_left, stage.player_hp / stage.player_max_hp, COLOR_HP,
		"%d / %d" % [ceili(stage.player_hp), ceili(stage.player_max_hp)], HORIZONTAL_ALIGNMENT_CENTER)
	var preview := PlayerLevel.new().preview(stage.exp)
	_draw_big_bar(top_left + Vector2(0, BAR_SIZE.y + 8), preview["ratio"], COLOR_EXP,
		"LV.%d" % preview["level"], HORIZONTAL_ALIGNMENT_RIGHT)
	var font := ThemeDB.fallback_font
	var text_pos := top_left + Vector2(2, BAR_SIZE.y * 2 + 40)
	var text := "撃破 %d　山 %d" % [stage.kills, stage.tiles_left()]
	draw_string_outline(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, COLOR_OUTLINE)
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, COLOR_TEXT)
	var clock := clock_text(stage.time)
	draw_string_outline(font, Vector2(0, 50), clock, HORIZONTAL_ALIGNMENT_CENTER, size.x, CLOCK_SIZE, 8, COLOR_OUTLINE)
	draw_string(font, Vector2(0, 50), clock, HORIZONTAL_ALIGNMENT_CENTER, size.x, CLOCK_SIZE, COLOR_TEXT)


## 黒い枠の付いた太いバー。text はバーの上に重ねて出す。
func _draw_big_bar(top_left: Vector2, ratio: float, color: Color, text: String, align: HorizontalAlignment) -> void:
	var rect := Rect2(top_left, BAR_SIZE)
	draw_rect(rect.grow(3.0), COLOR_OUTLINE)
	draw_rect(rect, COLOR_BAR_BACK)
	draw_rect(Rect2(top_left, Vector2(BAR_SIZE.x * clampf(ratio, 0.0, 1.0), BAR_SIZE.y)), color)
	var font := ThemeDB.fallback_font
	var text_pos := top_left + Vector2(8, BAR_SIZE.y / 2.0 + 6.0)
	draw_string_outline(font, text_pos, text, align, BAR_SIZE.x - 16, 17, 4, COLOR_OUTLINE)
	draw_string(font, text_pos, text, align, BAR_SIZE.x - 16, 17, COLOR_TEXT)


## 右上にデバッグ表示を出す。グラフは横軸がランの時間、縦軸が敵の数で、
## 予定の湧く数の累計（灰）・実際に湧いた数の累計（黄）・画面上の敵の数（赤）を描く。
func _draw_debug() -> void:
	var font := ThemeDB.fallback_font
	var panel := Rect2(Vector2(size.x - DEBUG_PANEL_SIZE.x - 16, 90), DEBUG_PANEL_SIZE)
	draw_rect(panel, COLOR_DEBUG_BACK)
	var y := panel.position.y + 22
	for line in debug_lines():
		draw_string(font, Vector2(panel.position.x + 12, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COLOR_TEXT)
		y += 20

	var graph := Rect2(Vector2(panel.position.x + 40, y + 6), Vector2(panel.size.x - 56, DEBUG_GRAPH_HEIGHT - 40))
	var top := stage.expected_spawns(stage.duration)
	for record in stage.history:
		top = maxf(top, record["spawned"])
	top = maxf(ceilf(top * 1.1 / 5.0) * 5.0, 5.0)
	for i in 6:
		var gy := graph.end.y - graph.size.y * i / 5.0
		draw_line(Vector2(graph.position.x, gy), Vector2(graph.end.x, gy), COLOR_DEBUG_GRID)
		draw_string(font, Vector2(panel.position.x + 4, gy + 5), "%d" % roundi(top * i / 5.0), HORIZONTAL_ALIGNMENT_RIGHT, 30, 12, COLOR_DEBUG_EXPECTED)
	draw_string(font, Vector2(graph.position.x, graph.end.y + 16), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_DEBUG_EXPECTED)
	draw_string(font, Vector2(graph.end.x - 60, graph.end.y + 16), "%d 秒" % roundi(stage.duration), HORIZONTAL_ALIGNMENT_RIGHT, 60, 12, COLOR_DEBUG_EXPECTED)

	var to_graph := func(t: float, count: float) -> Vector2:
		return graph.position + Vector2(graph.size.x * t / stage.duration, graph.size.y * (1.0 - count / top))
	var expected := PackedVector2Array()
	for i in 41:
		var t := stage.duration * i / 40.0
		expected.append(to_graph.call(t, stage.expected_spawns(t)))
	draw_polyline(expected, COLOR_DEBUG_EXPECTED, 1.5, true)
	var spawned := PackedVector2Array([to_graph.call(0.0, 0.0)])
	var alive := PackedVector2Array([to_graph.call(0.0, 0.0)])
	for record in stage.history:
		spawned.append(to_graph.call(record["time"], record["spawned"]))
		alive.append(to_graph.call(record["time"], record["alive"]))
	if spawned.size() > 1:
		# 倒していなければ2本は重なるので、湧いた累計を上に細く描く
		draw_polyline(alive, COLOR_DEBUG_ALIVE, 3.0, true)
		draw_polyline(spawned, COLOR_DEBUG_SPAWNED, 1.5, true)
	var now_x: float = to_graph.call(stage.time, 0.0).x
	draw_line(Vector2(now_x, graph.position.y), Vector2(now_x, graph.end.y), Color(1, 1, 1, 0.4))

	var legend := Vector2(panel.position.x + 12, panel.end.y - 10)
	for entry in [["予定の累計", COLOR_DEBUG_EXPECTED], ["湧いた累計", COLOR_DEBUG_SPAWNED], ["画面上の敵", COLOR_DEBUG_ALIVE]]:
		draw_line(legend + Vector2(0, -5), legend + Vector2(18, -5), entry[1], 3.0)
		draw_string(font, legend + Vector2(24, 0), entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLOR_TEXT)
		legend.x += 130
