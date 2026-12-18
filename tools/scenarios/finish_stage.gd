extends RefCounted
## 環境変数 STAGE（既定 10）のステージをクリアした直後の状態を作り、ステージの合間の画面に移ったあとの様子を出力する。
## ランの完走（最後のステージのクリア）や、途中のステージのクリアの確認に使う。


func run(scene: Node) -> void:
	var number := int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else StageRoute.LENGTH
	scene._stage_number = number
	var stage := Stage.new([], 1, number)
	stage.state = Stage.State.CLEARED
	stage.exp = 5
	await scene._on_stage_finished(stage)
	print("[scenario] ステージ %d をクリアした後: 次のステージ=%d ルートの今=%d ボタン=%s" % [
		number, scene._stage_number, scene._route_bar.current, scene._start_button.text])
	print("[scenario] メッセージ: %s" % scene._message_label.text.replace("\n", " / "))
