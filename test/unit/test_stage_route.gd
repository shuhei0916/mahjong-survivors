extends GutTest


func test_ルートは10ステージ():
	assert_eq(StageRoute.LENGTH, 10)
	assert_eq(StageRoute.entries(1).size(), 10)
	assert_eq(StageRoute.entries(1).map(func(e): return e["number"]), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])


func test_今のステージより前はクリア済みで今のステージは今で後はこれから():
	var states := StageRoute.entries(3).map(func(e): return e["state"])

	assert_eq(states.slice(0, 4), ["cleared", "cleared", "current", "upcoming"])
	assert_eq(states[-1], "upcoming")


func test_最後のステージには最後の印が付く():
	var finals := StageRoute.entries(1).map(func(e): return e["final"])

	assert_eq(finals.count(true), 1)
	assert_true(finals[-1])


func test_10ステージ目は最後のステージ():
	assert_true(StageRoute.is_last(10))
	assert_false(StageRoute.is_last(9))
	assert_false(StageRoute.is_last(1))
