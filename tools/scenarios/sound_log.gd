extends RefCounted
## 効果音の確認用。ステージを SECONDS 秒（既定 15）遊ばせて鳴った効果音の回数を出し、
## 続けてステージの合間の画面で GO ボタンを押したときに鳴る音を出す（ヘッドレスで動く）。


func run(scene: Node) -> void:
	scene._start_stage()
	var sound: SoundPlayer = scene._sound
	var counts := {}
	var seen := {}
	var seconds := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 15.0
	var frames := roundi(seconds * Engine.physics_ticks_per_second)
	for i in frames:
		await scene.get_tree().physics_frame
		_collect(sound, counts, seen)
	print("[scenario] ステージ %.0f 秒で鳴った音: %s" % [seconds, counts])

	counts.clear()
	scene._show_intermission()
	scene._start_button.pressed.emit()
	await scene.get_tree().process_frame
	_collect(sound, counts, seen)
	print("[scenario] GO ボタンで鳴った音: %s" % counts)


## 鳴り始めた音を数える。再生器ごとの再生位置が戻ったら新しく鳴ったとみなす
func _collect(sound: SoundPlayer, counts: Dictionary, seen: Dictionary) -> void:
	for voice in sound.get_children():
		if not (voice is AudioStreamPlayer) or voice.stream == null:
			continue
		var key := [voice.get_instance_id(), voice.stream.get_instance_id(), sound._busy_until[sound._voices.find(voice)]]
		if seen.has(key):
			continue
		seen[key] = true
		var name: String = sound._streams.find_key(voice.stream)
		counts[name] = counts.get(name, 0) + 1
