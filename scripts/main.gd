extends Node2D

const BACKGROUND := Color("#101b16")
const FIELD := Color("#246b43")
const LINE := Color("#e8f2e9")

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport), BACKGROUND, true)

	var margin := Vector2(90, 55)
	var field_rect := Rect2(margin, viewport - margin * 2.0)
	draw_rect(field_rect, FIELD, true)
	draw_rect(field_rect, LINE, false, 3.0)

	var center := field_rect.get_center()
	draw_line(Vector2(center.x, field_rect.position.y), Vector2(center.x, field_rect.end.y), LINE, 2.0)
	draw_arc(center, 75.0, 0.0, TAU, 64, LINE, 2.0)
	draw_rect(
		Rect2(Vector2(field_rect.position.x, center.y - 115), Vector2(115, 230)),
		LINE,
		false,
		2.0
	)
	draw_rect(
		Rect2(Vector2(field_rect.end.x - 115, center.y - 115), Vector2(115, 230)),
		LINE,
		false,
		2.0
	)

	var title := ThemeDB.fallback_font
	if title:
		draw_string(title, Vector2(100, 38), "FUTRACA - PROTOTIPO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, LINE)
