extends Node2D

const FIELD := Rect2(80, 70, 1120, 580)
const CENTER := FIELD.get_center()
const PLAYER_RADIUS := 11.0
const BALL_RADIUS := 5.5
const MATCH_SECONDS := 90.0
const BLUE := Color("#36a8ff")
const RED := Color("#f05b58")
const GRASS := Color("#176b3b")

var players: Array[Dictionary] = []
var ball_position := Vector2.ZERO
var ball_velocity := Vector2.ZERO
var carrier := -1
var score := [0, 0]
var clock := MATCH_SECONDS
var paused := false
var finished := false
var selected_player := 9
var message := "SAÍDA DE BOLA"
var message_time := 2.0
var rng := RandomNumberGenerator.new()
var kick_request := 0

func _ready() -> void:
	_rng_seed()
	_start_match()
	set_process(true)
	set_physics_process(true)

func _rng_seed() -> void:
	rng.seed = 20261211

func _start_match() -> void:
	players.clear()
	var blue_shape := [
		Vector2(0.08, 0.50),
		Vector2(0.25, 0.18), Vector2(0.25, 0.39), Vector2(0.25, 0.61), Vector2(0.25, 0.82),
		Vector2(0.43, 0.25), Vector2(0.43, 0.50), Vector2(0.43, 0.75),
		Vector2(0.67, 0.22), Vector2(0.70, 0.50), Vector2(0.67, 0.78)
	]
	var red_shape := [
		Vector2(0.92, 0.50),
		Vector2(0.75, 0.18), Vector2(0.75, 0.39), Vector2(0.75, 0.61), Vector2(0.75, 0.82),
		Vector2(0.57, 0.25), Vector2(0.57, 0.50), Vector2(0.57, 0.75),
		Vector2(0.33, 0.22), Vector2(0.30, 0.50), Vector2(0.33, 0.78)
	]
	for team in 2:
		var shape: Array = blue_shape if team == 0 else red_shape
		for i in 11:
			var home := Vector2(FIELD.position.x + shape[i].x * FIELD.size.x, FIELD.position.y + shape[i].y * FIELD.size.y)
			players.append({"team": team, "number": i + 1, "home": home, "pos": home, "vel": Vector2.ZERO, "target": home, "stamina": 1.0})
	ball_position = CENTER
	ball_velocity = Vector2.ZERO
	carrier = -1
	clock = MATCH_SECONDS
	paused = false
	finished = false
	selected_player = 9
	message = "SAÍDA DE BOLA"
	message_time = 2.0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if paused or finished:
		return
	var dt := minf(delta, 0.04)
	clock = maxf(0.0, clock - dt)
	if clock <= 0.0:
		finished = true
		message = "FIM DE JOGO"
		message_time = 999.0
		return
	if message_time > 0.0:
		message_time -= dt
	_update_selected_player(dt)
	_update_ai(dt)
	_update_ball(dt)
	_check_goals()
	queue_redraw()

func _update_selected_player(dt: float) -> void:
	var p: Dictionary = players[selected_player]
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
	if direction.length_squared() > 0.0:
		direction = direction.normalized()
		p["target"] = p["pos"] + direction * 90.0
		p["stamina"] = maxf(0.25, p["stamina"] - dt * 0.045)
	else:
		p["target"] = p["home"] + _attack_bias(0) * 20.0
		p["stamina"] = minf(1.0, p["stamina"] + dt * 0.025)
	var speed := 178.0 if Input.is_key_pressed(KEY_SHIFT) else 132.0
	_move_player(p, speed, dt)
	if kick_request != 0 and carrier == selected_player:
		if kick_request == 1: _kick_ball(selected_player, false, false)
		elif kick_request == 2: _kick_ball(selected_player, true, false)
		elif kick_request == 3: _kick_ball(selected_player, false, true)
		kick_request = 0
	elif carrier != selected_player:
		_try_take_ball(selected_player)

func _update_ai(dt: float) -> void:
	var closest_by_team := [-1, -1]
	var distance_by_team := [INF, INF]
	for i in players.size():
		var p: Dictionary = players[i]
		var d: float = p["pos"].distance_to(ball_position)
		if d < distance_by_team[p["team"]]:
			distance_by_team[p["team"]] = d
			closest_by_team[p["team"]] = i
	for i in players.size():
		if i == selected_player:
			continue
		var p: Dictionary = players[i]
		var team: int = p["team"]
		var attacking_right := team == 0
		var has_ball := carrier == i
		var target: Vector2 = p["home"] + _attack_bias(team) * 34.0
		if has_ball:
			var goal_x := FIELD.end.x + 35.0 if attacking_right else FIELD.position.x - 35.0
			target = Vector2(goal_x, CENTER.y + (CENTER.y - p["pos"].y) * 0.15)
			if p["pos"].distance_to(Vector2(goal_x, CENTER.y)) < 300.0 and _lane_clear(p["pos"], Vector2(goal_x, CENTER.y), team):
				_kick_ball(i, true, false)
			elif rng.randf() < dt * 0.24:
				var teammate := _best_pass_target(i)
				if teammate >= 0 and p["pos"].distance_to(players[teammate]["pos"]) > 130.0:
					_kick_ball(i, false, false, players[teammate]["pos"])
		elif carrier == -1 and i == closest_by_team[team]:
			target = ball_position
		elif carrier >= 0 and players[carrier]["team"] != team and i == closest_by_team[team]:
			target = ball_position
		elif carrier >= 0 and players[carrier]["team"] == team:
			var carrier_pos: Vector2 = players[carrier]["pos"]
			if team == 0:
				target.x = maxf(target.x, carrier_pos.x - 95.0)
			else:
				target.x = minf(target.x, carrier_pos.x + 95.0)
		p["target"] = target
		_move_player(p, 112.0 if i % 11 == 0 else 118.0, dt)
		if carrier == -1 or (carrier >= 0 and players[carrier]["team"] != team):
			_try_take_ball(i)

func _attack_bias(team: int) -> Vector2:
	var direction := 1.0 if team == 0 else -1.0
	return Vector2(direction, (CENTER.y - ball_position.y) / FIELD.size.y * 0.20)

func _move_player(p: Dictionary, max_speed: float, dt: float) -> void:
	var pos: Vector2 = p["pos"]
	var target: Vector2 = p["target"]
	var desired := target - pos
	if desired.length() > 1.0:
		desired = desired.normalized() * max_speed
	else:
		desired = Vector2.ZERO
	var velocity: Vector2 = p["vel"]
	velocity = velocity.move_toward(desired, 620.0 * dt)
	pos += velocity * dt
	pos.x = clampf(pos.x, FIELD.position.x + 10.0, FIELD.end.x - 10.0)
	pos.y = clampf(pos.y, FIELD.position.y + 10.0, FIELD.end.y - 10.0)
	p["pos"] = pos
	p["vel"] = velocity

func _try_take_ball(index: int) -> void:
	if carrier >= 0 and players[carrier]["team"] == players[index]["team"]:
		return
	var p: Dictionary = players[index]
	if p["pos"].distance_to(ball_position) < 17.0 and ball_velocity.length() < 245.0:
		carrier = index
		ball_velocity = Vector2.ZERO

func _update_ball(dt: float) -> void:
	if carrier >= 0:
		var p: Dictionary = players[carrier]
		var forward := Vector2.RIGHT if p["team"] == 0 else Vector2.LEFT
		ball_position = p["pos"] + forward * 13.0
		return
	ball_position += ball_velocity * dt
	ball_velocity *= pow(0.986, dt * 60.0)
	if ball_position.y < FIELD.position.y + 7.0 or ball_position.y > FIELD.end.y - 7.0:
		ball_velocity.y *= -0.72
		ball_position.y = clampf(ball_position.y, FIELD.position.y + 7.0, FIELD.end.y - 7.0)
	for i in players.size():
		if ball_position.distance_to(players[i]["pos"]) < 15.0 and ball_velocity.length() < 180.0:
			_try_take_ball(i)
			if carrier >= 0: break

func _kick_ball(index: int, shot: bool, lofted: bool, target_override: Vector2 = Vector2.INF) -> void:
	if carrier != index:
		return
	var p: Dictionary = players[index]
	var team: int = p["team"]
	var goal := Vector2(FIELD.end.x + 40.0, CENTER.y) if team == 0 else Vector2(FIELD.position.x - 40.0, CENTER.y)
	var target: Vector2 = target_override if target_override != Vector2.INF else goal
	if not shot and target_override == Vector2.INF:
		var teammate := _best_pass_target(index)
		if teammate >= 0: target = players[teammate]["pos"]
	var power := 430.0 if shot else (300.0 if lofted else 255.0)
	ball_velocity = (target - p["pos"]).normalized() * power
	if lofted: ball_velocity.y -= 30.0
	ball_position = p["pos"] + (target - p["pos"]).normalized() * 15.0
	carrier = -1
	message = "CHUTE!" if shot else ("LANÇAMENTO!" if lofted else "PASSE")
	message_time = 0.8

func _best_pass_target(index: int) -> int:
	var p: Dictionary = players[index]
	var best := -1
	var best_score := -INF
	for i in players.size():
		if i == index or players[i]["team"] != p["team"]: continue
		var candidate: Vector2 = players[i]["pos"]
		var progress := (candidate.x - p["pos"].x) * (1.0 if p["team"] == 0 else -1.0)
		var distance := p["pos"].distance_to(candidate)
		if distance < 55.0 or distance > 430.0: continue
		if not _lane_clear(p["pos"], candidate, p["team"]): continue
		var value := progress - distance * 0.18
		if value > best_score:
			best_score = value
			best = i
	return best

func _lane_clear(from: Vector2, to: Vector2, team: int) -> bool:
	for p in players:
		if p["team"] == team: continue
		var enemy: Vector2 = p["pos"]
		var nearest := Geometry2D.get_closest_point_to_segment(enemy, from, to)
		if nearest.distance_to(enemy) < 19.0: return false
	return true

func _check_goals() -> void:
	if ball_position.y < CENTER.y - 90.0 or ball_position.y > CENTER.y + 90.0: return
	if ball_position.x < FIELD.position.x - 8.0:
		score[1] += 1
		_restart_after_goal(1)
	elif ball_position.x > FIELD.end.x + 8.0:
		score[0] += 1
		_restart_after_goal(0)

func _restart_after_goal(scoring_team: int) -> void:
	for i in players.size():
		var p: Dictionary = players[i]
		p["pos"] = p["home"]
		p["vel"] = Vector2.ZERO
		p["target"] = p["home"]
	ball_position = CENTER
	ball_velocity = Vector2.ZERO
	carrier = -1
	message = "GOOOOL! " + ("AZUL" if scoring_team == 0 else "VERMELHO")
	message_time = 2.0

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_J: kick_request = 1
		elif event.keycode == KEY_I: kick_request = 2
		elif event.keycode == KEY_K: kick_request = 3
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			paused = not paused
			message = "PAUSADO" if paused else "PARTIDA RETOMADA"
			message_time = 999.0 if paused else 1.0
		elif event.keycode == KEY_R:
			score = [0, 0]
			_start_match()
		elif event.keycode == KEY_TAB:
			_switch_player()
		elif event.keycode == KEY_ENTER and finished:
			score = [0, 0]
			_start_match()

func _switch_player() -> void:
	var best := -1
	var best_distance := INF
	for i in 11:
		var d: float = players[i]["pos"].distance_to(ball_position)
		if d < best_distance:
			best_distance = d
			best = i
	selected_player = best

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#101a15"))
	draw_rect(FIELD, GRASS)
	for stripe in 10:
		if stripe % 2 == 0:
			draw_rect(Rect2(FIELD.position.x + stripe * FIELD.size.x / 10.0, FIELD.position.y, FIELD.size.x / 10.0, FIELD.size.y), Color(0.02, 0.10, 0.04, 0.12))
	draw_rect(FIELD, Color.TRANSPARENT, false, 3.0, true)
	draw_line(Vector2(CENTER.x, FIELD.position.y), Vector2(CENTER.x, FIELD.end.y), Color("#e8f0df"), 2.0)
	draw_arc(CENTER, 72.0, 0.0, TAU, 64, Color("#e8f0df"), 2.0)
	draw_circle(CENTER, 3.0, Color("#e8f0df"))
	draw_rect(Rect2(FIELD.position + Vector2(0, FIELD.size.y * 0.27), Vector2(135, FIELD.size.y * 0.46)), Color("#e8f0df"), false, 2.0)
	draw_rect(Rect2(Vector2(FIELD.end.x - 135, FIELD.position.y + FIELD.size.y * 0.27), Vector2(135, FIELD.size.y * 0.46)), Color("#e8f0df"), false, 2.0)
	draw_rect(Rect2(FIELD.position + Vector2(0, FIELD.size.y * 0.39), Vector2(42, FIELD.size.y * 0.22)), Color("#e8f0df"), false, 2.0)
	draw_rect(Rect2(Vector2(FIELD.end.x - 42, FIELD.position.y + FIELD.size.y * 0.39), Vector2(42, FIELD.size.y * 0.22)), Color("#e8f0df"), false, 2.0)
	draw_rect(Rect2(FIELD.position + Vector2(-12, FIELD.size.y * 0.39), Vector2(12, FIELD.size.y * 0.22)), Color("#d7e5d6"), false, 2.0)
	draw_rect(Rect2(Vector2(FIELD.end.x, FIELD.position.y + FIELD.size.y * 0.39), Vector2(12, FIELD.size.y * 0.22)), Color("#d7e5d6"), false, 2.0)
	for i in players.size():
		var p: Dictionary = players[i]
		var color: Color = BLUE if p["team"] == 0 else RED
		var pos: Vector2 = p["pos"]
		draw_circle(pos + Vector2(1, 3), PLAYER_RADIUS + 1, Color(0, 0, 0, 0.25))
		draw_circle(pos, PLAYER_RADIUS, color)
		draw_arc(pos, PLAYER_RADIUS, 0, TAU, 24, Color.WHITE, 1.5)
		if i == selected_player:
			draw_arc(pos, PLAYER_RADIUS + 5.0, 0, TAU, 32, Color("#ffe46b"), 2.5)
		if carrier == i:
			draw_arc(pos, PLAYER_RADIUS + 8.0, 0, TAU, 32, Color("#fff18a"), 2.0)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-4, 4), str(p["number"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	draw_circle(ball_position, BALL_RADIUS + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(ball_position, BALL_RADIUS, Color("#fff9e8"))
	_draw_hud()

func _draw_hud() -> void:
	draw_rect(Rect2(430, 12, 420, 43), Color("#101b17", 0.94))
	draw_string(ThemeDB.fallback_font, Vector2(452, 40), "AZUL", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BLUE)
	draw_string(ThemeDB.fallback_font, Vector2(550, 40), str(score[0]) + "  -  " + str(score[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(682, 40), "VERMELHO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, RED)
	var elapsed := MATCH_SECONDS - clock
	var minutes := int(elapsed)
	var seconds := int((elapsed - float(minutes)) * 60.0)
	draw_string(ThemeDB.fallback_font, Vector2(615, 82), "%02d:%02d" % [minutes, seconds], HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color.WHITE)
	if message_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(640, 680), message, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color("#ffe58a"))
	else:
		draw_string(ThemeDB.fallback_font, Vector2(640, 680), "WASD mover  •  SHIFT correr  •  J passe  •  I chute  •  TAB trocar  •  P pausar", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color("#e5eee5"))
	if paused or finished:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.62))
		var label := "PARTIDA PAUSADA" if paused else "FIM DE JOGO"
		draw_string(ThemeDB.fallback_font, Vector2(640, 330), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 34, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(640, 370), "P / ESC para continuar" if paused else "ENTER para jogar novamente  •  R reiniciar", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color("#d6e4d8"))
