extends RefCounted
## 手牌の育ち方の確認用。自動操縦で1ランを何度も通し、ウェーブごとの完成率・翻・理論DPMを出す（ヘッドレスで動く）。
## 環境変数 RUNS（回数、既定 200）、PLANS（PLANS の名前をカンマ区切り、既定は全部）、
## KILL（敵を倒す割合、既定 1。落ちた牌はすべて拾う）、
## BATTLE=1（KILL を使わず、逃げ回る自動操縦で実際に戦う。力尽きたらそのランは終わり）。

const AutoHand := preload("res://tools/auto_hand.gd")
const Balance := preload("res://tools/scenarios/balance.gd")
## 作戦の名前 -> 最初の方針と、switch_at ウェーブ目からの方針
const PLANS := {
	"fast": {"first": "fast", "then": "fast", "switch_at": 1},
	"flush": {"first": "flush", "then": "flush", "switch_at": 1},
	"triplets": {"first": "triplets", "then": "triplets", "switch_at": 1},
	"fast_then_flush": {"first": "fast", "then": "flush", "switch_at": 6},
}

var _pilot := Balance.new()


func run(_scene: Node) -> void:
	var runs := int(_env("RUNS", "200"))
	for plan in _env("PLANS", ",".join(PLANS.keys())).split(","):
		_report(plan, range(runs).map(func(i: int): return _play(PLANS[plan], i + 1)), runs)


func _env(name: String, default: String) -> String:
	return OS.get_environment(name) if OS.has_environment(name) else default


## 1ラン。各ウェーブに挑むときの手牌の {complete, han, dpm} と、拾った牌の数 loot、クリアしたか cleared を並べて返す。
func _play(plan: Dictionary, seed: int) -> Array:
	var wall := TileWall.new(seed)
	var hand := TileHand.new()
	var owned: Array[int] = []
	for i in TileHand.HAND_SIZE:
		owned.append(wall.draw())
	var waves := []
	for number in range(1, StageRoute.LENGTH + 1):
		var goal: String = plan["then"] if number >= plan["switch_at"] else plan["first"]
		hand.deal(AutoHand.choose(owned, goal))
		assert(hand.is_ready())
		var stage := Stage.new(HandWeapons.player_effects(hand), seed * 100 + number, number, wall, HandWeapons.list(hand, Weapon.START))
		var loot := _fight(stage) if _env("BATTLE", "0") == "1" else _draw(stage, wall, seed)
		waves.append({
			"complete": hand.is_complete(), "han": Yaku.han(hand), "dpm": AutoHand.dpm(hand),
			"loot": loot.size(), "cleared": stage.state != Stage.State.FAILED,
		})
		if stage.state == Stage.State.FAILED:
			break
		owned = hand.tiles + loot
	return waves


func _fight(stage: Stage) -> Array[int]:
	while stage.state == Stage.State.PLAYING:
		stage.step(Balance.STEP, _pilot._steer(stage))
	return stage.loot


## 戦わずに、倒した数だけ牌を引く。
func _draw(stage: Stage, wall: TileWall, seed: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 100 + stage.number
	var loot: Array[int] = []
	for i in roundi(stage.expected_spawns(stage.duration) * float(_env("KILL", "1"))):
		if wall.remaining() > 0 and rng.randf() < stage.drop_chance:
			loot.append(wall.draw())
	return loot


func _report(plan: String, results: Array, runs: int) -> void:
	print("[progress] 作戦 %s  %dラン" % [plan, runs])
	for number in range(1, StageRoute.LENGTH + 1):
		var waves := results.filter(func(r: Array): return r.size() >= number).map(func(r: Array): return r[number - 1])
		if waves.is_empty():
			break
		var complete := waves.filter(func(w: Dictionary): return w["complete"])
		print("[progress] W%-2d 挑戦%4d クリア%4d | 完成%3d%% 完成時の平均%.1f翻 5翻以上%3d%% | DPM 下位10%%%5d 中央%5d 上位10%%%5d | 拾った牌%.1f" % [
			number, waves.size(), waves.filter(func(w: Dictionary): return w["cleared"]).size(),
			roundi(100.0 * complete.size() / waves.size()), _mean(complete, "han"),
			roundi(100.0 * waves.filter(func(w: Dictionary): return w["han"] >= 5).size() / waves.size()),
			_quantile(waves, 0.1), _quantile(waves, 0.5), _quantile(waves, 0.9), _mean(waves, "loot")])
	var first := {}
	var best := {}
	for waves in results:
		var number := 0
		var han := 0
		for i in waves.size():
			if waves[i]["complete"] and number == 0:
				number = i + 1
			han = maxi(han, waves[i]["han"])
		first[number] = first.get(number, 0) + 1
		best[han] = best.get(han, 0) + 1
	first.sort()
	best.sort()
	print("[progress] 初めて完成した手で挑んだウェーブ（0は完成せず）: %s" % first)
	print("[progress] ラン中の最高翻（0は完成せず）: %s" % best)


func _mean(waves: Array, key: String) -> float:
	return waves.reduce(func(sum: float, w: Dictionary): return sum + w[key], 0.0) / maxi(waves.size(), 1)


func _quantile(waves: Array, ratio: float) -> int:
	var values := waves.map(func(w: Dictionary): return w["dpm"])
	values.sort()
	return roundi(values[roundi(ratio * (values.size() - 1))])
