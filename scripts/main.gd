extends Node2D

const BallPhysics = preload("res://scripts/systems/ball_physics.gd")
const MatchRules = preload("res://scripts/systems/match_rules.gd")
const MatchFormations = preload("res://scripts/data/match_formations.gd")
const TeamMovement = preload("res://scripts/systems/team_movement.gd")
const PlayerRoles = preload("res://scripts/data/player_roles.gd")
const PlayerAgent = preload("res://scripts/entities/player_agent.gd")

const BACKGROUND := Color("#101b16")
const FIELD := Color("#246b43")
const LINE := Color("#e8f2e9")
const BLUE := Color("#2d8cff")
const RED := Color("#ef5350")
const BALL_COLOR := Color("#ffffff")
const PLAYER_SPEED := 350.0
const AI_SPEED := 245.0
const KEEPER_SPEED := 175.0
const BALL_FRICTION := 225.0
const KICK_SPEED := 650.0
const PASS_SPEED := 455.0
const THROUGH_PASS_SPEED := 560.0
const DRIVEN_PASS_SPEED := 680.0
const PLAYER_RADIUS := 15.0
const BALL_RADIUS := 7.0
const GOAL_HALF_WIDTH := 58.0
const MATCH_LENGTH := 180.0
const SIMULATION_STEP := 1.0 / 60.0
const MAX_FRAME_DELTA := 0.05
const MAX_SIMULATION_STEPS_PER_FRAME := 3

var field_rect := Rect2(Vector2(30.0, 30.0), Vector2(1220.0, 660.0))
var user_player: PlayerAgentData = PlayerAgent.new(Vector2(570.0, 360.0), "forward", 0, 10)
var ball_position := Vector2(620.0, 360.0)
var ball_velocity := Vector2.ZERO
var ball_height := 0.0
var ball_vertical_velocity := 0.0
var ball_curve := 0.0
var facing := Vector2.RIGHT
var blue_score := 0
var red_score := 0
var match_time := 0.0
var simulation_accumulator := 0.0
var match_clock_running := false
var match_finished := false
var match_paused := false
var blue_team: Array[PlayerAgentData] = []
var red_team: Array[PlayerAgentData] = []
var blue_base_positions: Array[Vector2] = []
var red_base_positions: Array[Vector2] = []
var last_touch_team := -1 # 0 = azul, 1 = vermelho
var blue_attacks_right := true
var halftime_done := false
var throw_ins := 0
var corners := 0
var goal_kicks := 0
var offsides := 0
var offside_exempt_team := -1
var blue_roles: Array[String] = PlayerRoles.blue_roles()
var red_roles: Array[String] = PlayerRoles.red_roles()
var blue_keeper: PlayerAgentData = PlayerAgent.new(Vector2(85.0, 360.0), "goalkeeper", 0, 1)
var red_keeper: PlayerAgentData = PlayerAgent.new(Vector2(1165.0, 360.0), "goalkeeper", 1, 1)
var match_message := "APITO INICIAL"
var last_switch_time := 0.0
var selected_blue_index := -1
var possession_side := -1 # -1 solta, 0 controlado, 1 companheiro, 2 adversario
var possession_index := -1
var opponent_decision_timer := 0.0
var teammate_decision_timer := 0.0
var blue_carrier_facing := Vector2.RIGHT
var red_carrier_facing := Vector2.LEFT
var last_pass_style := "PASSE"
var tackle_cooldown := 0.0
var slide_timer := 0.0
var is_containing := false
var is_jockeying := false
var second_defender_press := false
var keeper_rushing := false
var keeper_control_mode := false
var keeper_facing := Vector2.RIGHT
var blue_keeper_has_ball := false
var red_keeper_has_ball := false
var keeper_hold_timer := 0.0
var frame_just_pressed_keys: Dictionary = {}
var frame_just_pressed_buttons: Dictionary = {}
var blue_shots := 0
var red_shots := 0
var blue_passes := 0
var red_passes := 0
var blue_tackles := 0
var red_tackles := 0
var fouls_blue := 0
var fouls_red := 0
var free_kicks := 0
var yellow_cards_blue := 0
var yellow_cards_red := 0
var red_cards_blue := 0
var red_cards_red := 0
var penalties_awarded_blue := 0
var penalties_awarded_red := 0
var penalty_mode := false
var penalty_team := -1
var penalty_shot_taken := false
var penalty_elapsed := 0.0
var penalty_aim_y := 0.0
var penalty_kicker_index := -1
var blue_saves := 0
var red_saves := 0
var blue_possession_time := 0.0
var red_possession_time := 0.0
var match_rng := RandomNumberGenerator.new()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		frame_just_pressed_keys[event.keycode] = true
	elif event is InputEventJoypadButton and event.pressed:
		frame_just_pressed_buttons["%d:%d" % [event.device, event.button_index]] = true

func _key_just_pressed(key: Key) -> bool:
	return frame_just_pressed_keys.has(key)

func _pad_button_just_pressed(pad: int, button: int) -> bool:
	return frame_just_pressed_buttons.has("%d:%d" % [pad, button])

func _ready() -> void:
	match_rng.randomize()
	print("FutRaça iniciado | Godot ", Engine.get_version_info().string,
		" | Renderizador: ", RenderingServer.get_current_rendering_method(),
		" | Adaptador: ", RenderingServer.get_video_adapter_name())
	blue_base_positions = MatchFormations.blue_outfield()
	red_base_positions = MatchFormations.red_outfield()
	user_player.is_controlled = true
	blue_team = _build_roster(blue_base_positions, blue_roles, 0, 11)
	red_team = _build_roster(red_base_positions, red_roles, 1, 1)
	_setup_kickoff(0)
	match_message = "APITO INICIAL"
	queue_redraw()

func _begin_second_half() -> void:
	blue_attacks_right = false
	halftime_done = true
	_setup_kickoff(1)
	match_message = "INTERVALO | SEGUNDO TEMPO"

func _blue_attack_direction() -> Vector2:
	return Vector2.RIGHT if blue_attacks_right else Vector2.LEFT

func _red_attack_direction() -> Vector2:
	return -_blue_attack_direction()

func _mirror_field_x(x: float) -> float:
	return field_rect.position.x + field_rect.end.x - x

func _mirror_field_position(position: Vector2) -> Vector2:
	return Vector2(_mirror_field_x(position.x), position.y)

func _build_roster(positions: Array[Vector2], roles: Array[String], team_id: int, first_number: int) -> Array[PlayerAgentData]:
	var roster: Array[PlayerAgentData] = []
	for i in range(positions.size()):
		var role := roles[i] if i < roles.size() else "midfielder"
		roster.append(PlayerAgent.new(positions[i], role, team_id, first_number + i))
	return roster

func _process(delta: float) -> void:
	# A renderizacao pode variar; a simulacao da partida usa passos fixos de 60 Hz.
	var pads := Input.get_connected_joypads()
	var active_pad := pads[0] if not pads.is_empty() else -1
	var start_pressed := active_pad >= 0 and _pad_button_just_pressed(active_pad, JOY_BUTTON_START)
	var back_pressed := _key_just_pressed(KEY_ESCAPE) or (active_pad >= 0 and _pad_button_just_pressed(active_pad, JOY_BUTTON_BACK))
	if back_pressed:
		frame_just_pressed_keys.erase(KEY_ESCAPE)
		if active_pad >= 0:
			frame_just_pressed_buttons.erase("%d:%d" % [active_pad, JOY_BUTTON_BACK])
		if match_paused or match_finished:
			call_deferred("_return_to_menu")
		else:
			match_paused = true
			match_message = "PAUSADO"
	if _key_just_pressed(KEY_P) or start_pressed:
		frame_just_pressed_keys.erase(KEY_P)
		if active_pad >= 0:
			frame_just_pressed_buttons.erase("%d:%d" % [active_pad, JOY_BUTTON_START])
		if not match_finished:
			match_paused = not match_paused
			match_message = "PAUSADO" if match_paused else "JOGO EM ANDAMENTO"
	if _key_just_pressed(KEY_R):
		frame_just_pressed_keys.erase(KEY_R)
		_restart_match()

	if match_paused or match_finished:
		simulation_accumulator = 0.0
		# Nunca guardar comandos de jogo pressionados durante a pausa.
		frame_just_pressed_keys.clear()
		frame_just_pressed_buttons.clear()
	else:
		simulation_accumulator += minf(maxf(delta, 0.0), MAX_FRAME_DELTA)
		var steps := 0
		while simulation_accumulator + 0.000001 >= SIMULATION_STEP and steps < MAX_SIMULATION_STEPS_PER_FRAME:
			_simulate_match_tick(SIMULATION_STEP)
			simulation_accumulator -= SIMULATION_STEP
			steps += 1
			# Eventos de pressionamento so podem ser consumidos uma vez,
			# mesmo quando um frame renderizado exige varios passos de simulacao.
			frame_just_pressed_keys.clear()
			frame_just_pressed_buttons.clear()
			if match_paused or match_finished:
				simulation_accumulator = 0.0
				break
	queue_redraw()

func _simulate_match_tick(delta: float) -> void:
	if match_finished or match_paused:
		return
	tackle_cooldown = maxf(0.0, tackle_cooldown - delta)
	slide_timer = maxf(0.0, slide_timer - delta)
	user_player.challenge_cooldown = maxf(0.0, user_player.challenge_cooldown - delta)
	if penalty_mode:
		if match_clock_running:
			match_time += delta
		penalty_elapsed += delta
		_update_goalkeepers(delta)
		if penalty_team == 0:
			_update_user_penalty_input(delta)
		elif not penalty_shot_taken and penalty_elapsed >= 1.0:
			_execute_ai_penalty()
		if penalty_shot_taken:
			_update_ball(delta)
			_check_goal()
		return

	if match_clock_running:
		match_time += delta
	if match_clock_running and not halftime_done and match_time >= MATCH_LENGTH * 0.5:
		_begin_second_half()
	if possession_side == 0 or possession_side == 1:
		blue_possession_time += delta
	elif possession_side == 2:
		red_possession_time += delta
	if match_clock_running and match_time >= MATCH_LENGTH:
		match_finished = true
		match_message = "FIM DE JOGO | " + _match_summary()
		return

	if keeper_control_mode or not user_player.sent_off:
		_update_user_player(delta)
	else:
		user_player.stop()
	_update_teammates(delta)
	_update_opponents(delta)
	_update_goalkeepers(delta)
	_update_ball(delta)
	_resolve_ball_reception()
	_resolve_ball_challenges(delta)
	if not penalty_mode:
		_resolve_player_spacing(delta)
	_check_goal()

func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _restart_match() -> void:
	simulation_accumulator = 0.0
	last_touch_team = -1
	blue_attacks_right = true
	halftime_done = false
	throw_ins = 0
	corners = 0
	goal_kicks = 0
	offsides = 0
	offside_exempt_team = -1
	blue_score = 0
	red_score = 0
	match_time = 0.0
	match_clock_running = false
	match_finished = false
	match_paused = false
	user_player = PlayerAgent.new(Vector2(570.0, 360.0), "forward", 0, 10)
	user_player.is_controlled = true
	blue_team = _build_roster(blue_base_positions, blue_roles, 0, 11)
	red_team = _build_roster(red_base_positions, red_roles, 1, 1)
	blue_keeper = PlayerAgent.new(Vector2(85.0, 360.0), "goalkeeper", 0, 1)
	red_keeper = PlayerAgent.new(Vector2(1165.0, 360.0), "goalkeeper", 1, 1)
	ball_position = field_rect.get_center()
	ball_velocity = Vector2.ZERO
	ball_height = 0.0
	ball_vertical_velocity = 0.0
	ball_curve = 0.0
	facing = Vector2.RIGHT
	possession_side = -1
	possession_index = -1
	opponent_decision_timer = 0.0
	teammate_decision_timer = 0.0
	blue_keeper_has_ball = false
	red_keeper_has_ball = false
	keeper_hold_timer = 0.0
	keeper_control_mode = false
	tackle_cooldown = 0.0
	slide_timer = 0.0
	match_message = "APITO INICIAL"
	blue_shots = 0
	red_shots = 0
	blue_passes = 0
	red_passes = 0
	blue_tackles = 0
	red_tackles = 0
	fouls_blue = 0
	fouls_red = 0
	free_kicks = 0
	yellow_cards_blue = 0
	yellow_cards_red = 0
	red_cards_blue = 0
	red_cards_red = 0
	penalties_awarded_blue = 0
	penalties_awarded_red = 0
	penalty_mode = false
	penalty_team = -1
	penalty_shot_taken = false
	penalty_elapsed = 0.0
	penalty_aim_y = 0.0
	penalty_kicker_index = -1
	blue_saves = 0
	red_saves = 0
	blue_possession_time = 0.0
	red_possession_time = 0.0
	_setup_kickoff(0)
	match_message = "APITO INICIAL"

func _match_summary() -> String:
	var total_possession := blue_possession_time + red_possession_time
	var blue_percent := int(round(blue_possession_time / maxf(total_possession, 0.001) * 100.0))
	var red_percent := 100 - blue_percent
	return "Posse %d-%d%% | Finalizacoes %d-%d | Passes %d-%d | Desarmes %d-%d | Defesas %d-%d | Laterais %d | Escanteios %d | Tiros de meta %d | Impedimentos %d | Faltas %d-%d | Tiros livres %d | Pênaltis %d-%d" % [blue_percent, red_percent, blue_shots, red_shots, blue_passes, red_passes, blue_tackles, red_tackles, blue_saves, red_saves, throw_ins, corners, goal_kicks, offsides, fouls_blue, fouls_red, free_kicks, penalties_awarded_blue, penalties_awarded_red]

func _pad_button(pad: int, button: int) -> bool:
	return Input.is_joy_button_pressed(pad, button)

func _key_down(key: Key) -> bool:
	return Input.is_key_pressed(key)

func _update_user_keeper(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var controller := not pads.is_empty()
	var pad := pads[0] if controller else -1
	var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if controller:
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.18:
			movement = stick.limit_length(1.0)
	var wasd := Vector2(float(_key_down(KEY_D)) - float(_key_down(KEY_A)), float(_key_down(KEY_S)) - float(_key_down(KEY_W)))
	if wasd.length_squared() > 0.001:
		movement = wasd.normalized()
	if movement.length_squared() > 0.001:
		keeper_facing = movement.normalized()
		var goal_x := field_rect.position.x if blue_attacks_right else field_rect.end.x
		var inward := _blue_attack_direction().x
		blue_keeper.position += movement * blue_keeper.effective_speed(KEEPER_SPEED * 1.35) * delta
		var min_x := goal_x + 10.0 if inward > 0.0 else goal_x - 165.0
		var max_x := goal_x + 165.0 if inward > 0.0 else goal_x - 10.0
		blue_keeper.position.x = clampf(blue_keeper.position.x, minf(min_x, max_x), maxf(min_x, max_x))
		blue_keeper.position.y = clampf(blue_keeper.position.y, field_rect.get_center().y - 128.0, field_rect.get_center().y + 128.0)
		blue_keeper.velocity = movement * blue_keeper.effective_speed(KEEPER_SPEED * 1.35)
	else:
		blue_keeper.brake(delta)
	# Distribuição manual: A lança para um companheiro; B/X chutam longo.
	if blue_keeper_has_ball:
		var pass_pressed := _key_just_pressed(KEY_J) or (controller and _pad_button_just_pressed(pad, JOY_BUTTON_A))
		var clear_pressed := _key_just_pressed(KEY_I) or _key_just_pressed(KEY_K) or (controller and (_pad_button_just_pressed(pad, JOY_BUTTON_B) or _pad_button_just_pressed(pad, JOY_BUTTON_X)))
		var driven_distribution := _key_down(KEY_E) or (controller and _pad_button(pad, JOY_BUTTON_RIGHT_SHOULDER))
		if pass_pressed or clear_pressed:
			_distribute_blue_keeper_ball(clear_pressed, driven_distribution)

func _distribute_blue_keeper_ball(clear_ball: bool, driven: bool = false) -> void:
	if not blue_keeper_has_ball:
		return
	var target := blue_keeper.position + _blue_attack_direction() * 260.0
	if not clear_ball:
		var nearest_distance := INF
		for teammate in blue_team:
			if teammate.sent_off:
				continue
			var distance := blue_keeper.position.distance_to(teammate.position)
			if distance < nearest_distance:
				nearest_distance = distance
				target = teammate.position
	var direction := (target - blue_keeper.position).normalized()
	if clear_ball:
		direction = (_blue_attack_direction() + Vector2(0.0, keeper_facing.y * 0.38)).normalized()
	blue_keeper_has_ball = false
	keeper_control_mode = false
	user_player.is_controlled = true
	keeper_hold_timer = 0.0
	possession_side = -1
	possession_index = -1
	last_touch_team = 0
	ball_position = blue_keeper.position + direction * 18.0
	ball_velocity = direction * (DRIVEN_PASS_SPEED if driven else (KICK_SPEED * 0.88 if clear_ball else PASS_SPEED))
	ball_height = 0.0
	ball_vertical_velocity = 120.0 if clear_ball else 0.0
	match_clock_running = true
	match_message = "GOLEIRO: CHUTÃO" if clear_ball else "GOLEIRO: PASSE"

func _update_user_player(delta: float) -> void:
	if keeper_control_mode:
		if blue_keeper_has_ball:
			_update_user_keeper(delta)
			return
		keeper_control_mode = false
	var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var pads := Input.get_connected_joypads()
	var controller := not pads.is_empty()
	var pad := pads[0] if controller else -1
	if controller:
		var left_stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if left_stick.length() > 0.18:
			movement = left_stick.limit_length(1.0)
	var wasd := Vector2(float(_key_down(KEY_D)) - float(_key_down(KEY_A)), float(_key_down(KEY_S)) - float(_key_down(KEY_W)))
	if wasd.length_squared() > 0.001:
		movement = wasd.normalized()

	var lb := _key_down(KEY_Q) or (controller and _pad_button(pad, JOY_BUTTON_LEFT_SHOULDER))
	var rb := _key_down(KEY_E)
	var lt := _key_down(KEY_CTRL) or (controller and Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.35)
	var rt := _key_down(KEY_SHIFT) or (controller and Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.35)
	is_jockeying = lt and possession_side != 0

	if movement.length_squared() > 0.001:
		if possession_side == 0 and not match_clock_running:
			match_clock_running = true
		facing = movement.normalized()
		var speed := PLAYER_SPEED
		if rb:
			speed *= 1.12
		if is_jockeying:
			speed *= 0.62
		elif is_containing:
			speed *= 0.78
		if possession_side == 0:
			var ball_carry_quality: float = (user_player.ball_control + user_player.dribbling + user_player.agility) / 3.0
			speed *= 0.82 + user_player.technical_factor(ball_carry_quality) * 0.15
		user_player.apply_movement(movement, speed, delta, rt)
	else:
		user_player.brake(delta)
	if is_jockeying or is_containing:
		var defensive_target := ball_position
		if possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
			defensive_target = red_team[possession_index].position
		var toward_target := defensive_target - user_player.position
		if toward_target.length_squared() > 1.0:
			facing = toward_target.normalized()
	user_player.position = _clamp_player(user_player.position)

	# Layout classico inspirado no EA SPORTS FC: os botões mudam conforme a posse.
	var a_pressed := (controller and _pad_button(pad, JOY_BUTTON_A)) or _key_down(KEY_J)
	var b_pressed := (controller and _pad_button(pad, JOY_BUTTON_B)) or _key_down(KEY_I)
	var x_pressed := (controller and _pad_button(pad, JOY_BUTTON_X)) or _key_down(KEY_K)
	var y_pressed := (controller and _pad_button(pad, JOY_BUTTON_Y)) or _key_down(KEY_L)
	var a_just_pressed := (controller and _pad_button_just_pressed(pad, JOY_BUTTON_A)) or _key_just_pressed(KEY_J)
	var b_just_pressed := (controller and _pad_button_just_pressed(pad, JOY_BUTTON_B)) or _key_just_pressed(KEY_I)
	var x_just_pressed := (controller and _pad_button_just_pressed(pad, JOY_BUTTON_X)) or _key_just_pressed(KEY_K)
	var y_just_pressed := (controller and _pad_button_just_pressed(pad, JOY_BUTTON_Y)) or _key_just_pressed(KEY_L)
	is_containing = a_pressed and possession_side != 0
	second_defender_press = rb and a_pressed and possession_side != 0
	var blue_goal_line := field_rect.position.x if blue_attacks_right else field_rect.end.x
	var ball_in_blue_box := absf(ball_position.x - blue_goal_line) < 190.0 and absf(ball_position.y - field_rect.get_center().y) < 145.0
	keeper_rushing = y_pressed and possession_side != 0 and ball_in_blue_box
	# LB troca o jogador na defesa; combinado com passe/chute continua funcionando como modificador.
	var switch_just_pressed := _key_just_pressed(KEY_TAB) or (controller and _pad_button_just_pressed(pad, JOY_BUTTON_LEFT_SHOULDER))
	if switch_just_pressed and possession_side != 0 and not keeper_control_mode and not (a_pressed or b_pressed or x_pressed or y_pressed) and Time.get_ticks_msec() / 1000.0 - last_switch_time > 0.20:
		_switch_controlled_player()
		last_switch_time = Time.get_ticks_msec() / 1000.0

	if possession_side == -1 and user_player.position.distance_to(ball_position) < 29.0 and ball_velocity.length() < maxf(180.0, user_player.reactions * 2.2):
		_set_possession(0, -1)
	if possession_side == 0:
		_update_carrier_touch(user_player, facing, delta)
		if a_just_pressed and not lb and not rb and not lt:
			_pass_to_teammate(0)
		elif a_just_pressed and rb:
			_pass_to_teammate(2)
		elif a_just_pressed and lt:
			_pass_to_teammate(4)
		elif y_just_pressed and lb and rb:
			_pass_to_teammate(5)
		elif y_just_pressed and lb:
			_pass_to_teammate(3)
		elif y_just_pressed:
			_pass_to_teammate(1)
		elif x_just_pressed and lb:
			_pass_to_teammate(3)
		elif x_just_pressed and rb:
			_pass_to_teammate(2)
		elif x_just_pressed:
			_pass_to_teammate(3)
		elif b_just_pressed and lb and rb:
			_shoot_ball("CHUTE POTENTE", 1.22)
		elif b_just_pressed and lt:
			_shoot_ball("TRIVELA", 0.94, true)
		elif b_just_pressed and lb:
			_shoot_ball("CAVADINHA", 0.78, false, true)
		elif b_just_pressed and rb:
			_shoot_ball("CHAPA / FATIADA", 0.90, true)
		elif b_just_pressed:
			var close_to_opponent := false
			for opponent in red_team:
				if user_player.position.distance_to(opponent.position) < 38.0:
					close_to_opponent = true
					break
			_shoot_ball("BICO" if close_to_opponent else "PEITO DO PÉ", 1.0)
	else:
		# Sem a bola: A contém, B desarma, X executa carrinho.
		if lt:
			match_message = "JOCKEY / PROTEÇÃO"
		if rb and a_pressed:
			match_message = "PRESSÃO DO SEGUNDO DEFENSOR"
		elif a_pressed:
			match_message = "CONTENÇÃO"
		if x_just_pressed and tackle_cooldown <= 0.0:
			_try_tackle(true, rb)
		elif b_just_pressed and tackle_cooldown <= 0.0:
			_try_tackle(false, rb)
		var blue_goal_line_for_hud := field_rect.position.x if blue_attacks_right else field_rect.end.x
		if y_pressed and absf(ball_position.x - blue_goal_line_for_hud) < 150.0:
			match_message = "GOLEIRO: SAÍDA"

func _shoot_ball(style: String, power: float = 1.0, curve: bool = false, chip: bool = false) -> void:
	blue_shots += 1
	var direction := facing
	if curve:
		direction = direction.rotated(0.10 if facing.y <= 0.0 else -0.10)
	var distance_to_goal: float = absf(user_player.position.x - field_rect.get_center().x)
	var shot_attribute: float = user_player.finishing if distance_to_goal < 300.0 else user_player.long_shots
	if style.contains("TRIVELA"):
		shot_attribute = (shot_attribute + user_player.curve + user_player.composure) / 3.0
	elif style.contains("CHAPA") or style.contains("FATIADA"):
		shot_attribute = (shot_attribute + user_player.finishing + user_player.composure) / 3.0
	elif style.contains("BICO"):
		shot_attribute = (shot_attribute + user_player.reactions + user_player.shot_power) / 3.0
	elif chip:
		shot_attribute = (shot_attribute + user_player.volleys + user_player.composure) / 3.0
	var execution_quality: float = user_player.technical_factor(shot_attribute)
	var power_quality: float = user_player.technical_factor(user_player.shot_power)
	var speed := KICK_SPEED * power * (0.72 + power_quality * 0.28)
	var curve_strength := 0.0
	if style.contains("TRIVELA"):
		speed *= 0.96
		curve_strength = 115.0 * (-1.0 if facing.y <= 0.0 else 1.0)
	elif style.contains("CHAPA") or style.contains("FATIADA"):
		speed *= 0.86
		curve_strength = 82.0 * (-1.0 if facing.y <= 0.0 else 1.0)
	elif style.contains("BICO"):
		speed *= 1.12
	elif style.contains("PEITO DO PÉ"):
		speed *= 1.06
	var execution_error := clampf((1.0 - execution_quality) * 0.20, 0.0, 0.20)
	if execution_error > 0.001:
		direction = direction.rotated(match_rng.randf_range(-execution_error, execution_error))
	if chip:
		speed *= 0.82
	_release_ball(direction * speed, 190.0 if chip else 0.0, curve_strength)
	match_message = style + "!"

func _pass_to_teammate(pass_mode: int = 0) -> void:
	var target_index := -1
	var best_score := -INF
	var target := user_player.position + facing * 130.0
	var attack_direction := _blue_attack_direction()
	for i in range(blue_team.size()):
		var receiver: PlayerAgentData = blue_team[i]
		if receiver.sent_off:
			continue
		var offset: Vector2 = receiver.position - user_player.position
		var distance := offset.length()
		if distance < 52.0 or distance > 700.0:
			continue
		var direction := offset / maxf(distance, 0.001)
		var alignment := facing.normalized().dot(direction)
		var forward := offset.dot(attack_direction)
		var lane_space := _nearest_opponent_distance(receiver.position)
		var lane_is_clear := _pass_lane_clear(user_player.position, receiver.position, red_team, 27.0)
		var score := alignment * 125.0
		score -= absf(distance - (285.0 if pass_mode in [1, 3, 5] else 185.0)) * 0.16
		score += clampf(forward, -180.0, 260.0) * (0.24 if pass_mode in [1, 3, 5] else 0.10)
		score += clampf(lane_space, 0.0, 150.0) * 0.22
		score += 72.0 if lane_is_clear else -92.0
		if pass_mode in [1, 3, 5] and forward <= 12.0:
			score -= 85.0
		if pass_mode == 0 and alignment < -0.15:
			score -= 65.0
		# A prioridade é sempre encontrar um companheiro, mesmo quando o
		# jogador está virado para longe dele: o passe pode corrigir a direção.
		if score > best_score:
			best_score = score
			target_index = i
			target = receiver.position
	if target_index < 0:
		# Plano B: passe seguro para o companheiro disponível mais próximo.
		var nearest := INF
		for i in range(blue_team.size()):
			var receiver: PlayerAgentData = blue_team[i]
			if receiver.sent_off:
				continue
			var distance := user_player.position.distance_to(receiver.position)
			if distance < nearest:
				nearest = distance
				target_index = i
				target = receiver.position
	if target_index >= 0:
		var receiver: PlayerAgentData = blue_team[target_index]
		var receiver_position: Vector2 = receiver.position
		if offside_exempt_team != 0 and _is_offside(receiver_position, ball_position, blue_attacks_right) and pass_mode in [1, 3, 5]:
			_award_offside(true, receiver_position)
			return
		offside_exempt_team = -1
		if pass_mode in [1, 3, 5]:
			target = _clamp_player(receiver_position + receiver.velocity * 0.24)
	var direction := (target - ball_position).normalized()
	if direction.length_squared() < 0.001:
		direction = facing.normalized()
	var pass_attribute: float = user_player.short_passing
	match pass_mode:
		1, 3, 5:
			pass_attribute = (user_player.long_passing + user_player.vision) * 0.5
		4:
			pass_attribute = (user_player.curve + user_player.vision + user_player.short_passing) / 3.0
	var pass_quality: float = user_player.technical_factor(pass_attribute)
	var speed := PASS_SPEED * (0.96 + pass_quality * 0.04)
	var pass_error := clampf((1.0 - pass_quality) * 0.018, 0.0, 0.018)
	if pass_error > 0.001:
		direction = direction.rotated(match_rng.randf_range(-pass_error, pass_error))
	match pass_mode:
		1:
			speed = THROUGH_PASS_SPEED
			last_pass_style = "PASSE EM PROFUNDIDADE"
		2:
			speed = DRIVEN_PASS_SPEED
			last_pass_style = "PASSE RASTEIRO FORTE"
		3:
			speed = PASS_SPEED * 0.88
			last_pass_style = "PASSE ALTO / LANÇAMENTO"
		4:
			speed = PASS_SPEED * 0.94
			direction = direction.rotated(0.07 if facing.y <= 0.0 else -0.07)
			last_pass_style = "PASSE DE EFEITO / TRIVELA"
		5:
			speed = DRIVEN_PASS_SPEED * 1.04
			last_pass_style = "ENFIADA FORTE"
		_:
			last_pass_style = "PASSE CURTO"
	blue_passes += 1
	_release_ball(direction.normalized() * speed, 150.0 if pass_mode == 3 else 0.0, 34.0 * (-1.0 if facing.y <= 0.0 else 1.0) if pass_mode == 4 else 0.0)
	match_message = last_pass_style + (" PARA COMPANHEIRO" if target_index >= 0 else " PARA FRENTE")

func _try_tackle(is_slide: bool = false, hard: bool = false) -> void:
	tackle_cooldown = 0.92 if is_slide and hard else (0.72 if is_slide else (0.62 if hard else 0.42))
	if is_slide:
		slide_timer = 0.42 if hard else 0.32
		match_message = "CARRINHO FORTE!" if hard else "CARRINHO!"
	else:
		match_message = "DESARME FORTE!" if hard else "DESARME!"
	var reach := (86.0 if hard else 72.0) if is_slide else (66.0 if hard else 56.0)
	var best_index := -1
	var best_distance := INF
	for i in range(red_team.size()):
		var distance := user_player.position.distance_to(red_team[i].position)
		if distance < reach and distance < best_distance:
			best_distance = distance
			best_index = i
	if best_index < 0:
		return
	var carrier_is_target := possession_side == 2 and possession_index == best_index
	var ball_is_playable := red_team[best_index].position.distance_to(ball_position) < (48.0 if is_slide else 34.0)
	var toward_opponent := (red_team[best_index].position - user_player.position).normalized()
	var timing_alignment := facing.dot(toward_opponent)
	var success_chance := 0.28 + (0.24 if carrier_is_target else 0.0) + (0.22 if ball_is_playable else 0.0) + (0.14 if timing_alignment > 0.45 else 0.0) + (0.08 if is_slide else 0.0)
	var tackle_skill: float = user_player.sliding_tackle if is_slide else user_player.standing_tackle
	var defensive_reading: float = (user_player.defensive_awareness + user_player.interceptions) * 0.5
	success_chance += user_player.technical_factor(tackle_skill) * 0.14
	success_chance += user_player.technical_factor(defensive_reading) * 0.10
	success_chance += clampf(user_player.strength / 99.0, 0.0, 1.0) * 0.06
	success_chance += clampf(user_player.aggression / 99.0, 0.0, 1.0) * 0.04
	if hard:
		success_chance += 0.08
	if timing_alignment < -0.25:
		success_chance -= 0.18
	if best_distance > reach * 0.78:
		success_chance -= 0.12
	if ball_is_playable and match_rng.randf() <= clampf(success_chance, 0.22, 0.92):
		blue_tackles += 1
		_set_possession(0, -1)
		ball_position = user_player.position + facing * 20.0
		match_message = "DESARME LIMPO!" if not is_slide else "CARRINHO: BOLA RECUPERADA!"
		if is_slide:
			user_player.position = _clamp_player(user_player.position + facing * 14.0)
	else:
		var foul_chance := 0.025 + (0.07 if is_slide else 0.0) + (0.09 if hard else 0.0)
		if timing_alignment < -0.25:
			foul_chance += 0.16
		if best_distance > reach * 0.85:
			foul_chance += 0.05
		if match_rng.randf() < clampf(foul_chance, 0.02, 0.42):
			fouls_blue += 1
			_issue_card(user_player, false, hard or is_slide)
			_award_foul(1, red_team[best_index].position, "FALTA! TIRO LIVRE VERMELHO", not blue_attacks_right)
			return
		if best_distance < reach * 0.82 and match_rng.randf() < 0.82:
			_set_possession(-1, -1)
			ball_position = (user_player.position + red_team[best_index].position) * 0.5
			ball_velocity = facing * (125.0 if is_slide else 85.0)
			match_message = "DISPUTA DE BOLA!"

func _tactical_support_target(player: PlayerAgentData, base: Vector2, attack_direction: Vector2, team_has_ball: bool, ball: Vector2) -> Vector2:
	var target := base
	var role := player.role
	var lateral := clampf((ball.y - field_rect.get_center().y) * 0.22, -62.0, 62.0)
	if team_has_ball:
		match role:
			"forward":
				target += attack_direction * 78.0
				target.y = lerpf(target.y, ball.y + (28.0 if base.y < ball.y else -28.0), 0.24)
			"midfielder":
				target += attack_direction * 28.0
				target.y += lateral * 0.42
			_:
				target -= attack_direction * 24.0
				target.y += lateral * 0.18
	else:
		# Bloco compacto: encurta a distância entre setores e protege o corredor central.
		target += attack_direction * 18.0
		target.y = lerpf(target.y, field_rect.get_center().y + (base.y - field_rect.get_center().y) * 0.72, 0.28)
		if role == "defender":
			target -= attack_direction * 18.0
	return _clamp_player(target)

func _update_teammates(delta: float) -> void:
	var bases: Array[Vector2] = blue_base_positions
	var blue_direction := _blue_attack_direction()
	var blue_chaser := -1
	var nearest := INF
	if possession_side == -1 or possession_side == 2:
		for i in range(blue_team.size()):
			if blue_team[i].sent_off:
				continue
			var d := blue_team[i].position.distance_to(ball_position)
			if d < nearest:
				nearest = d
				blue_chaser = i
	var press_target := ball_position
	if second_defender_press and possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
		press_target = red_team[possession_index].position
		blue_chaser = -1
		nearest = INF
		for i in range(blue_team.size()):
			if blue_team[i].sent_off:
				continue
			var press_distance := blue_team[i].position.distance_to(press_target)
			if press_distance < nearest:
				nearest = press_distance
				blue_chaser = i
	for i in range(blue_team.size()):
		if blue_team[i].sent_off:
			continue
		var target: Vector2 = bases[i] if blue_attacks_right else _mirror_field_position(bases[i])
		if possession_side == 0 or possession_side == 2:
			target = _tactical_support_target(blue_team[i], target, blue_direction, possession_side == 0, ball_position)
		if possession_side == 1 and possession_index == i:
			var blue_goal_x := field_rect.end.x - 90.0 if blue_attacks_right else field_rect.position.x + 90.0
			target = Vector2(blue_goal_x, clampf(blue_team[i].position.y + (field_rect.get_center().y - blue_team[i].position.y) * 0.10, field_rect.position.y + 70.0, field_rect.end.y - 70.0))
			var carrier_direction := (target - blue_team[i].position).normalized()
			if carrier_direction.length_squared() > 0.001:
				blue_carrier_facing = carrier_direction
		elif i == blue_chaser:
			target = press_target if second_defender_press and possession_side == 2 else ball_position
		elif (ball_position.x - field_rect.get_center().x) * blue_direction.x > -210.0:
			target.x += 55.0 * blue_direction.x
		if i != blue_chaser:
			if ball_position.y < 300.0:
				target.y += 25.0
			elif ball_position.y > 420.0:
				target.y -= 25.0
		var move_speed := blue_team[i].effective_speed(AI_SPEED * 0.72)
		if i == blue_chaser:
			move_speed = blue_team[i].effective_speed(AI_SPEED * (1.18 if second_defender_press else 1.0))
		if possession_side == 1 and possession_index == i:
			move_speed = blue_team[i].effective_speed(AI_SPEED * 0.82)
		var previous_position: Vector2 = blue_team[i].position
		blue_team[i].position = TeamMovement.move_player(previous_position, target, move_speed, delta, field_rect, PLAYER_RADIUS)
		blue_team[i].velocity = (blue_team[i].position - previous_position) / maxf(delta, 0.0001)
		_update_ai_stamina(blue_team[i], blue_team[i].position.distance_to(previous_position), delta)
		blue_team[i].challenge_cooldown = maxf(0.0, blue_team[i].challenge_cooldown - delta)
		if i == blue_chaser and possession_side == -1 and blue_team[i].position.distance_to(ball_position) < 25.0 and ball_velocity.length() < maxf(180.0, blue_team[i].reactions * 2.2):
			_set_possession(1, i)
		if possession_side == 1 and possession_index == i:
			_update_carrier_touch(blue_team[i], blue_carrier_facing, delta)
			teammate_decision_timer += delta
			if teammate_decision_timer >= 1.15:
				_teammate_make_decision(i)

func _update_opponents(delta: float) -> void:
	var red_bases: Array[Vector2] = red_base_positions
	var red_direction := _red_attack_direction()
	var nearest_index := 0
	var nearest_distance := INF
	for i in range(red_team.size()):
		if red_team[i].sent_off:
			continue
		var distance := red_team[i].position.distance_to(ball_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if possession_side == 2 and possession_index >= 0:
		nearest_index = possession_index
	for i in range(red_team.size()):
		if red_team[i].sent_off:
			continue
		var target: Vector2 = red_bases[i] if blue_attacks_right else _mirror_field_position(red_bases[i])
		if possession_side == 2 or possession_side == 0:
			target = _tactical_support_target(red_team[i], target, red_direction, possession_side == 2, ball_position)
		if possession_side == 2 and possession_index == i:
			var red_goal_x := field_rect.position.x + 90.0 if blue_attacks_right else field_rect.end.x - 90.0
			target = Vector2(red_goal_x, clampf(red_team[i].position.y + (field_rect.get_center().y - red_team[i].position.y) * 0.10, field_rect.position.y + 70.0, field_rect.end.y - 70.0))
			var carrier_direction := (target - red_team[i].position).normalized()
			if carrier_direction.length_squared() > 0.001:
				red_carrier_facing = carrier_direction
		elif i == nearest_index and possession_side != 2:
			target = ball_position
		elif i != nearest_index and (ball_position.x - field_rect.get_center().x) * red_direction.x < -120.0:
			target.x += 70.0 * red_direction.x
		var move_speed := red_team[i].effective_speed(AI_SPEED * 0.55)
		if i == nearest_index:
			move_speed = red_team[i].effective_speed(AI_SPEED)
		if possession_side == 2 and possession_index == i:
			move_speed = red_team[i].effective_speed(AI_SPEED * 0.78)
		var previous_position: Vector2 = red_team[i].position
		red_team[i].position = TeamMovement.move_player(previous_position, target, move_speed, delta, field_rect, PLAYER_RADIUS)
		red_team[i].velocity = (red_team[i].position - previous_position) / maxf(delta, 0.0001)
		_update_ai_stamina(red_team[i], red_team[i].position.distance_to(previous_position), delta)
		red_team[i].challenge_cooldown = maxf(0.0, red_team[i].challenge_cooldown - delta)
		if i == nearest_index and possession_side == -1 and red_team[i].position.distance_to(ball_position) < 25.0 and ball_velocity.length() < 230.0:
			_set_possession(2, i)
		if possession_side == 2 and possession_index == i:
			_update_carrier_touch(red_team[i], red_carrier_facing, delta)
			opponent_decision_timer += delta
			if not match_clock_running and opponent_decision_timer >= 0.35:
				match_clock_running = true
			if opponent_decision_timer > 1.30:
				_opponent_make_decision(i)

func _teammate_make_decision(index: int) -> void:
	if index < 0 or index >= blue_team.size() or possession_side != 1:
		return
	teammate_decision_timer = 0.0
	var carrier: PlayerAgentData = blue_team[index]
	var goal := Vector2(field_rect.end.x + 18.0 if blue_attacks_right else field_rect.position.x - 18.0, field_rect.get_center().y)
	var distance_to_goal: float = carrier.position.distance_to(goal)
	var pressure := _nearest_opponent_distance(carrier.position)
	if distance_to_goal < 340.0 and pressure > 42.0 and _pass_lane_clear(carrier.position, goal, red_team, 20.0):
		_execute_ai_shot(carrier, goal, blue_attacks_right)
		return
	var target_index := -1
	var target_position: Vector2 = user_player.position
	var best_score := -INF
	var blue_direction := _blue_attack_direction()
	var user_offset: Vector2 = user_player.position - carrier.position
	best_score = user_offset.dot(blue_direction) * 0.55 - absf(user_offset.y) * 0.24 - absf(user_offset.length() - 190.0) * 0.20
	for j in range(blue_team.size()):
		if j == index:
			continue
		var receiver: PlayerAgentData = blue_team[j]
		var offset: Vector2 = receiver.position - carrier.position
		var score: float = offset.dot(blue_direction) * 0.55 - absf(offset.y) * 0.24 - absf(offset.length() - 190.0) * 0.20
		score += 65.0 if _pass_lane_clear(carrier.position, receiver.position, red_team, 27.0) else -90.0
		if score > best_score:
			best_score = score
			target_index = j
			target_position = receiver.position
	if best_score > -INF:
		if offside_exempt_team != 0 and _is_offside(target_position, carrier.position, blue_attacks_right):
			_award_offside(true, target_position)
			return
		offside_exempt_team = -1
		_execute_ai_pass(carrier, target_position, true)
	teammate_decision_timer = 0.0

func _opponent_make_decision(index: int) -> void:
	if index < 0 or index >= red_team.size() or possession_side != 2:
		return
	opponent_decision_timer = 0.0
	var carrier: PlayerAgentData = red_team[index]
	var goal := Vector2(field_rect.position.x - 18.0 if blue_attacks_right else field_rect.end.x + 18.0, field_rect.get_center().y)
	var distance_to_goal: float = carrier.position.distance_to(goal)
	var pressure := user_player.position.distance_to(carrier.position)
	var blue_defenders_for_shot: Array = [user_player]
	blue_defenders_for_shot.append_array(blue_team)
	var shot_lane_open := _pass_lane_clear(carrier.position, goal, blue_defenders_for_shot, 20.0)
	if (distance_to_goal < 410.0 or pressure < 58.0) and shot_lane_open:
		_execute_ai_shot(carrier, goal, not blue_attacks_right)
		return
	var target_index := -1
	var best_score := -INF
	for j in range(red_team.size()):
		if j == index:
			continue
		var receiver = red_team[j]
		var offset: Vector2 = receiver.position - carrier.position
		var blue_defenders: Array = [user_player]
		blue_defenders.append_array(blue_team)
		var score: float = offset.dot(_red_attack_direction()) * 0.55 - absf(offset.y) * 0.24 - absf(offset.length() - 190.0) * 0.20
		score += 65.0 if _pass_lane_clear(carrier.position, receiver.position, blue_defenders, 27.0) else -90.0
		if score > best_score:
			best_score = score
			target_index = j
	if target_index >= 0:
		var target_position: Vector2 = red_team[target_index].position
		if offside_exempt_team != 1 and _is_offside(target_position, carrier.position, not blue_attacks_right):
			_award_offside(false, target_position)
			return
		offside_exempt_team = -1
		_execute_ai_pass(carrier, target_position, false)

func _execute_ai_shot(carrier: PlayerAgentData, goal: Vector2, attacking_right: bool) -> void:
	var direction := (goal - carrier.position).normalized()
	var distance_to_goal := carrier.position.distance_to(goal)
	var attacking_blue := attacking_right == blue_attacks_right
	var keeper: PlayerAgentData = red_keeper if attacking_blue else blue_keeper
	var attacking_goal_x := field_rect.end.x if attacking_right else field_rect.position.x
	var keeper_advanced := absf(keeper.position.x - attacking_goal_x) > 32.0
	var pressure := _nearest_opponent_distance(carrier.position) if attacking_blue else _nearest_blue_distance(carrier.position)
	var shot_skill := (carrier.finishing + carrier.shot_power + carrier.composure) / 3.0
	var style := "PEITO DO PÉ"
	var power := 0.86
	var lift := 0.0
	var curve := 0.0

	if pressure < 48.0:
		style = "BICO"
		power = 0.98
	elif keeper_advanced and distance_to_goal < 300.0 and match_rng.randf() < 0.55:
		style = "CAVADINHA"
		power = 0.72
		lift = 175.0
	elif distance_to_goal > 245.0 and carrier.curve > 69.0 and match_rng.randf() < 0.28:
		style = "TRIVELA"
		power = 0.91
		curve = 95.0 * (-1.0 if carrier.position.y < field_rect.get_center().y else 1.0)
	elif distance_to_goal < 210.0 and carrier.finishing > 66.0 and match_rng.randf() < 0.34:
		style = "CHAPA / FATIADA"
		power = 0.78
		curve = 70.0 * (-1.0 if carrier.position.y < field_rect.get_center().y else 1.0)

	var quality := carrier.technical_factor(shot_skill)
	var error_amount := clampf((1.0 - quality) * 0.22, 0.0, 0.22)
	direction = direction.rotated(match_rng.randf_range(-error_amount, error_amount))
	var shot_speed := KICK_SPEED * power * (0.76 + carrier.technical_factor(carrier.shot_power) * 0.24)
	if attacking_blue:
		blue_shots += 1
	else:
		red_shots += 1
	_release_ball(direction * shot_speed, lift, curve)
	match_message = ("SEU TIME: " if attacking_blue else "ADVERSARIO: ") + style + "!"

func _execute_ai_pass(carrier: PlayerAgentData, receiver_position: Vector2, attacking_right: bool) -> void:
	var offset := receiver_position - carrier.position
	var distance := offset.length()
	var forward_gain := offset.x if attacking_right else -offset.x
	var attacking_blue := attacking_right == blue_attacks_right
	var pressure := _nearest_opponent_distance(carrier.position) if attacking_blue else _nearest_blue_distance(carrier.position)
	var defenders: Array = red_team if attacking_blue else [user_player]
	if not attacking_blue:
		defenders.append_array(blue_team)
	var lane_clear := _pass_lane_clear(carrier.position, receiver_position, defenders, 25.0)
	var pass_mode := 0
	if pressure < 46.0:
		pass_mode = 2 # Rasteiro forte para escapar da pressão.
	elif distance > 270.0:
		pass_mode = 3 # Lançamento por cima.
	elif forward_gain > 78.0 and distance > 100.0:
		pass_mode = 1 # Passe em profundidade.
	elif carrier.curve > 80.0 and match_rng.randf() < 0.14:
		pass_mode = 4 # Passe de efeito.

	var target := receiver_position
	if not lane_clear:
		# Se o corredor estiver congestionado, prioriza um passe rasteiro
		# controlável em vez de forçar um lançamento previsível.
		pass_mode = 0
	if pass_mode == 1:
		var receiver_velocity := Vector2.ZERO
		if attacking_right:
			if receiver_position.distance_squared_to(user_player.position) < 1.0:
				receiver_velocity = user_player.velocity
			else:
				for teammate in blue_team:
					if teammate.position.distance_squared_to(receiver_position) < 1.0:
						receiver_velocity = teammate.velocity
						break
		else:
			for opponent in red_team:
				if opponent.position.distance_squared_to(receiver_position) < 1.0:
					receiver_velocity = opponent.velocity
					break
		target += receiver_velocity * 0.32

	var direction := (target - carrier.position).normalized()
	var attribute := (carrier.short_passing + carrier.vision) * 0.5
	if pass_mode == 1 or pass_mode == 3:
		attribute = (carrier.long_passing + carrier.vision) * 0.5
	elif pass_mode == 4:
		attribute = (carrier.curve + carrier.vision + carrier.short_passing) / 3.0
	var quality := carrier.technical_factor(attribute)
	var error_amount := clampf((1.0 - quality) * 0.15, 0.0, 0.15)
	direction = direction.rotated(match_rng.randf_range(-error_amount, error_amount))
	var speed := PASS_SPEED * quality
	var lift := 0.0
	var curve := 0.0
	var style := "PASSE CURTO"
	match pass_mode:
		1:
			speed = THROUGH_PASS_SPEED * quality
			style = "PASSE EM PROFUNDIDADE"
		2:
			speed = DRIVEN_PASS_SPEED * quality
			style = "PASSE RASTEIRO FORTE"
		3:
			speed = PASS_SPEED * 0.86 * quality
			lift = 165.0
			style = "LANÇAMENTO"
		4:
			speed = PASS_SPEED * 0.92 * quality
			curve = 58.0 * (-1.0 if carrier.position.y < field_rect.get_center().y else 1.0)
			style = "PASSE DE EFEITO"
	if attacking_blue:
		blue_passes += 1
	else:
		red_passes += 1
	_release_ball(direction * speed, lift, curve)
	match_message = ("SEU TIME: " if attacking_blue else "ADVERSARIO: ") + style

func _pass_lane_clear(from_position: Vector2, to_position: Vector2, defenders: Array, clearance: float = 28.0) -> bool:
	# Avalia a distância mínima entre cada defensor e o corredor do passe.
	# A projeção limitada ao segmento evita penalizar defensores atrás do passador.
	var segment := to_position - from_position
	var length_squared := segment.length_squared()
	if length_squared < 1.0:
		return true
	for defender in defenders:
		if defender == null or defender.sent_off:
			continue
		var projection := clampf((defender.position - from_position).dot(segment) / length_squared, 0.0, 1.0)
		var closest_point := from_position + segment * projection
		if defender.position.distance_to(closest_point) < clearance:
			return false
	return true

func _nearest_blue_distance(position: Vector2) -> float:
	var nearest := user_player.position.distance_to(position)
	for teammate in blue_team:
		nearest = minf(nearest, teammate.position.distance_to(position))
	return nearest

func _nearest_opponent_distance(position: Vector2) -> float:
	var nearest := INF
	for opponent in red_team:
		nearest = minf(nearest, position.distance_to(opponent.position))
	return nearest

func _update_ai_stamina(player: PlayerAgentData, moved_distance: float, delta: float) -> void:
	var movement_speed := moved_distance / maxf(delta, 0.0001)
	if movement_speed > 50.0:
		var effort_cost := 0.55 + player.stamina_rating * 0.008
		player.stamina = maxf(0.0, player.stamina - effort_cost * delta)
	else:
		var recovery := 2.8 + player.stamina_rating * 0.025
		player.stamina = minf(player.max_stamina, player.stamina + recovery * delta)
func _goalkeeper_target_y(keeper: PlayerAgentData, is_blue: bool) -> float:
	var center_y := field_rect.get_center().y
	var goal_x := (field_rect.position.x if blue_attacks_right else field_rect.end.x) if is_blue else (field_rect.end.x if blue_attacks_right else field_rect.position.x)
	var direction := _blue_attack_direction() if is_blue else _red_attack_direction()
	var desired_y := clampf(ball_position.y, center_y - 125.0, center_y + 125.0)
	if possession_side == -1 and ball_velocity.dot(-direction) > 80.0 and absf(ball_velocity.x) > 35.0:
		var time_to_line := (goal_x - ball_position.x) / ball_velocity.x
		if time_to_line > 0.0 and time_to_line < 1.8:
			var predicted_y := ball_position.y + ball_velocity.y * time_to_line
			desired_y = lerpf(desired_y, clampf(predicted_y, field_rect.position.y + 55.0, field_rect.end.y - 55.0), 0.82)
	var goal_center := Vector2(goal_x, center_y)
	var ball_to_goal := ball_position - goal_center
	var angle_offset := clampf(ball_to_goal.y * 0.12, -28.0, 28.0)
	desired_y += angle_offset * clampf(keeper.gk_positioning / 99.0, 0.35, 1.0)
	return clampf(lerpf(center_y, desired_y, clampf(keeper.gk_positioning / 99.0, 0.45, 0.96)), center_y - 132.0, center_y + 132.0)

func _update_goalkeepers(delta: float) -> void:
	if penalty_mode:
		_update_penalty_goalkeeper(delta)
		return
	if blue_keeper_has_ball or red_keeper_has_ball:
		if blue_keeper_has_ball and keeper_control_mode:
			keeper_hold_timer += delta
			ball_position = blue_keeper.position + _blue_attack_direction() * 18.0
			ball_velocity = Vector2.ZERO
			if keeper_hold_timer >= 8.0:
				_distribute_blue_keeper_ball(true, false)
			return
		keeper_hold_timer += delta
		if blue_keeper_has_ball:
			ball_position = blue_keeper.position + _blue_attack_direction() * 18.0
		else:
			ball_position = red_keeper.position + _red_attack_direction() * 18.0
		ball_velocity = Vector2.ZERO
		if keeper_hold_timer >= (8.0 if blue_keeper_has_ball else 2.0):
			# Guardar a equipe antes de limpar a posse; caso contrário, o goleiro
			# vermelho acabava usando o atributo de reposição do goleiro azul.
			var blue_distribution := blue_keeper_has_ball
			var outlet := _blue_attack_direction() + Vector2(0.0, -0.18) if blue_distribution else _red_attack_direction() + Vector2(0.0, 0.18)
			var nearest_teammate := Vector2.ZERO
			var nearest_distance := INF
			var roster: Array = blue_team if blue_distribution else red_team
			var keeper_position: Vector2 = blue_keeper.position if blue_distribution else red_keeper.position
			for teammate in roster:
				var d := keeper_position.distance_to(teammate.position)
				if d < nearest_distance:
					nearest_distance = d
					nearest_teammate = teammate.position
			if nearest_distance < INF:
				outlet = (nearest_teammate - keeper_position).normalized()
			var keeper_distribution: float = blue_keeper.gk_kicking if blue_distribution else red_keeper.gk_kicking
			blue_keeper_has_ball = false
			red_keeper_has_ball = false
			keeper_control_mode = false
			keeper_hold_timer = 0.0
			_release_ball(outlet * PASS_SPEED * (0.80 + keeper_distribution / 220.0), 45.0)
			match_message = "GOLEIRO REPÕE A BOLA"
		return
	var center_y := field_rect.get_center().y
	var blue_target_y := _goalkeeper_target_y(blue_keeper, true)
	var red_target_y := _goalkeeper_target_y(red_keeper, false)
	# Cada goleiro se adianta em direção ao campo a partir da própria baliza.
	var blue_direction := _blue_attack_direction()
	var red_direction := _red_attack_direction()
	var blue_goal_x := field_rect.position.x if blue_attacks_right else field_rect.end.x
	var red_goal_x := field_rect.end.x if blue_attacks_right else field_rect.position.x
	var blue_box_distance := absf(ball_position.x - blue_goal_x)
	var red_box_distance := absf(ball_position.x - red_goal_x)
	var ball_near_blue_box := blue_box_distance < 190.0 and absf(ball_position.y - center_y) < 145.0
	var ball_near_red_box := red_box_distance < 190.0 and absf(ball_position.y - center_y) < 145.0
	var blue_step_out := clampf((190.0 - blue_box_distance) * 0.18, 0.0, 32.0) if ball_near_blue_box and possession_side in [-1, 2] else 0.0
	var red_step_out := clampf((190.0 - red_box_distance) * 0.18, 0.0, 32.0) if ball_near_red_box and possession_side in [-1, 0, 1] else 0.0
	var blue_target_x := blue_goal_x + blue_direction.x * (22.0 + blue_step_out)
	var red_target_x := red_goal_x + red_direction.x * (22.0 + red_step_out)
	var keeper_speed_blue := blue_keeper.effective_speed((KEEPER_SPEED + 32.0) * (0.82 + blue_keeper.gk_reflexes / 300.0))
	var keeper_speed_red := red_keeper.effective_speed((KEEPER_SPEED + 32.0) * (0.82 + red_keeper.gk_reflexes / 300.0))
	if not keeper_control_mode:
		blue_keeper.position.y = move_toward(blue_keeper.position.y, blue_target_y, keeper_speed_blue * delta)
		blue_keeper.position.x = move_toward(blue_keeper.position.x, blue_target_x, keeper_speed_blue * delta * 0.65)
	if keeper_rushing and not keeper_control_mode and ball_near_blue_box:
		var rush_target := ball_position + blue_direction * 18.0
		var safe_x := blue_goal_x + blue_direction.x * 105.0
		rush_target.x = clampf(rush_target.x, minf(blue_goal_x, safe_x), maxf(blue_goal_x, safe_x))
		rush_target.y = clampf(rush_target.y, center_y - 135.0, center_y + 135.0)
		blue_keeper.position = blue_keeper.position.move_toward(rush_target, blue_keeper.effective_speed(KEEPER_SPEED * 1.45) * delta)
	red_keeper.position.y = move_toward(red_keeper.position.y, red_target_y, keeper_speed_red * delta)
	red_keeper.position.x = move_toward(red_keeper.position.x, red_target_x, keeper_speed_red * delta * 0.65)
	var blue_goal_side_approach := (blue_attacks_right and ball_velocity.x < 0.0) or (not blue_attacks_right and ball_velocity.x > 0.0)
	var red_goal_side_approach := (blue_attacks_right and ball_velocity.x > 0.0) or (not blue_attacks_right and ball_velocity.x < 0.0)
	if possession_side == -1 and ball_height < 34.0 and blue_goal_side_approach and blue_keeper.position.distance_to(ball_position) < _keeper_save_reach(blue_keeper):
		_keeper_attempt_save(blue_keeper, true)
	elif possession_side == -1 and ball_height < 34.0 and red_goal_side_approach and red_keeper.position.distance_to(ball_position) < _keeper_save_reach(red_keeper):
		_keeper_attempt_save(red_keeper, false)

func _update_penalty_goalkeeper(delta: float) -> void:
	var attacking_direction := _blue_attack_direction() if penalty_team == 0 else _red_attack_direction()
	var defending_blue := penalty_team == 1
	var keeper: PlayerAgentData = blue_keeper if defending_blue else red_keeper
	var goal_line_x := field_rect.position.x if attacking_direction.x > 0.0 else field_rect.end.x
	keeper.position.x = goal_line_x - attacking_direction.x * 8.0
	if penalty_shot_taken:
		var reaction_speed := keeper.effective_speed(KEEPER_SPEED * (0.28 + keeper.gk_reflexes / 180.0 + keeper.penalties / 260.0))
		keeper.position.y = move_toward(keeper.position.y, ball_position.y, reaction_speed * delta)
	else:
		keeper.position.y = move_toward(keeper.position.y, field_rect.get_center().y, keeper.effective_speed(KEEPER_SPEED) * delta)
	keeper.position.y = clampf(keeper.position.y, field_rect.get_center().y - GOAL_HALF_WIDTH + 4.0, field_rect.get_center().y + GOAL_HALF_WIDTH - 4.0)
	if penalty_shot_taken and possession_side == -1 and ball_height < 34.0 and keeper.position.distance_to(ball_position) < _keeper_save_reach(keeper):
		_keeper_attempt_save(keeper, defending_blue)

func _keeper_penalty_factor(keeper: PlayerAgentData) -> float:
	return clampf(keeper.penalties / 99.0, 0.0, 1.0) if penalty_mode and penalty_shot_taken else 0.0

func _keeper_save_reach(keeper: PlayerAgentData) -> float:
	# Reflexos, posicionamento, impulsão e leitura de pênalti ampliam a intervenção.
	var ability := (keeper.gk_reflexes + keeper.gk_positioning + keeper.gk_diving) / 3.0
	var penalty_bonus := _keeper_penalty_factor(keeper) * 11.88
	return 20.0 + ability * 0.13 + penalty_bonus

func _keeper_catch_probability(keeper: PlayerAgentData) -> float:
	var handling_factor: float = clampf(keeper.gk_handling / 99.0, 0.0, 1.0)
	var reflex_factor: float = clampf(keeper.gk_reflexes / 99.0, 0.0, 1.0)
	return clampf(0.25 + handling_factor * 0.34 + reflex_factor * 0.18 + _keeper_penalty_factor(keeper) * 0.18, 0.30, 0.90)

func _keeper_attempt_save(keeper: PlayerAgentData, is_blue: bool) -> void:
	last_touch_team = 0 if is_blue else 1
	var catch_chance := _keeper_catch_probability(keeper)
	if match_rng.randf() <= catch_chance:
		penalty_mode = false
		penalty_team = -1
		penalty_shot_taken = false
		if is_blue:
			blue_saves += 1
		else:
			red_saves += 1
		if is_blue:
			blue_keeper_has_ball = true
			red_keeper_has_ball = false
			keeper_control_mode = true
			user_player.is_controlled = false
			user_player.stop()
			user_player.is_controlled = false
			user_player.stop()
		else:
			red_keeper_has_ball = true
			blue_keeper_has_ball = false
			keeper_control_mode = false
			user_player.is_controlled = true
			keeper_control_mode = false
		keeper_hold_timer = 0.0
		ball_velocity = Vector2.ZERO
		ball_height = 0.0
		ball_vertical_velocity = 0.0
		ball_position = keeper.position + (_blue_attack_direction() if is_blue else _red_attack_direction()) * 18.0
		match_message = "GOLEIRO AGARRA!" if is_blue else "GOLEIRO ADVERSARIO AGARRA!"
	else:
		penalty_mode = false
		penalty_team = -1
		penalty_shot_taken = false
		# Quando não encaixa, os reflexos ainda permitem espalmar a bola para longe.
		var away_direction := _blue_attack_direction() if is_blue else _red_attack_direction()
		var vertical_rebound := signf(ball_position.y - keeper.position.y) * 0.35
		ball_velocity = Vector2(away_direction.x * maxf(150.0, ball_velocity.length() * 0.48), vertical_rebound * 190.0)
		ball_position = keeper.position + away_direction * 24.0
		match_message = "GOLEIRO ESPALMA!" if is_blue else "GOLEIRO ADVERSARIO ESPALMA!"

func _update_carrier_touch(carrier: PlayerAgentData, direction: Vector2, delta: float) -> void:
	if carrier == null:
		return
	var heading := direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	carrier.dribble_touch_timer = maxf(0.0, carrier.dribble_touch_timer - delta)
	var carrier_speed := carrier.velocity.length()
	if carrier_speed < 28.0:
		# Ao desacelerar, a bola perde velocidade por atrito e fica jogável perto do pé.
		ball_velocity = ball_velocity.move_toward(Vector2.ZERO, BALL_FRICTION * 1.8 * delta)
		return
	if carrier.dribble_touch_timer > 0.0:
		return

	# Cada toque projeta a bola para a passada seguinte; ela percorre o espaço
	# livre entre toques em vez de ser reposicionada a cada frame.
	var movement_direction := carrier.velocity.normalized()
	var touch_direction := (heading * 0.62 + movement_direction * 0.38).normalized()
	var sprint_extension := clampf((carrier_speed - 190.0) / 45.0, 0.0, 5.0)
	var touch_distance := PLAYER_RADIUS + BALL_RADIUS + 4.0 + sprint_extension
	var touch_target := carrier.position + touch_direction * touch_distance
	var to_target := touch_target - ball_position
	if to_target.length() > 52.0:
		# Um toque de recuperação ainda é possível se a bola não escapou do alcance.
		ball_position = carrier.position + touch_direction * (PLAYER_RADIUS + BALL_RADIUS + 2.0)
		to_target = touch_target - ball_position
	var control_quality := carrier.technical_factor((carrier.ball_control + carrier.dribbling + carrier.agility) / 3.0)
	var touch_speed := clampf(carrier_speed * (0.55 + control_quality * 0.15), 90.0, 220.0)
	if to_target.length_squared() > 0.1:
		ball_velocity = to_target.normalized() * touch_speed + carrier.velocity * 0.10
	else:
		ball_velocity = carrier.velocity * 0.45
	carrier.dribble_touch_timer = clampf(0.23 - carrier.dribbling * 0.00065, 0.14, 0.21)

func _drop_carrier_possession() -> void:
	if possession_side == 0 or possession_side == 1:
		last_touch_team = 0
	elif possession_side == 2:
		last_touch_team = 1
	possession_side = -1
	possession_index = -1
	opponent_decision_timer = 0.0
	teammate_decision_timer = 0.0
	match_message = "BOLA ESCAPA DO PÉ"

func _update_ball(delta: float) -> void:
	if blue_keeper_has_ball:
		ball_position = blue_keeper.position + _blue_attack_direction() * 18.0
		ball_velocity = Vector2.ZERO
		return
	if red_keeper_has_ball:
		ball_position = red_keeper.position + _red_attack_direction() * 18.0
		ball_velocity = Vector2.ZERO
		return

	var physics_state := BallPhysics.integrate(
		ball_position, ball_velocity, ball_height, ball_vertical_velocity,
		delta, field_rect, BALL_RADIUS, GOAL_HALF_WIDTH, BALL_FRICTION
	)
	ball_position = physics_state.position
	ball_velocity = physics_state.velocity
	ball_height = physics_state.height
	ball_vertical_velocity = physics_state.vertical_velocity
	var out_type: String = str(physics_state.get("out_type", ""))
	if not out_type.is_empty():
		_handle_out_of_play(out_type)
		return
	if absf(ball_curve) > 0.1 and ball_velocity.length_squared() > 1.0:
		ball_velocity += ball_velocity.orthogonal().normalized() * ball_curve * delta
		ball_curve = move_toward(ball_curve, 0.0, 24.0 * delta)

	# A posse só permanece se o atleta ainda consegue alcançar a bola.
	var carrier: PlayerAgentData = null
	if possession_side == 0:
		carrier = user_player
	elif possession_side == 1 and possession_index >= 0 and possession_index < blue_team.size():
		carrier = blue_team[possession_index]
	elif possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
		carrier = red_team[possession_index]
	if carrier != null and ball_height < 18.0 and carrier.position.distance_to(ball_position) > 58.0:
		_drop_carrier_possession()

func _resolve_ball_reception() -> void:
	if possession_side != -1 or ball_height > 18.0 or blue_keeper_has_ball or red_keeper_has_ball:
		return
	var ball_speed := ball_velocity.length()
	var best_distance := INF
	var best_player: PlayerAgentData = null
	var best_side := -1
	var best_index := -1
	var control_radius := 30.0
	var user_distance := user_player.position.distance_to(ball_position)
	if user_distance < control_radius + user_player.ball_control * 0.13 and user_distance < best_distance:
		best_distance = user_distance
		best_player = user_player
		best_side = 0
		best_index = -1
	for i in range(blue_team.size()):
		var player: PlayerAgentData = blue_team[i]
		if player.sent_off:
			continue
		var distance := player.position.distance_to(ball_position)
		var reach := control_radius + player.ball_control * 0.13
		if distance < reach and distance < best_distance:
			best_distance = distance
			best_player = player
			best_side = 1
			best_index = i
	for i in range(red_team.size()):
		var player: PlayerAgentData = red_team[i]
		if player.sent_off:
			continue
		var distance := player.position.distance_to(ball_position)
		var reach := control_radius + player.ball_control * 0.10
		if distance < reach and distance < best_distance:
			best_distance = distance
			best_player = player
			best_side = 2
			best_index = i
	if best_player == null:
		return
	var control_quality := best_player.technical_factor((best_player.ball_control + best_player.reactions + best_player.balance) / 3.0)
	var max_control_speed := 250.0 + control_quality * 250.0
	if ball_speed > max_control_speed:
		# Domínio imperfeito: o atleta amortece a bola em vez de simplesmente ignorá-la.
		var touch_factor := clampf(0.22 + control_quality * 0.38, 0.22, 0.60)
		ball_velocity *= touch_factor
		ball_position = best_player.position + (ball_position - best_player.position).normalized() * (PLAYER_RADIUS + BALL_RADIUS + 1.0)
		return
	if best_distance < INF:
		_set_possession(best_side, best_index)
		if best_side == 0:
			facing = ball_velocity.normalized() if ball_speed > 15.0 else facing
		elif best_side == 1:
			blue_carrier_facing = ball_velocity.normalized() if ball_speed > 15.0 else blue_carrier_facing
		else:
			red_carrier_facing = ball_velocity.normalized() if ball_speed > 15.0 else red_carrier_facing
		match_message = "DOMÍNIO!" if best_side == 0 else ("SEU TIME DOMINA" if best_side == 1 else "ADVERSÁRIO DOMINA")

func _resolve_ball_challenges(_delta: float) -> void:
	if possession_side == 0:
		_resolve_red_carrier_challenge(user_player)
	elif possession_side == 1 and possession_index >= 0 and possession_index < blue_team.size():
		_resolve_red_carrier_challenge(blue_team[possession_index])
	elif possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
		if _resolve_blue_carrier_challenge(red_team[possession_index]):
			return
		if not user_player.sent_off and user_player.position.distance_to(red_team[possession_index].position) < 22.0 and red_team[possession_index].position.distance_to(ball_position) < 38.0 and tackle_cooldown <= 0.0:
			var pressure := (user_player.position - red_team[possession_index].position).normalized()
			if pressure.dot(facing) > 0.55 and is_containing:
				_set_possession(-1, -1)
				ball_position = red_team[possession_index].position
				ball_velocity = pressure * 90.0
				match_message = "PRESSÃO: BOLA SOLTA!"

func _resolve_red_carrier_challenge(carrier: PlayerAgentData) -> void:
	# Apenas o defensor elegivel mais proximo disputa a bola neste instante.
	var defender_index := -1
	var best_distance := 34.0
	for i in range(red_team.size()):
		var candidate: PlayerAgentData = red_team[i]
		if candidate.sent_off or candidate.challenge_cooldown > 0.0:
			continue
		var distance := candidate.position.distance_to(carrier.position)
		if distance < best_distance:
			best_distance = distance
			defender_index = i
	if defender_index < 0:
		return
	var defender: PlayerAgentData = red_team[defender_index]
	defender.challenge_cooldown = 0.82
	var defensive_skill: float = (defender.standing_tackle + defender.defensive_awareness + defender.aggression) / 3.0
	var ball_protection: float = (carrier.ball_control + carrier.composure + carrier.strength) / 3.0
	var ball_access := defender.position.distance_to(ball_position) < 46.0
	var foul_chance := clampf(0.012 + defender.aggression / 1800.0 + maxf(0.0, defensive_skill - ball_protection) / 1100.0, 0.01, 0.075)
	if ball_access and match_rng.randf() < foul_chance:
		fouls_red += 1
		_issue_card(defender, true, false)
		_award_foul(0, carrier.position, "FALTA! TIRO LIVRE AZUL", blue_attacks_right)
		return
	var tackle_chance := 0.58 + (defensive_skill - ball_protection) / 230.0
	if ball_access and match_rng.randf() < clampf(tackle_chance, 0.18, 0.72):
		red_tackles += 1
		_set_possession(2, defender_index)
		match_message = "ADVERSARIO DESARMA!"

func _resolve_blue_carrier_challenge(carrier: PlayerAgentData) -> bool:
	# Inclui o atleta controlado; antes ele ficava fora da disputa automática.
	var defender: PlayerAgentData = null
	var defender_index := -1
	var best_distance := 34.0
	var user_distance := user_player.position.distance_to(carrier.position)
	if not user_player.sent_off and user_player.challenge_cooldown <= 0.0 and user_distance < best_distance:
		best_distance = user_distance
		defender = user_player
	for i in range(blue_team.size()):
		var candidate: PlayerAgentData = blue_team[i]
		if candidate.sent_off or candidate.challenge_cooldown > 0.0:
			continue
		var distance := candidate.position.distance_to(carrier.position)
		if distance < best_distance:
			best_distance = distance
			defender = candidate
			defender_index = i
	if defender == null:
		return false
	defender.challenge_cooldown = 0.82
	var defensive_skill: float = (defender.standing_tackle + defender.defensive_awareness + defender.aggression) / 3.0
	var ball_protection: float = (carrier.ball_control + carrier.composure + carrier.strength) / 3.0
	var ball_access := defender.position.distance_to(ball_position) < 46.0
	var foul_chance := clampf(0.012 + defender.aggression / 1800.0 + maxf(0.0, defensive_skill - ball_protection) / 1100.0, 0.01, 0.075)
	if ball_access and match_rng.randf() < foul_chance:
		fouls_blue += 1
		_issue_card(defender, false, false)
		_award_foul(1, carrier.position, "FALTA! TIRO LIVRE VERMELHO", not blue_attacks_right)
		return true
	var tackle_chance := 0.58 + (defensive_skill - ball_protection) / 230.0
	if ball_access and match_rng.randf() < clampf(tackle_chance, 0.18, 0.72):
		blue_tackles += 1
		if defender == user_player:
			_set_possession(0, -1)
			ball_position = user_player.position + facing * 20.0
		else:
			_set_possession(1, defender_index)
		match_message = "SEU TIME DESARMA!"
		return true
	return false

func _handle_out_of_play(out_type: String) -> void:
	penalty_mode = false
	penalty_team = -1
	penalty_shot_taken = false
	var decision := MatchRules.restart_decision(out_type, last_touch_team, blue_attacks_right)
	var restart_team: int = int(decision["team"])
	var restart_kind: String = str(decision["kind"])
	var center := field_rect.get_center()
	var restart_position := center

	match restart_kind:
		"THROW_IN":
			throw_ins += 1
			restart_position.x = clampf(ball_position.x, field_rect.position.x + 35.0, field_rect.end.x - 35.0)
			restart_position.y = field_rect.position.y + 8.0 if ball_position.y < center.y else field_rect.end.y - 8.0
		"CORNER":
			corners += 1
			restart_position.x = field_rect.position.x + 9.0 if out_type == "left_goal_line" else field_rect.end.x - 9.0
			restart_position.y = field_rect.position.y + 9.0 if ball_position.y < center.y else field_rect.end.y - 9.0
		"GOAL_KICK":
			goal_kicks += 1
			restart_position.x = field_rect.position.x + 72.0 if out_type == "left_goal_line" else field_rect.end.x - 72.0
			restart_position.y = center.y

	_give_restart_possession(restart_team, restart_position, restart_kind)
	offside_exempt_team = restart_team if restart_kind == "THROW_IN" or restart_kind == "CORNER" or restart_kind == "GOAL_KICK" else -1
	match_message = ("LATERAL" if restart_kind == "THROW_IN" else ("ESCANTEIO" if restart_kind == "CORNER" else "TIRO DE META")) + (" AZUL" if restart_team == 0 else " VERMELHO")

func _give_restart_possession(restart_team: int, restart_position: Vector2, restart_kind: String = "") -> void:
	match_clock_running = false
	if restart_kind == "GOAL_KICK":
		var defending_left := restart_position.x < field_rect.get_center().x
		if restart_team == 0:
			var own_goal_x := field_rect.position.x if blue_attacks_right else field_rect.end.x
			blue_keeper.position = Vector2(own_goal_x + (72.0 if blue_attacks_right else -72.0), field_rect.get_center().y)
			blue_keeper.stop()
			blue_keeper_has_ball = true
			red_keeper_has_ball = false
			keeper_control_mode = true
		else:
			var own_goal_x := field_rect.end.x if blue_attacks_right else field_rect.position.x
			red_keeper.position = Vector2(own_goal_x - (72.0 if blue_attacks_right else -72.0), field_rect.get_center().y)
			red_keeper.stop()
			red_keeper_has_ball = true
			blue_keeper_has_ball = false
		keeper_hold_timer = 0.0
		possession_side = -1
		possession_index = -1
		ball_position = blue_keeper.position if restart_team == 0 else red_keeper.position
		ball_velocity = Vector2.ZERO
		ball_height = 0.0
		ball_vertical_velocity = 0.0
		return
	if restart_team == 0:
		var nearest_blue := -1
		var nearest_distance := user_player.position.distance_squared_to(restart_position)
		for i in range(blue_team.size()):
			var candidate_distance: float = blue_team[i].position.distance_squared_to(restart_position)
			if candidate_distance < nearest_distance:
				nearest_distance = candidate_distance
				nearest_blue = i
		if nearest_blue < 0:
			user_player.position = restart_position
			user_player.stop()
			facing = _blue_attack_direction()
			_set_possession(0, -1)
		else:
			blue_team[nearest_blue].position = restart_position
			blue_team[nearest_blue].velocity = Vector2.ZERO
			blue_carrier_facing = _blue_attack_direction()
			_set_possession(1, nearest_blue)
	else:
		var nearest_red := 0
		var nearest_red_distance := INF
		for i in range(red_team.size()):
			var candidate_distance: float = red_team[i].position.distance_squared_to(restart_position)
			if candidate_distance < nearest_red_distance:
				nearest_red_distance = candidate_distance
				nearest_red = i
		red_team[nearest_red].position = restart_position
		red_team[nearest_red].velocity = Vector2.ZERO
		red_carrier_facing = _red_attack_direction()
		_set_possession(2, nearest_red)

	ball_position = restart_position
	ball_velocity = Vector2.ZERO
	ball_height = 0.0
	ball_vertical_velocity = 0.0

func _is_offside(receiver_position: Vector2, ball_origin: Vector2, attacking_right: bool) -> bool:
	var defenders: Array[Vector2] = []
	var attacking_blue := attacking_right == blue_attacks_right
	if attacking_blue:
		for defender in red_team:
			defenders.append(defender.position)
		defenders.append(red_keeper.position)
	else:
		defenders.append(user_player.position)
		for defender in blue_team:
			defenders.append(defender.position)
		defenders.append(blue_keeper.position)
	return MatchRules.is_offside(receiver_position, ball_origin, defenders, attacking_right, field_rect.get_center().x)

func _award_offside(attacking_right: bool, offside_position: Vector2) -> void:
	offsides += 1
	free_kicks += 1
	offside_exempt_team = -1
	var attacking_blue := attacking_right == blue_attacks_right
	var defending_team := 1 if attacking_blue else 0
	_give_restart_possession(defending_team, _clamp_player(offside_position))
	match_message = "IMPEDIMENTO! TIRO LIVRE INDIRETO " + ("VERMELHO" if defending_team == 1 else "AZUL")

func _issue_card(player: PlayerAgentData, is_red_team: bool, severe: bool) -> void:
	if player.sent_off:
		return
	var direct_red := severe and match_rng.randf() < 0.10
	if direct_red:
		player.sent_off = true
	else:
		player.yellow_cards += 1
		if player.yellow_cards >= 2:
			player.sent_off = true
	if player.sent_off:
		if is_red_team:
			red_cards_red += 1
		else:
			red_cards_blue += 1
		match_message = "CARTAO VERMELHO! JOGADOR EXPULSO"
		player.stop()
		player.position = Vector2(-100.0, -100.0)
		var was_carrier := player == user_player and possession_side == 0
		if is_red_team and possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
			was_carrier = red_team[possession_index] == player
		elif not is_red_team and possession_side == 1 and possession_index >= 0 and possession_index < blue_team.size():
			was_carrier = blue_team[possession_index] == player
		if was_carrier:
			_set_possession(-1, -1)
	else:
		if is_red_team:
			yellow_cards_red += 1
		else:
			yellow_cards_blue += 1
		match_message = "CARTAO AMARELO!"

func _award_foul(restart_team: int, foul_position: Vector2, message: String, attacking_right: bool) -> void:
	if MatchRules.is_penalty_area(foul_position, attacking_right, field_rect):
		if restart_team == 0:
			penalties_awarded_blue += 1
		else:
			penalties_awarded_red += 1
		_setup_penalty(restart_team)
		return
	_award_free_kick(restart_team, foul_position, message)

func _award_penalty(team: int) -> void:
	if team == 0:
		penalties_awarded_blue += 1
	else:
		penalties_awarded_red += 1
	_setup_penalty(team)

func _setup_penalty(team: int) -> void:
	penalty_mode = true
	penalty_team = team
	blue_keeper_has_ball = false
	red_keeper_has_ball = false
	keeper_control_mode = false
	user_player.is_controlled = true
	keeper_hold_timer = 0.0
	opponent_decision_timer = 0.0
	teammate_decision_timer = 0.0
	offside_exempt_team = -1
	penalty_shot_taken = false
	penalty_elapsed = 0.0
	penalty_aim_y = 0.0
	penalty_kicker_index = -1
	var attack_direction := _blue_attack_direction() if team == 0 else _red_attack_direction()
	var goal_line_x := field_rect.end.x if attack_direction.x > 0.0 else field_rect.position.x
	var spot := Vector2(goal_line_x - attack_direction.x * 170.0, field_rect.get_center().y)
	var defending_keeper: PlayerAgentData = red_keeper if team == 0 else blue_keeper
	defending_keeper.position = Vector2(goal_line_x - attack_direction.x * 8.0, field_rect.get_center().y)
	defending_keeper.stop()
	for athlete in blue_team:
		athlete.stop()
	for athlete in red_team:
		athlete.stop()
	user_player.stop()
	if team == 0:
		user_player.position = spot - attack_direction * 28.0
		facing = attack_direction
		_set_possession(0, -1)
	else:
		var best_index := 0
		var best_score := -INF
		for i in range(red_team.size()):
			var candidate: PlayerAgentData = red_team[i]
			var score: float = candidate.penalties * 0.65 + candidate.finishing * 0.35
			if score > best_score:
				best_score = score
				best_index = i
		penalty_kicker_index = best_index
		red_team[best_index].position = spot - attack_direction * 28.0
		red_carrier_facing = attack_direction
		_set_possession(2, best_index)
	ball_position = spot
	ball_velocity = Vector2.ZERO
	ball_height = 0.0
	ball_vertical_velocity = 0.0
	ball_curve = 0.0
	match_message = "PENALTI! AZUL" if team == 0 else "PENALTI! VERMELHO"

func _take_penalty(shooter: PlayerAgentData, attack_direction: Vector2, aim_y: float, team: int) -> void:
	if not penalty_mode or penalty_shot_taken or team != penalty_team:
		return
	var quality := shooter.technical_factor(shooter.penalties)
	var aim_error := (1.0 - quality) * 0.48
	var target_y := field_rect.get_center().y + clampf(aim_y, -0.65, 0.65) * 42.0
	target_y += match_rng.randf_range(-aim_error, aim_error) * 42.0
	var target_x := field_rect.end.x if attack_direction.x > 0.0 else field_rect.position.x
	var direction := (Vector2(target_x + attack_direction.x * 8.0, target_y) - ball_position).normalized()
	var power_quality := shooter.technical_factor(shooter.shot_power)
	var speed := 520.0 + power_quality * 80.0
	penalty_shot_taken = true
	if team == 0:
		blue_shots += 1
	else:
		red_shots += 1
	_release_ball(direction * speed, 0.0)
	match_message = "COBRANÇA DE PÊNALTI!"

func _update_user_penalty_input(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var controller := not pads.is_empty()
	var pad := pads[0] if controller else -1
	var aim_input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if controller:
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.18:
			aim_input = stick.limit_length(1.0)
	var keys_y := float(_key_down(KEY_S)) - float(_key_down(KEY_W))
	if absf(keys_y) > 0.0:
		aim_input.y = keys_y
	penalty_aim_y = clampf(penalty_aim_y + aim_input.y * delta * 0.75, -0.65, 0.65)
	var shoot_pressed := _key_just_pressed(KEY_I) or (controller and _pad_button_just_pressed(pad, JOY_BUTTON_B))
	if shoot_pressed:
		_take_penalty(user_player, _blue_attack_direction(), penalty_aim_y, 0)

func _execute_ai_penalty() -> void:
	if not penalty_mode or penalty_shot_taken or penalty_team != 1 or penalty_kicker_index < 0:
		return
	var shooter: PlayerAgentData = red_team[penalty_kicker_index]
	var aim := -0.48 if shooter.penalties > 78.0 and match_rng.randf() < 0.5 else 0.48
	_take_penalty(shooter, _red_attack_direction(), aim, 1)

func _award_free_kick(restart_team: int, foul_position: Vector2, message: String) -> void:
	free_kicks += 1
	penalty_mode = false
	penalty_team = -1
	penalty_shot_taken = false
	offside_exempt_team = -1
	_give_restart_possession(restart_team, _clamp_player(foul_position))
	match_message = message

func _check_goal() -> void:
	var center_y := field_rect.get_center().y
	var crossed_left := ball_height < 24.0 and ball_position.x < field_rect.position.x - BALL_RADIUS and absf(ball_position.y - center_y) <= GOAL_HALF_WIDTH - BALL_RADIUS
	var crossed_right := ball_height < 24.0 and ball_position.x > field_rect.end.x + BALL_RADIUS and absf(ball_position.y - center_y) <= GOAL_HALF_WIDTH - BALL_RADIUS
	if not crossed_left and not crossed_right:
		return
	var blue_scored := (crossed_right and blue_attacks_right) or (crossed_left and not blue_attacks_right)
	if blue_scored:
		blue_score += 1
		_reset_after_goal("GOL DO SEU TIME!", 1)
	else:
		red_score += 1
		_reset_after_goal("GOL DO ADVERSARIO!", 0)

func _setup_kickoff(kickoff_team: int) -> void:
	# Reposiciona os 22 atletas sem recriar objetos: preserva atributos e fôlego.
	penalty_mode = false
	penalty_team = -1
	penalty_shot_taken = false
	penalty_elapsed = 0.0
	penalty_aim_y = 0.0
	penalty_kicker_index = -1
	var blue_direction := _blue_attack_direction()
	var red_direction := _red_attack_direction()
	for i in range(blue_team.size()):
		blue_team[i].position = blue_base_positions[i] if blue_attacks_right else _mirror_field_position(blue_base_positions[i])
		blue_team[i].stop()
		blue_team[i].challenge_cooldown = 0.0
	for i in range(red_team.size()):
		red_team[i].position = red_base_positions[i] if blue_attacks_right else _mirror_field_position(red_base_positions[i])
		red_team[i].stop()
		red_team[i].challenge_cooldown = 0.0
	user_player.position = Vector2(570.0, 360.0) if blue_attacks_right else _mirror_field_position(Vector2(570.0, 360.0))
	user_player.stop()
	var center := field_rect.get_center()
	var blue_keeper_x := field_rect.position.x + 25.0 if blue_attacks_right else field_rect.end.x - 25.0
	var red_keeper_x := field_rect.end.x - 25.0 if blue_attacks_right else field_rect.position.x + 25.0
	blue_keeper.position = Vector2(blue_keeper_x, center.y)
	blue_keeper.stop()
	red_keeper.position = Vector2(red_keeper_x, center.y)
	red_keeper.stop()
	blue_keeper_has_ball = false
	red_keeper_has_ball = false
	keeper_control_mode = false
	user_player.is_controlled = true
	keeper_rushing = false
	is_containing = false
	is_jockeying = false
	second_defender_press = false
	keeper_hold_timer = 0.0
	opponent_decision_timer = 0.0
	teammate_decision_timer = 0.0
	tackle_cooldown = 0.0
	slide_timer = 0.0
	facing = blue_direction
	match_clock_running = false
	offside_exempt_team = -1
	blue_carrier_facing = blue_direction
	red_carrier_facing = red_direction
	last_touch_team = -1
	ball_position = center
	ball_velocity = Vector2.ZERO
	ball_height = 0.0
	ball_vertical_velocity = 0.0
	ball_curve = 0.0
	if kickoff_team == 0:
		for athlete in red_team:
			athlete.position.x = maxf(athlete.position.x, center.x + 112.0) if blue_attacks_right else minf(athlete.position.x, center.x - 112.0)
		user_player.position = center - blue_direction * 22.0
		_set_possession(0, -1)
	else:
		for athlete in blue_team:
			athlete.position.x = minf(athlete.position.x, center.x - 112.0) if blue_attacks_right else maxf(athlete.position.x, center.x + 112.0)
		user_player.position = center - blue_direction * 112.0
		red_team[0].position = center - red_direction * 22.0
		_set_possession(2, 0)

func _reset_after_goal(message: String, kickoff_team: int) -> void:
	_setup_kickoff(kickoff_team)
	match_message = message

func _set_possession(side: int, index: int) -> void:
	if side == 1 and index >= 0 and index < blue_team.size():
		_assign_control_to_blue_index(index)
		side = 0
		index = -1
	elif side == 2 and index >= 0 and index < red_team.size():
		_select_nearest_blue_defender(red_team[index].position)
	if side == 0 or side == 1:
		last_touch_team = 0
	elif side == 2:
		last_touch_team = 1
	ball_curve = 0.0
	possession_side = side
	possession_index = index
	if side == 0:
		user_player.dribble_touch_timer = 0.0
	elif side == 1 and index >= 0 and index < blue_team.size():
		blue_team[index].dribble_touch_timer = 0.0
	elif side == 2 and index >= 0 and index < red_team.size():
		red_team[index].dribble_touch_timer = 0.0
	ball_velocity = Vector2.ZERO
	ball_height = 0.0
	ball_vertical_velocity = 0.0
	opponent_decision_timer = 0.0
	teammate_decision_timer = 0.0

func _release_ball(velocity: Vector2, lift: float = 0.0, curve: float = 0.0) -> void:
	if possession_side == 0 or possession_side == 1:
		last_touch_team = 0
	elif possession_side == 2:
		last_touch_team = 1
	ball_curve = curve
	match_clock_running = true
	possession_side = -1
	possession_index = -1
	ball_velocity = velocity
	ball_height = 0.0
	ball_vertical_velocity = lift
	opponent_decision_timer = 0.0

func _assign_control_to_blue_index(index: int) -> void:
	if index < 0 or index >= blue_team.size() or blue_team[index].sent_off:
		return
	var previous: PlayerAgentData = user_player
	var selected: PlayerAgentData = blue_team[index]
	user_player = selected
	blue_team[index] = previous
	user_player.is_controlled = true
	blue_team[index].is_controlled = false
	selected_blue_index = index
	keeper_control_mode = false
	if user_player.velocity.length_squared() > 1.0:
		facing = user_player.velocity.normalized()
	match_message = "CONTROLE AUTOMÁTICO: SEU COMPANHEIRO"

func _select_nearest_blue_defender(target_position: Vector2) -> void:
	# Mantem o atleta atual se ele ja for o defensor elegivel mais proximo.
	var current_distance := user_player.position.distance_squared_to(target_position) if not user_player.sent_off else INF
	var best_index := -1
	var best_distance := current_distance
	for i in range(blue_team.size()):
		var defender: PlayerAgentData = blue_team[i]
		if defender.sent_off:
			continue
		var distance := defender.position.distance_squared_to(target_position)
		if distance < best_distance:
			best_distance = distance
			best_index = i
	if best_index >= 0:
		_assign_control_to_blue_index(best_index)
	match_message = "DEFENDA: JOGADOR MAIS PRÓXIMO"

func _switch_controlled_player() -> void:
	if blue_team.is_empty():
		return
	# Seleciona o companheiro mais próximo da bola, como a troca defensiva do FC.
	var target_position := ball_position
	if possession_side == 2 and possession_index >= 0 and possession_index < red_team.size():
		target_position = red_team[possession_index].position
	var best_index := -1
	var best_distance := INF
	for i in range(blue_team.size()):
		if blue_team[i].sent_off:
			continue
		var distance := blue_team[i].position.distance_squared_to(target_position)
		if distance < best_distance:
			best_distance = distance
			best_index = i
	keeper_control_mode = false
	if best_index < 0:
		return
	selected_blue_index = best_index
	# Se o atleta escolhido já conduz a bola, a posse acompanha a entidade para o controle do usuário.
	var previous_player: PlayerAgentData = user_player
	var selected_player: PlayerAgentData = blue_team[best_index]
	user_player = selected_player
	blue_team[best_index] = previous_player
	user_player.is_controlled = true
	blue_team[best_index].is_controlled = false
	if possession_side == 1 and possession_index == best_index:
		possession_side = 0
		possession_index = -1
	if user_player.velocity.length_squared() > 1.0:
		facing = user_player.velocity.normalized()
	match_message = "CONTROLE: JOGADOR MAIS PRÓXIMO"

func _resolve_player_spacing(_delta: float) -> void:
	# Só atletas ativos entram na separação; expulsos permanecem fora do campo.
	var actors: Array[PlayerAgentData] = []
	if not user_player.sent_off:
		actors.append(user_player)
	actors.append(blue_keeper)
	actors.append(red_keeper)
	for athlete in blue_team:
		if not athlete.sent_off:
			actors.append(athlete)
	for athlete in red_team:
		if not athlete.sent_off:
			actors.append(athlete)
	var positions: Array[Vector2] = []
	for actor in actors:
		positions.append(actor.position)
	for i in range(positions.size()):
		for j in range(i + 1, positions.size()):
			var offset: Vector2 = positions[j] - positions[i]
			var distance := offset.length()
			var minimum_distance := PLAYER_RADIUS * 2.0 + 2.0
			if distance < minimum_distance:
				var separation := offset.normalized() if distance > 0.001 else Vector2.RIGHT.rotated(float(i * 7 + j * 13) * 0.37)
				var push := separation * ((minimum_distance - distance) * 0.5)
				positions[i] -= push
				positions[j] += push
	for i in range(actors.size()):
		actors[i].position = _clamp_player(positions[i])

func _clamp_player(position: Vector2) -> Vector2:
	return Vector2(clampf(position.x, field_rect.position.x + PLAYER_RADIUS, field_rect.end.x - PLAYER_RADIUS), clampf(position.y, field_rect.position.y + PLAYER_RADIUS, field_rect.end.y - PLAYER_RADIUS))

func _draw() -> void:
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport), BACKGROUND, true)
	draw_rect(field_rect, FIELD, true)
	var stripe_height := field_rect.size.y / 12.0
	for stripe in range(12):
		if stripe % 2 == 0:
			draw_rect(Rect2(Vector2(field_rect.position.x, field_rect.position.y + stripe * stripe_height), Vector2(field_rect.size.x, stripe_height)), Color(0.02, 0.06, 0.03, 0.07), true)
	draw_rect(field_rect, LINE, false, 3.0)
	var center := field_rect.get_center()
	draw_line(Vector2(center.x, field_rect.position.y), Vector2(center.x, field_rect.end.y), LINE, 2.0)
	draw_arc(center, 75.0, 0.0, TAU, 64, LINE, 2.0)
	draw_circle(center, 4.0, LINE)
	draw_rect(Rect2(Vector2(field_rect.position.x, center.y - 115.0), Vector2(115.0, 230.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.end.x - 115.0, center.y - 115.0), Vector2(115.0, 230.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.position.x, center.y - 55.0), Vector2(35.0, 110.0)), LINE, false, 2.0)
	draw_rect(Rect2(Vector2(field_rect.end.x - 35.0, center.y - 55.0), Vector2(35.0, 110.0)), LINE, false, 2.0)
	draw_circle(Vector2(field_rect.position.x + 170.0, center.y), 3.5, LINE)
	draw_circle(Vector2(field_rect.end.x - 170.0, center.y), 3.5, LINE)
	draw_arc(Vector2(field_rect.position.x + 115.0, center.y), 75.0, -0.95, 0.95, 24, LINE, 2.0)
	draw_arc(Vector2(field_rect.end.x - 115.0, center.y), 75.0, PI - 0.95, PI + 0.95, 24, LINE, 2.0)
	draw_rect(Rect2(Vector2(field_rect.position.x - 18.0, center.y - GOAL_HALF_WIDTH), Vector2(18.0, GOAL_HALF_WIDTH * 2.0)), Color.WHITE, false, 4.0)
	draw_rect(Rect2(Vector2(field_rect.end.x, center.y - GOAL_HALF_WIDTH), Vector2(18.0, GOAL_HALF_WIDTH * 2.0)), Color.WHITE, false, 4.0)
	for teammate in blue_team:
		_draw_player(teammate.position, BLUE, false, teammate.shirt_number, teammate.velocity)
	for opponent in red_team:
		_draw_player(opponent.position, RED, false, opponent.shirt_number, opponent.velocity)
	_draw_player(blue_keeper.position, Color("#7bdff2"), false, blue_keeper.shirt_number, blue_keeper.velocity)
	_draw_player(red_keeper.position, Color("#ffd166"), false, red_keeper.shirt_number, red_keeper.velocity)
	_draw_player(user_player.position, BLUE, true, user_player.shirt_number, user_player.velocity)
	var shadow_radius := BALL_RADIUS + 2.0 + clampf(ball_height * 0.004, 0.0, 4.0)
	var shadow_alpha := clampf(0.34 - ball_height * 0.0012, 0.08, 0.34)
	draw_circle(ball_position + Vector2(1.0, 4.0), shadow_radius, Color(0.04, 0.07, 0.05, shadow_alpha))
	var rendered_ball_position := ball_position - Vector2(0.0, ball_height)
	draw_circle(rendered_ball_position, BALL_RADIUS + 1.0, Color("#18221e"))
	draw_circle(rendered_ball_position, BALL_RADIUS - 1.0, BALL_COLOR)
	draw_arc(rendered_ball_position, BALL_RADIUS - 2.0, 0.0, TAU, 16, Color("#303b38"), 0.8)
	var font := ThemeDB.fallback_font
	if font:
		var elapsed_match_seconds := int(round(match_time / MATCH_LENGTH * 5400.0))
		var remaining := maxi(0, 5400 - elapsed_match_seconds)
		var clock := "%02d:%02d" % [remaining / 60, remaining % 60]
		var total_possession := blue_possession_time + red_possession_time
		var blue_percent := int(round(blue_possession_time / maxf(total_possession, 0.001) * 100.0))
		var red_percent := 100 - blue_percent
		draw_string(font, Vector2(90.0, 35.0), "FUTRACA  |  AZUL %d x %d VERMELHO  |  %s" % [blue_score, red_score, clock], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, LINE)
		draw_string(font, Vector2(90.0, 60.0), "POSSE %d-%d%% | FINALIZACOES %d-%d | PASSES %d-%d | DESARMES %d-%d | DEFESAS %d-%d | CARTOES A %d-%d V %d-%d" % [blue_percent, red_percent, blue_shots, red_shots, blue_passes, red_passes, blue_tackles, red_tackles, blue_saves, red_saves, yellow_cards_blue, yellow_cards_red, red_cards_blue, red_cards_red], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LINE)
		draw_string(font, Vector2(90.0, 675.0), "JOGADOR #%02d | %s | RIT %d  FIN %d  PAS %d  DRI %d  DEF %d  FIS %d  FÔLEGO %d%%" % [user_player.shirt_number, user_player.role.to_upper(), int(user_player.attribute_overall("pace")), int(user_player.attribute_overall("shooting")), int(user_player.attribute_overall("passing")), int(user_player.attribute_overall("dribbling")), int(user_player.attribute_overall("defending")), int(user_player.attribute_overall("physical")), int(user_player.stamina)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LINE)
		var control_hint := "GOLEIRO: WASD/ANALOGICO ESQUERDO mover | J/A passe | I/B afastar" if keeper_control_mode and blue_keeper_has_ball else "WASD/LS mover | SHIFT/RT correr | J/A passe | K/X alto | L/Y profundidade | I/B chute | E+I chapa | Q+I cavadinha | CTRL+I trivela | Defesa: J/A conter, I/B desarme, K/X carrinho | LB trocar | TAB teclado | P/START pausar | R reiniciar"
		draw_string(font, Vector2(90.0, 695.0), control_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, LINE)
		draw_string(font, Vector2(900.0, 35.0), "PAUSADO" if match_paused else match_message, HORIZONTAL_ALIGNMENT_RIGHT, 280, 16, LINE)
		if penalty_mode:
			var penalty_text := "PENALTI AZUL | W/S ou ANALOGICO: MIRAR | I/B: COBRAR" if penalty_team == 0 and not penalty_shot_taken else ("PENALTI VERMELHO | COBRANCA DA IA" if not penalty_shot_taken else "PENALTI EM ANDAMENTO")
			draw_string(font, Vector2(90.0, 88.0), penalty_text, HORIZONTAL_ALIGNMENT_LEFT, 700, 17, Color("#f4e285"))
			if penalty_team == 0 and not penalty_shot_taken:
				var aim_point := ball_position + _blue_attack_direction() * 105.0 + Vector2(0.0, penalty_aim_y * 70.0)
				draw_line(ball_position, aim_point, Color("#f4e285"), 2.0)
				draw_circle(aim_point, 5.0, Color("#f4e285"))
		# Indicador de fôlego circular em torno do atleta controlado.
		var stamina_ratio := clampf(user_player.stamina / maxf(user_player.max_stamina, 1.0), 0.0, 1.0)
		draw_arc(user_player.position, PLAYER_RADIUS + 7.0, -PI * 0.5, PI * 1.5, 32, Color(0.05, 0.08, 0.07, 0.75), 2.0)
		draw_arc(user_player.position, PLAYER_RADIUS + 7.0, -PI * 0.5, -PI * 0.5 + TAU * stamina_ratio, 32, Color("#f4e285"), 2.5)
		if match_paused or match_finished:
			var panel_size := Vector2(480.0, 220.0 if match_finished else 120.0)
			var panel_rect := Rect2(get_viewport_rect().size * 0.5 - panel_size * 0.5, panel_size)
			draw_rect(panel_rect, Color(0.02, 0.04, 0.04, 0.92), true)
			draw_rect(panel_rect, Color("#edf4e8"), false, 2.0)
			if match_finished:
				draw_string(font, panel_rect.position + Vector2(28.0, 44.0), "FIM DE JOGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#f4e285"))
				draw_string(font, panel_rect.position + Vector2(28.0, 82.0), "AZUL %d x %d VERMELHO" % [blue_score, red_score], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, LINE)
				draw_string(font, panel_rect.position + Vector2(28.0, 118.0), "POSSE %d-%d%% | CHUTES %d-%d" % [blue_percent, red_percent, blue_shots, red_shots], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LINE)
				draw_string(font, panel_rect.position + Vector2(28.0, 148.0), "PASSES %d-%d | DESARMES %d-%d" % [blue_passes, red_passes, blue_tackles, red_tackles], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, LINE)
				draw_string(font, panel_rect.position + Vector2(28.0, 188.0), "R: jogar novamente | Esc / BACK: menu", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f4e285"))
			else:
				draw_string(font, panel_rect.position + Vector2(28.0, 43.0), "PARTIDA PAUSADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#f4e285"))
				draw_string(font, panel_rect.position + Vector2(28.0, 82.0), "P / START para continuar | Esc / BACK: menu", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, LINE)
				draw_string(font, panel_rect.position + Vector2(28.0, 106.0), "R: reiniciar | Esc: menu", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, LINE)

func _draw_player(position: Vector2, color: Color, is_user: bool = false, shirt_number: int = 0, velocity: Vector2 = Vector2.ZERO) -> void:
	# Atletas vetoriais animados pela velocidade: sem spritesheets ou texturas pesadas.
	var heading := velocity.normalized() if velocity.length_squared() > 64.0 else (facing if is_user else Vector2.DOWN)
	var side := heading.orthogonal()
	var stride_strength := clampf(velocity.length() / 190.0, 0.0, 1.0)
	var stride := sin(float(Time.get_ticks_msec()) * 0.016) * 3.0 * stride_strength
	draw_circle(position + Vector2(0.0, 4.0), PLAYER_RADIUS + 1.0, Color(0.02, 0.04, 0.05, 0.34))
	if is_user:
		draw_circle(position, PLAYER_RADIUS + 4.0, Color("#f6f7e8"))
	draw_circle(position, PLAYER_RADIUS + 1.5, Color("#15231d"))
	draw_circle(position, PLAYER_RADIUS, color)
	draw_arc(position, PLAYER_RADIUS - 1.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.34), 1.2)
	# Cabeça e dois pés acompanham a orientação e a passada do atleta.
	draw_circle(position - heading * 5.5, 3.8, Color("#f0c6a4"))
	draw_line(position + heading * 3.0 - side * 5.0, position + heading * (8.0 + stride) - side * 5.0, Color("#17211d"), 3.0)
	draw_line(position + heading * 3.0 + side * 5.0, position + heading * (8.0 - stride) + side * 5.0, Color("#17211d"), 3.0)
	var font := ThemeDB.fallback_font
	if font and shirt_number > 0:
		draw_string(font, Vector2(position.x - 12.0, position.y + 4.0), str(shirt_number), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 10, Color("#f8f8f2"))
	if is_user:
		draw_line(position, position + facing * 23.0, Color.WHITE, 2.5)
