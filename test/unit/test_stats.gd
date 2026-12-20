extends GutTest


func test_効果を表示用の文字列にする():
	assert_eq(Stats.describe([{"type": "flat", "stat": "attack", "value": 3}]), "攻撃力 +3")


func test_複数の効果は改行でつなぐ():
	assert_eq(Stats.describe([{"type": "flat", "stat": "hp", "value": 20}, {"type": "flat", "stat": "speed", "value": 1}]), "HP +20\n素早さ +1")


func test_flatは基礎値に足される():
	var stats := Stats.calculate([
		{"type": "flat", "stat": "attack", "value": 3},
		{"type": "flat", "stat": "attack", "value": 2},
	])

	assert_almost_eq(stats["attack"], Stats.BASE["attack"] + 5.0, 0.001)
	assert_almost_eq(stats["hp"], float(Stats.BASE["hp"]), 0.001)


func test_increasedは同じステータス同士で足し合わせてから掛ける():
	# 基礎10 × (1 + 0.1 + 0.2) = 13
	var stats := Stats.calculate([
		{"type": "increased", "stat": "attack", "value": 10},
		{"type": "increased", "stat": "attack", "value": 20},
	])

	assert_almost_eq(stats["attack"], 13.0, 0.001)


func test_moreは1つずつ掛け合わせる():
	# 基礎10 × 1.5 × 1.5 = 22.5
	var stats := Stats.calculate([
		{"type": "more", "stat": "attack", "value": 50},
		{"type": "more", "stat": "attack", "value": 50},
	])

	assert_almost_eq(stats["attack"], 22.5, 0.001)


func test_マイナスのmoreは値を減らす():
	# 基礎10 × 0.7 = 7
	var stats := Stats.calculate([{"type": "more", "stat": "attack", "value": -30}])

	assert_almost_eq(stats["attack"], 7.0, 0.001)


func test_基礎とflatの合計にincreasedとmoreを順に掛ける():
	# (10 + 10) × (1 + 0.5) × 2 = 60
	var stats := Stats.calculate([
		{"type": "more", "stat": "attack", "value": 100},
		{"type": "increased", "stat": "attack", "value": 50},
		{"type": "flat", "stat": "attack", "value": 10},
	])

	assert_almost_eq(stats["attack"], 60.0, 0.001)


func test_increasedは百分率で表示する():
	assert_eq(Stats.describe([{"type": "increased", "stat": "attack", "value": 10}]), "攻撃力 +10%")


func test_moreは倍率で表示する():
	assert_eq(Stats.describe([{"type": "more", "stat": "attack", "value": 30}]), "攻撃力 ×1.3")
	assert_eq(Stats.describe([{"type": "more", "stat": "speed", "value": -25}]), "素早さ ×0.75")


func test_クリティカル率とクリティカルダメージを持つ():
	assert_has(Stats.NAMES, "crit_chance")
	assert_has(Stats.NAMES, "crit_damage")


func test_移動速度と射程を持ち基礎値は200と300():
	var stats := Stats.calculate([])

	assert_eq(stats.get("move_speed"), 200.0)
	assert_eq(stats.get("range"), 300.0)


func test_回避率と毎分のHP回復とEXP獲得量を持ち基礎値は0と0と100():
	var stats := Stats.calculate([])

	assert_eq(stats.get("dodge"), 0.0)
	assert_eq(stats.get("hp_regen"), 0.0)
	assert_eq(stats.get("exp_gain"), 100.0)


func test_移動速度と射程の効果を表示する():
	assert_eq(Stats.describe([{"type": "increased", "stat": "move_speed", "value": 10}]), "移動速度 +10%")
	assert_eq(Stats.describe([{"type": "flat", "stat": "range", "value": 50}]), "射程 +50")


func test_回避率と毎分のHP回復とEXP獲得量の効果を表示する():
	assert_eq(Stats.describe([{"type": "flat", "stat": "dodge", "value": 3}]), "回避率 +3%")
	assert_eq(Stats.describe([{"type": "flat", "stat": "hp_regen", "value": 10}]), "毎分のHP回復 +10")
	assert_eq(Stats.describe([{"type": "increased", "stat": "exp_gain", "value": 10}]), "EXP獲得量 +10%")


func test_投射物の数と貫通を持ち基礎値は1と0():
	var stats := Stats.calculate([])

	assert_eq(stats.get("projectile_count"), 1.0)
	assert_eq(stats.get("pierce"), 0.0)


func test_投射物の数と貫通は小数点以下も残す():
	var stats := Stats.calculate([
		{"type": "increased", "stat": "projectile_count", "value": 80},
		{"type": "flat", "stat": "pierce", "value": 1},
		{"type": "more", "stat": "pierce", "value": 50},
	])

	assert_almost_eq(stats["projectile_count"], 1.8, 0.001)
	assert_almost_eq(stats["pierce"], 1.5, 0.001)


func test_回避率は計算の時点で上限60に収まる():
	var stats := Stats.calculate([{"type": "flat", "stat": "dodge", "value": 80}])

	assert_eq(stats["dodge"], 60.0)


func test_ステータスの値を表示用の文字列にする():
	assert_eq(Stats.format_value("hp", 100.4), "100")
	assert_eq(Stats.format_value("dodge", 5.0), "5%")


func test_上限に達したステータスは上限と付けて表示する():
	assert_eq(Stats.format_value("dodge", 60.0), "60%（上限）")


func test_条件付き効果は状況が条件を満たすときだけ計算に含まれる():
	var effects := [{"type": "increased", "stat": "attack", "value": 50, "condition": "enemy_blinded"}]

	assert_almost_eq(Stats.calculate(effects, {"enemy_blinded": true})["attack"], 15.0, 0.001)
	assert_almost_eq(Stats.calculate(effects, {"enemy_blinded": false})["attack"], 10.0, 0.001)


func test_状況を渡さなければ条件付き効果は含まれない():
	var effects := [{"type": "more", "stat": "attack", "value": 50, "condition": "low_hp"}]

	assert_almost_eq(Stats.calculate(effects)["attack"], 10.0, 0.001)


func test_on_hitはステータスの計算に影響しない():
	var stats := Stats.calculate([{"type": "on_hit", "chance": 20, "apply": "blind"}])

	assert_eq(stats, Stats.calculate([]))


func test_条件付き効果は条件を先頭に付けて表示する():
	var effect := {"type": "increased", "stat": "crit_chance", "value": 25, "condition": "enemy_blinded"}

	assert_eq(Stats.describe([effect]), "敵が盲目のとき クリティカル率 +25%")


func test_on_hitは発動率と付与する状態異常を表示する():
	assert_eq(Stats.describe([{"type": "on_hit", "chance": 20, "apply": "poison"}]), "攻撃時 20%で毒を付与")


func test_百分率のステータスのflatは数値にパーセントを付けて表示する():
	assert_eq(Stats.describe([{"type": "flat", "stat": "crit_chance", "value": 20}]), "クリティカル率 +20%")


func test_overrideはほかの効果に関係なくステータスをその値にする():
	var stats := Stats.calculate([
		{"type": "flat", "stat": "crit_chance", "value": 20},
		{"type": "more", "stat": "crit_chance", "value": 100},
		{"type": "override", "stat": "crit_chance", "value": 0},
	])

	assert_almost_eq(stats["crit_chance"], 0.0, 0.001)
	assert_almost_eq(stats["attack"], float(Stats.BASE["attack"]), 0.001)


func test_convertはfromの値のratio割合をtoに足しfromを0にする():
	# 回避率 0+10 = 10 → 防御力に 10 × 200% = 20 を足す → 10 + 20 = 30
	var stats := Stats.calculate([
		{"type": "flat", "stat": "dodge", "value": 10},
		{"type": "convert", "from": "dodge", "to": "defense", "ratio": 200},
	])

	assert_almost_eq(stats["dodge"], 0.0, 0.001)
	assert_almost_eq(stats["defense"], 30.0, 0.001)


func test_convertはfromの上限を掛ける前の値を使う():
	# 回避率 100 は上限60を超えるが、変換では100のまま使う
	var stats := Stats.calculate([
		{"type": "flat", "stat": "dodge", "value": 100},
		{"type": "convert", "from": "dodge", "to": "defense", "ratio": 100},
	])

	assert_almost_eq(stats["defense"], 110.0, 0.001)


func test_変換で足された値にもtoのincreasedとmoreが掛かる():
	# (10 + 10) × 1.5 × 2 = 60
	var stats := Stats.calculate([
		{"type": "flat", "stat": "dodge", "value": 10},
		{"type": "convert", "from": "dodge", "to": "defense", "ratio": 100},
		{"type": "increased", "stat": "defense", "value": 50},
		{"type": "more", "stat": "defense", "value": 100},
	])

	assert_almost_eq(stats["defense"], 60.0, 0.001)


func test_overrideを常にその値として表示する():
	assert_eq(Stats.describe([{"type": "override", "stat": "crit_chance", "value": 0}]), "クリティカル率は常に0%")


func test_convertを変換先と1あたりの量で表示する():
	var effect := {"type": "convert", "from": "dodge", "to": "defense", "ratio": 200}

	assert_eq(Stats.describe([effect]), "回避率を防御力に変換する（1%につき防御力 +2）")


func test_すべてのステータスにアイコンがある():
	for stat in Stats.NAMES:
		assert_true(ResourceLoader.exists(Stats.icon_path(stat)), "%s のアイコン %s がない" % [stat, Stats.icon_path(stat)])


func test_ステータスの値を基礎値と比べる():
	assert_eq(Stats.compare_to_base("attack", 12.0), 1)
	assert_eq(Stats.compare_to_base("attack", 10.0), 0)
	assert_eq(Stats.compare_to_base("attack", 8.0), -1)
	# 表示は整数に丸めるので、丸めて同じなら同じとみなす
	assert_eq(Stats.compare_to_base("attack", 10.2), 0)


func test_ステータスの内訳は基礎値と出どころごとの効果を並べる():
	var sources := [
		{"label": "スキルツリー", "effects": [{"type": "flat", "stat": "attack", "value": 3}]},
		{"label": "散弾", "effects": [{"type": "more", "stat": "attack", "value": -30},
			{"type": "flat", "stat": "range", "value": 50}]},
		{"label": "スキルツリー", "effects": [{"type": "flat", "stat": "attack", "value": 2},
			{"type": "increased", "stat": "attack", "value": 10}]},
		{"label": "革の鎧", "effects": [{"type": "flat", "stat": "defense", "value": 8}]},
	]

	# 同じ名前の出どころ（名前のない小ノード）はまとめ、そのステータスに効かない出どころは出さない
	assert_eq(Stats.breakdown("attack", sources), [
		"基礎 10",
		"スキルツリー　+5、+10%",
		"散弾　×0.7",
	])


func test_ステータスの内訳には変換と上書きと条件付きの効果も出す():
	var sources := [
		{"label": "鉄壁", "effects": [{"type": "convert", "from": "dodge", "to": "defense", "ratio": 100}]},
		{"label": "毒手", "effects": [{"type": "increased", "stat": "defense", "value": 20, "condition": "enemy_poisoned"}]},
		{"label": "不動", "effects": [{"type": "override", "stat": "dodge", "value": 0}]},
		{"label": "呪い", "effects": [{"type": "increased", "stat": "dodge", "value": -10}]},
	]

	assert_eq(Stats.breakdown("defense", sources), [
		"基礎 10",
		"鉄壁　回避率から変換（1%につき +1）",
		"毒手　敵が毒のとき +20%",
	])
	assert_eq(Stats.breakdown("dodge", sources), [
		"基礎 0%",
		"鉄壁　防御力に変換されて0になる",
		"不動　常に0%",
		"呪い　-10%",
	])


func test_内訳でも百分率のステータスのflatは数値にパーセントを付けて表示する():
	var sources := [{"label": "鋭い目", "effects": [{"type": "flat", "stat": "crit_chance", "value": 3}]}]

	assert_eq(Stats.breakdown("crit_chance", sources), ["基礎 5%", "鋭い目　+3%"])


func test_効果を名前と値に分けて出せる():
	for expected in [
		["攻撃力", "+10%", {"type": "increased", "stat": "attack", "value": 10.0}],
		["HP", "+3", {"type": "flat", "stat": "hp", "value": 3.0}],
		["クリティカル率", "+5%", {"type": "flat", "stat": "crit_chance", "value": 5.0}],
		["投射物の数", "+0.17", {"type": "flat", "stat": "projectile_count", "value": 0.17}],
		["毒の確率", "+5%", {"type": "on_hit", "apply": "poison", "chance": 5.0}],
	]:
		assert_eq(Stats.effect_name(expected[2]), expected[0])
		assert_eq(Stats.effect_value(expected[2]), expected[1])
