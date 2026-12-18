extends RefCounted
## 難しさの確認用。逃げ回る自動操縦でいくつかの手牌を戦わせ、ステージごとのクリア率・残りHP・倒した割合を出す（ヘッドレスで動く）。
## 環境変数 STAGES（既定 1,3,5,7,10）、TRIALS（1条件あたりの回数、既定 4）、
## LOOSE（組になっていない武器の威力に掛ける倍率。カンマ区切りで複数、既定 1）。

const HANDS := {
	"組なし": "159m147p258s135z7z",
	"組1つ": "123m147p258s135z7z",
	"組2つ": "123m456p258s135z7z",
	"組4つ": "123m456p789s234m7z",
	"同じ牌3枚が4つ": "111m555p999s111z7z",
}
const STEP := 1.0 / 30.0


func run(_scene: Node) -> void:
	var stages := _env("STAGES", "1,3,5,7,10").split(",")
	var trials := int(_env("TRIALS", "4"))
	for loose in _env("LOOSE", "1").split(","):
		for hand_name in HANDS:
			var cells := PackedStringArray()
			for number in stages:
				cells.append(_measure(HANDS[hand_name], float(loose), int(number), trials))
			print("[balance] 組なし×%s %s | %s" % [loose, hand_name, " | ".join(cells)])


func _env(name: String, default: String) -> String:
	return OS.get_environment(name) if OS.has_environment(name) else default


func _measure(tiles: String, loose: float, number: int, trials: int) -> String:
	var hand := TileHand.new()
	hand.deal(Tile.parse(tiles))
	var weapons := HandWeapons.list(hand)
	for weapon in weapons:
		if MeldFinder.kind_of(hand.slot_tiles(weapon["slot"])) == "":
			weapon["power"] *= loose
	var cleared := 0
	var hp := 0.0
	var killed := 0.0
	for trial in trials:
		var stage := Stage.new([], trial + 1, number, null, weapons)
		while stage.state == Stage.State.PLAYING:
			stage.step(STEP, _steer(stage))
		cleared += 1 if stage.state == Stage.State.CLEARED else 0
		hp += stage.player_hp / stage.player_max_hp / trials
		killed += float(stage.kills) / maxi(stage.spawned, 1) / trials
	return "%d面 クリア%d/%d HP%3d%% 撃破%3d%%" % [number, cleared, trials, roundi(hp * 100), roundi(killed * 100)]


## 近くの敵と敵の弾から離れ、壁ぎわに寄りすぎないよう中央へも少し引かれる。
func _steer(stage: Stage) -> Vector2:
	var p := stage.player_position
	var direction := (Stage.ARENA_SIZE / 2.0 - p) / 400.0
	for enemy in stage.enemies:
		direction += _away(p, enemy.position, 220.0)
	for projectile in stage.enemy_projectiles:
		direction += _away(p, projectile.position, 90.0)
	return direction.limit_length(1.0)


func _away(from: Vector2, threat: Vector2, reach: float) -> Vector2:
	var offset := from - threat
	var distance := maxf(offset.length(), 1.0)
	return offset / distance * maxf(0.0, reach / distance - 1.0)
