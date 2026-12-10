extends Node2D

const BACKGROUND := Color("#101b16")
const FIELD := Color("#246b43")
const LINE := Color("#e8f2e9")
const PLAYER_COLOR := Color("#2d8cff")
const BALL_COLOR := Color("#ffffff")

const PLAYER_SPEED := 250.0
const BALL_FRICTION := 260.0
const KICK_SPEED := 520.0
const PLAYER_RADIUS := 17.0
const BALL_RADIUS := 8.0

var player_position := Vector2(600.0, 360.0)
var ball_position := Vector2(650.0, 360.0)
var ball_velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var field_rect := Rect2(Vector2(90.0, 55.0), Vector2(1100.0, 610.0))

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if movement.length_squared() > 0.001:
		facing = movement.normalized()
		player_position += movement * PLAYER_SPEED * delta

	player_position.x = clampf(player_position.x, field_rect.position.x + PLAYER_RADIUS, field_rect.end.x - PLAYER_RADIUS)
	player_position.y = clampf(player_position.y, field_rect.position.y + PLAYER_RADIUS, field_rect.end.y - PLAYER_RADIUS)

	if Input.is_action_just_pressed("ui_accept") and player_position.distance_to(ball_position) < 52.0:
		var kick_direction := facing
		if kick_direction.length_squared() < 0.001:
			kick_direction = Vector2.RIGHT
		ball_velocity = kick_direction.normalized() * KICK_SPEED

	ball_position += ball_velocity * delta
	ball_velocity = ball_velocity.move_toward(Vector2.ZERO, BALL_FRICTION * delta)

	if ball_position.x < field_rect.position.x + BALL_RADIUS or ball_position.x > field_rect.end.x - BALL_RADIUS:
		ball_velocity.x *= -0.65
	ball_position.x = clampf(ball_position.x, field_rect.position.x + BALL_RADIUS, field_rect.end.x - BALL_RADIUS)
	if ball_position.y < field_rect.position.y + BALL_RADIUS or ball_position.y > field_rect.end.y - BALL_RADIUS:
		ball_velocity.y *= -0.65
	ball_position.y = clampf(ball_position.y, field_rect.position.y + BALL_RADIUS, field_rect.end.y - BALL_RADIUS)

	queue_redraw()

func _draw() -> void:
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport), BACKGROUND, true)
	draw_rect(field_rect, FIELD, true)
	draw_rect(field_rect, LINE, false, 3.0)

	var center := field_rect.get_center()
	draw_line(Vector2(center.x, field_rect.position.y), Vector2(center.x, field_rect.end.y), LINE, 2.0)
	draw_arc(center, 75.0, 0.0, TAU, 64, LINE, 2.0)
	draw_circle(center, 4.0, LINE)

	draw_rect(Rect2(Vector2(field_rect.position.x, center.y - 115.0), Vector2(115.0, 230.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.end.x - 115.0, center.y - 115.0), Vector2(115.0, 230.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.position.x, center.y - 55.0), Vector2(35.0, 110.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.end.x - 35.0, center.y - 55.0), Vector2(35.0, 110.0)), LINE, false, 2.0)

	draw_circle(player_position, PLAYER_RADIUS + 3.0, Color("#ffffff"))
	draw_circle(player_position, PLAYER_RADIUS, PLAYER_COLOR)
	draw_line(player_position, player_position + facing * 25.0, Color("#ffffff"), 3.0)

	draw_circle(ball_position, BALL_RADIUS + 2.0, Color("#172018"))
	draw_circle(ball_position, BALL_RADIUS, BALL_COLOR)

	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(90.0, 35.0), "FUTRACA - PRIMEIRO TESTE JOGAVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, LINE)
		draw_string(font, Vector2(90.0, 695.0), "Mover: WASD / SETAS / ANALOGICO ESQUERDO     Chutar: ESPACO / A (CONTROLE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LINE)
