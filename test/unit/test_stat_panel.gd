extends GutTest

var panel: StatPanel


func before_each():
	panel = add_child_autofree(StatPanel.new())
	watch_signals(panel)


func test_行にカーソルを合わせるとそのステータスを知らせる():
	for control in panel.row_controls("attack"):
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_STOP, "アイコンや文字の上でもホバーを拾う")

	panel.row_controls("attack")[1].mouse_entered.emit()

	assert_signal_emitted_with_parameters(panel, "stat_hovered", ["attack"])


func test_行から外れると空のステータスを知らせる():
	panel.row_controls("defense")[2].mouse_entered.emit()

	panel.row_controls("defense")[2].mouse_exited.emit()

	assert_signal_emitted_with_parameters(panel, "stat_hovered", [""])
