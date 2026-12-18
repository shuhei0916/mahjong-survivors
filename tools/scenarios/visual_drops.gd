extends RefCounted
## 見た目確認用。プレイヤーの周りに34種類の牌を落とす。


func run(scene: Node) -> void:
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	stage.spawning = false
	for tile in Tile.KINDS:
		var offset := Vector2((tile % 9 - 4) * 70.0, (tile / 9 - 1.5) * 110.0)
		stage.drops.append(StageDrop.new(stage.player_position + offset, tile))
