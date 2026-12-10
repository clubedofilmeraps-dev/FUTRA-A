extends Node2D

const BACKGROUND := Color("#101b16")
const FIELD := Color("#246b43")
const LINE := Color("#e8f2e9")
const BLUE := Color("#2d8cff")
const RED := Color("#ef5350")
const BALL_COLOR := Color("#ffffff")
const PLAYER_SPEED := 250.0
const AI_SPEED := 155.0
const KEEPER_SPEED := 115.0
const BALL_FRICTION := 185.0
const KICK_SPEED := 470.0
const PASS_SPEED := 330.0
const PLAYER_RADIUS := 15.0
const BALL_RADIUS := 7.0
const GOAL_HALF_WIDTH := 48.0
const MATCH_LENGTH := 180.0

var field_rect := Rect2(Vector2(90.0, 55.0), Vector2(1100.0, 610.0))
var player_position := Vector2(570.0, 360.0)
var ball_position := Vector2(620.0, 360.0)
var ball_velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var blue_score := 0
var red_score := 0
var match_time := 0.0
var match_finished := false
var blue_team: Array[Vector2] = [Vector2(300,360),Vector2(390,170),Vector2(390,285),Vector2(390,435),Vector2(390,550),Vector2(535,190),Vector2(535,360),Vector2(535,530),Vector2(465,360)]
var red_team: Array[Vector2] = [Vector2(880,360),Vector2(790,170),Vector2(790,285),Vector2(790,435),Vector2(790,550),Vector2(645,190),Vector2(645,360),Vector2(645,530),Vector2(715,285),Vector2(715,435)]
var blue_keeper := Vector2(115.0, 360.0)
var red_keeper := Vector2(1165.0, 360.0)
var match_message := "APITO INICIAL"

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if not match_finished:
		match_time += delta
		if match_time >= MATCH_LENGTH:
			match_finished = true
			match_message = "FIM DE JOGO"
		else:
			_update_user_player(delta)
			_update_teammates(delta)
			_update_opponents(delta)
			_update_goalkeepers(delta)
			_update_ball(delta)
			_check_goal()
	queue_redraw()

func _update_user_player(delta: float) -> void:
	var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if movement.length_squared() > 0.001:
		facing = movement.normalized()
		player_position += movement * PLAYER_SPEED * delta
	player_position = _clamp_player(player_position)

	var controller := Input.get_connected_joypads().size() > 0
	var shoot_pressed := Input.is_action_just_pressed("ui_accept") or (controller and Input.is_joy_button_pressed(Input.get_connected_joypads()[0], JOY_BUTTON_A))
	var pass_pressed := Input.is_key_pressed(KEY_X) or (controller and Input.is_joy_button_pressed(Input.get_connected_joypads()[0], JOY_BUTTON_X))
	var tackle_pressed := Input.is_key_pressed(KEY_C) or (controller and Input.is_joy_button_pressed(Input.get_connected_joypads()[0], JOY_BUTTON_B))

	if shoot_pressed and player_position.distance_to(ball_position) < 48.0:
		ball_velocity = facing * KICK_SPEED
		match_message = "CHUTE!"
	elif pass_pressed and player_position.distance_to(ball_position) < 48.0:
		_pass_to_teammate()
	elif tackle_pressed:
		_try_tackle()

func _pass_to_teammate() -> void:
	var target := Vector2(800.0, player_position.y)
	var best_distance := INF
	for teammate in blue_team:
		var distance := player_position.distance_to(teammate)
		if distance > 35.0 and distance < best_distance:
			best_distance = distance
			target = teammate
	var direction := (target - ball_position).normalized()
	if direction.length_squared() < 0.001:
		direction = facing
	ball_velocity = direction * PASS_SPEED
	match_message = "PASSE!"

func _try_tackle() -> void:
	for i in range(red_team.size()):
		if player_position.distance_to(red_team[i]) < 42.0:
			var direction := (player_position - red_team[i]).normalized()
			ball_position = player_position + direction * 22.0
			ball_velocity = direction * 170.0
			match_message = "DESARME!"
			return

func _update_teammates(delta: float) -> void:
	var bases: Array[Vector2] = [Vector2(300,360),Vector2(390,170),Vector2(390,285),Vector2(390,435),Vector2(390,550),Vector2(535,190),Vector2(535,360),Vector2(535,530),Vector2(465,360)]
	for i in range(blue_team.size()):
		var target: Vector2 = bases[i]
		if ball_position.x > 430.0:
			target.x += 55.0
		if ball_position.y < 300.0:
			target.y += 25.0
		elif ball_position.y > 420.0:
			target.y -= 25.0
		blue_team[i] = _clamp_player(blue_team[i].move_toward(target, AI_SPEED * delta))

func _update_opponents(delta: float) -> void:
	var nearest_index := 0
	var nearest_distance := INF
	for i in range(red_team.size()):
		var distance := red_team[i].distance_to(ball_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	for i in range(red_team.size()):
		var red_bases: Array[Vector2] = [Vector2(880,360),Vector2(790,170),Vector2(790,285),Vector2(790,435),Vector2(790,550),Vector2(645,190),Vector2(645,360),Vector2(645,530),Vector2(715,285),Vector2(715,435)]
		var target: Vector2 = ball_position if i == nearest_index else red_bases[i]
		if i != nearest_index and ball_position.x > 760.0:
			target.x -= 70.0
		red_team[i] = _clamp_player(red_team[i].move_toward(target, (AI_SPEED if i == nearest_index else AI_SPEED * 0.55) * delta))
		if red_team[i].distance_to(ball_position) < 27.0 and ball_velocity.length() < 300.0:
			var direction := Vector2.LEFT + Vector2(randf_range(-0.18, 0.18), randf_range(-0.25, 0.25))
			ball_velocity = direction.normalized() * KICK_SPEED * 0.8
			match_message = "ADVERSARIO COM A BOLA"

func _update_goalkeepers(delta: float) -> void:
	var center_y := field_rect.get_center().y
	var blue_target_y := clampf(ball_position.y, center_y - 42.0, center_y + 42.0)
	var red_target_y := clampf(ball_position.y, center_y - 42.0, center_y + 42.0)
	blue_keeper.y = move_toward(blue_keeper.y, blue_target_y, KEEPER_SPEED * delta)
	red_keeper.y = move_toward(red_keeper.y, red_target_y, KEEPER_SPEED * delta)
	if blue_keeper.distance_to(ball_position) < 25.0 and ball_velocity.x < 0.0:
		ball_velocity = Vector2.RIGHT * KICK_SPEED * 0.65
		match_message = "DEFESA DO GOLEIRO!"
	if red_keeper.distance_to(ball_position) < 25.0 and ball_velocity.x > 0.0:
		ball_velocity = Vector2.LEFT * KICK_SPEED * 0.65
		match_message = "DEFESA DO GOLEIRO!"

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
	return Vector2(clampf(position.x, field_rect.position.x + PLAYER_RADIUS, field_rect.end.x - PLAYER_RADIUS), clampf(position.y, field_rect.position.y + PLAYER_RADIUS, field_rect.end.y - PLAYER_RADIUS))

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
	draw_rect(Rect2(Vector2(field_rect.position.x - 12.0, center.y - GOAL_HALF_WIDTH), Vector2(12.0, GOAL_HALF_WIDTH * 2.0)), Color.WHITE, false, 3.0)
	draw_rect(Rect2(Vector2(field_rect.end.x, center.y - GOAL_HALF_WIDTH), Vector2(12.0, GOAL_HALF_WIDTH * 2.0)), Color.WHITE, false, 3.0)
	for teammate in blue_team:
		_draw_player(teammate, BLUE)
	for opponent in red_team:
		_draw_player(opponent, RED)
	_draw_player(blue_keeper, Color("#7bdff2"))
	_draw_player(red_keeper, Color("#ffd166"))
	_draw_player(player_position, BLUE, true)
	draw_circle(ball_position, BALL_RADIUS + 2.0, Color("#172018"))
	draw_circle(ball_position, BALL_RADIUS, BALL_COLOR)
	var font := ThemeDB.fallback_font
	if font:
		var remaining := maxi(0, int(MATCH_LENGTH - match_time))
		var clock := "%02d:%02d" % [remaining / 60, remaining % 60]
		draw_string(font, Vector2(90.0, 35.0), "FUTRACA  |  AZUL %d x %d VERMELHO  |  %s" % [blue_score, red_score, clock], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, LINE)
		draw_string(font, Vector2(90.0, 695.0), "Mover: WASD/SETAS/ANALOGICO | Chutar: ESPACO/A | Passe: X/X | Desarme: C/B", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LINE)
		draw_string(font, Vector2(900.0, 35.0), match_message, HORIZONTAL_ALIGNMENT_RIGHT, 280, 16, LINE)

func _draw_player(position: Vector2, color: Color, is_user: bool = false) -> void:
	if is_user:
		draw_circle(position, PLAYER_RADIUS + 4.0, Color.WHITE)
	draw_circle(position, PLAYER_RADIUS, color)
	if is_user:
		draw_line(position, position + facing * 23.0, Color.WHITE, 3.0)
