extends Node2D

const BACKGROUND := Color("#101b16")
const FIELD := Color("#246b43")
const LINE := Color("#e8f2e9")
const BLUE := Color("#2d8cff")
const RED := Color("#ef5350")
const BALL_COLOR := Color("#ffffff")
const PLAYER_SPEED := 250.0
const AI_SPEED := 155.0
const BALL_FRICTION := 185.0
const KICK_SPEED := 470.0
const PLAYER_RADIUS := 15.0
const BALL_RADIUS := 7.0
const GOAL_HALF_WIDTH := 48.0

var field_rect := Rect2(Vector2(90.0, 55.0), Vector2(1100.0, 610.0))
var player_position := Vector2(570.0, 360.0)
var ball_position := Vector2(620.0, 360.0)
var ball_velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var blue_score := 0
var red_score := 0
var blue_team: Array[Vector2] = [
	Vector2(390, 220), Vector2(390, 500), Vector2(500, 170), Vector2(500, 550)
]
var red_team: Array[Vector2] = [
	Vector2(820, 220), Vector2(820, 500), Vector2(720, 170), Vector2(720, 550)
]
var match_message := "INICIO DE JOGO"

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	_update_user_player(delta)
	_update_teammates(delta)
	_update_opponents(delta)
	_update_ball(delta)
	_check_goal()
	queue_redraw()

func _update_user_player(delta: float) -> void:
	var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if movement.length_squared() > 0.001:
		facing = movement.normalized()
		player_position += movement * PLAYER_SPEED * delta
	player_position = _clamp_player(player_position)

	if Input.is_action_just_pressed("ui_accept") and player_position.distance_to(ball_position) < 48.0:
		ball_velocity = facing * KICK_SPEED
		match_message = "CHUTE!"

func _update_teammates(delta: float) -> void:
	var blue_targets: Array[Vector2] = [
		Vector2(390, 220), Vector2(390, 500), Vector2(500, 170), Vector2(500, 550)
	]
	for i in range(blue_team.size()):
		var target: Vector2 = blue_targets[i]
		if ball_position.x > 430.0:
			target.x += 55.0
		if ball_position.y < 300.0:
			target.y += 25.0
		elif ball_position.y > 420.0:
			target.y -= 25.0
		blue_team[i] = blue_team[i].move_toward(target, AI_SPEED * delta)
		blue_team[i] = _clamp_player(blue_team[i])

func _update_opponents(delta: float) -> void:
	var nearest_index := 0
	var nearest_distance := INF
	for i in range(red_team.size()):
		var distance := red_team[i].distance_to(ball_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i

	for i in range(red_team.size()):
		var target: Vector2
		if i == nearest_index:
			target = ball_position
		else:
			target = Vector2(850.0, 190.0 + float(i) * 115.0)
			if ball_position.x > 760.0:
				target.x -= 70.0
		red_team[i] = red_team[i].move_toward(target, (AI_SPEED if i == nearest_index else AI_SPEED * 0.55) * delta)
		red_team[i] = _clamp_player(red_team[i])

		if red_team[i].distance_to(ball_position) < 27.0 and ball_velocity.length() < 300.0:
			var direction := Vector2.LEFT + Vector2(randf_range(-0.18, 0.18), randf_range(-0.25, 0.25))
			ball_velocity = direction.normalized() * KICK_SPEED * 0.8
			match_message = "O ADVERSARIO CHUTOU!"

func _update_ball(delta: float) -> void:
	ball_position += ball_velocity * delta
	ball_velocity = ball_velocity.move_toward(Vector2.ZERO, BALL_FRICTION * delta)

	var top := field_rect.position.y + BALL_RADIUS
	var bottom := field_rect.end.y - BALL_RADIUS
	if ball_position.y < top or ball_position.y > bottom:
		ball_velocity.y *= -0.72
	ball_position.y = clampf(ball_position.y, top, bottom)

	var left := field_rect.position.x + BALL_RADIUS
	var right := field_rect.end.x - BALL_RADIUS
	if ball_position.x < left and absf(ball_position.y - field_rect.get_center().y) > GOAL_HALF_WIDTH:
		ball_velocity.x *= -0.72
		ball_position.x = left
	elif ball_position.x > right and absf(ball_position.y - field_rect.get_center().y) > GOAL_HALF_WIDTH:
		ball_velocity.x *= -0.72
		ball_position.x = right

func _check_goal() -> void:
	var center_y := field_rect.get_center().y
	if ball_position.x < field_rect.position.x - 8.0 and absf(ball_position.y - center_y) <= GOAL_HALF_WIDTH:
		red_score += 1
		_reset_after_goal("GOL DO ADVERSARIO!")
	elif ball_position.x > field_rect.end.x + 8.0 and absf(ball_position.y - center_y) <= GOAL_HALF_WIDTH:
		blue_score += 1
		_reset_after_goal("GOL DO SEU TIME!")

func _reset_after_goal(message: String) -> void:
	match_message = message
	ball_position = field_rect.get_center()
	ball_velocity = Vector2.ZERO
	player_position = Vector2(570.0, 360.0)
	facing = Vector2.RIGHT

func _clamp_player(position: Vector2) -> Vector2:
	return Vector2(
		clampf(position.x, field_rect.position.x + PLAYER_RADIUS, field_rect.end.x - PLAYER_RADIUS),
		clampf(position.y, field_rect.position.y + PLAYER_RADIUS, field_rect.end.y - PLAYER_RADIUS)
	)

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

	# Goals are drawn outside the touchlines.
	draw_rect(Rect2(Vector2(field_rect.position.x - 12.0, center.y - GOAL_HALF_WIDTH), Vector2(12.0, GOAL_HALF_WIDTH * 2.0)), Color("#f4f4f4"), false, 3.0)
	draw_rect(Rect2(Vector2(field_rect.end.x, center.y - GOAL_HALF_WIDTH), Vector2(12.0, GOAL_HALF_WIDTH * 2.0)), Color("#f4f4f4"), false, 3.0)

	for teammate in blue_team:
		_draw_player(teammate, BLUE)
	for opponent in red_team:
		_draw_player(opponent, RED)
	_draw_player(player_position, BLUE, true)

	draw_circle(ball_position, BALL_RADIUS + 2.0, Color("#172018"))
	draw_circle(ball_position, BALL_RADIUS, BALL_COLOR)

	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(90.0, 35.0), "FUTRACA  |  AZUL %d x %d VERMELHO" % [blue_score, red_score], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, LINE)
		draw_string(font, Vector2(90.0, 695.0), "Mover: WASD / SETAS / ANALOGICO     Chutar: ESPACO / A", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LINE)
		draw_string(font, Vector2(900.0, 35.0), match_message, HORIZONTAL_ALIGNMENT_RIGHT, 280, 16, LINE)

func _draw_player(position: Vector2, color: Color, is_user: bool = false) -> void:
	if is_user:
		draw_circle(position, PLAYER_RADIUS + 4.0, Color("#ffffff"))
	draw_circle(position, PLAYER_RADIUS, color)
	if is_user:
		draw_line(position, position + facing * 23.0, Color("#ffffff"), 3.0)
