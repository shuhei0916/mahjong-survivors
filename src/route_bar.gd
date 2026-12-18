class_name RouteBar
extends Control
## 画面上部に、ラン（StageRoute）のウェーブのアイコンを並べて描く。guildrun のルート表示に倣う。
## 戦闘は交差した剣、最後のウェーブは王冠で表し、今のウェーブは色を変えて上に ▼ を付ける。
## time_left が0以上なら、パネルの下に残り時間を大きな数字で出す（ウェーブ画面用）。

const PANEL_HEIGHT := 44.0
const ICON_SPACING := 46.0
const ICON_SIZE := 10.0
## 左端に「3 / 10」を書く分の幅
const LABEL_WIDTH := 64.0
const TIMER_FONT_SIZE := 44
const COLOR_PANEL := Color("14151a")
const COLOR_BORDER := Color("8a7a4a")
const COLOR_CLEARED := Color("4a4e59")
const COLOR_CURRENT := Color("8fd694")
const COLOR_UPCOMING := Color("a3a7b3")
const COLOR_TEXT := Color("e8e2cf")

## 今のウェーブの番号
var current := 1:
	set(value):
		current = value
		queue_redraw()
## 残り時間（秒）。負ならタイマーを出さない
var time_left := -1.0:
	set(value):
		time_left = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = PANEL_HEIGHT + 12.0


func _draw() -> void:
	var entries := StageRoute.entries(current)
	var icons_width := ICON_SPACING * (entries.size() - 1)
	var width := LABEL_WIDTH + icons_width + 48.0
	var left := (size.x - width) / 2.0
	_draw_panel(left, width)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(left + 24.0, PANEL_HEIGHT / 2.0 + 7.0), "%d / %d" % [mini(current, StageRoute.LENGTH), StageRoute.LENGTH],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)

	var first_x := left + 24.0 + LABEL_WIDTH
	var y := PANEL_HEIGHT / 2.0 + 2.0
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var center := Vector2(first_x + ICON_SPACING * i, y)
		var color: Color = {"cleared": COLOR_CLEARED, "current": COLOR_CURRENT, "upcoming": COLOR_UPCOMING}[entry["state"]]
		if entry["final"]:
			_draw_crown(center, color)
		else:
			_draw_swords(center, color)
		if entry["state"] == "current":
			var tip := center + Vector2(0, -ICON_SIZE - 4.0)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, -6), tip + Vector2(5, -6)]), COLOR_CURRENT)
		if i < entries.size() - 1:
			draw_circle(center + Vector2(ICON_SPACING / 2.0, 0), 1.5, COLOR_CLEARED)

	if time_left >= 0.0:
		_draw_timer(font)


## 上辺が画面の端に付いた台形のパネル。
func _draw_panel(left: float, width: float) -> void:
	var slant := 28.0
	var points := PackedVector2Array([
		Vector2(left - slant, 0), Vector2(left + width + slant, 0),
		Vector2(left + width, PANEL_HEIGHT), Vector2(left, PANEL_HEIGHT)])
	draw_colored_polygon(points, COLOR_PANEL)
	draw_polyline(PackedVector2Array([points[0], points[3], points[2], points[1]]), COLOR_BORDER, 2.0)


func _draw_swords(center: Vector2, color: Color) -> void:
	var s := ICON_SIZE
	for direction in [Vector2(1, 1), Vector2(-1, 1)]:
		var blade_tip: Vector2 = center - direction * s
		var hilt: Vector2 = center + direction * s * 0.7
		draw_line(blade_tip, hilt, color, 2.5)
		# 鍔（つば）
		var guard := Vector2(-direction.y, direction.x) * s * 0.35
		var guard_center: Vector2 = center + direction * s * 0.45
		draw_line(guard_center - guard, guard_center + guard, color, 2.0)


func _draw_crown(center: Vector2, color: Color) -> void:
	var s := ICON_SIZE * 1.2
	var points := PackedVector2Array([
		center + Vector2(-s, s * 0.7), center + Vector2(-s, -s * 0.5), center + Vector2(-s * 0.5, 0),
		center + Vector2(0, -s * 0.8), center + Vector2(s * 0.5, 0), center + Vector2(s, -s * 0.5),
		center + Vector2(s, s * 0.7)])
	draw_colored_polygon(points, color)


## パネルの下の中央に、残り時間を大きな数字で出す（Brotato の戦闘画面に倣う）。
func _draw_timer(font: Font) -> void:
	var text := str(ceili(time_left))
	var position := Vector2(0, PANEL_HEIGHT + TIMER_FONT_SIZE)
	draw_string_outline(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, TIMER_FONT_SIZE, 8, COLOR_PANEL)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, TIMER_FONT_SIZE, Color.WHITE)
