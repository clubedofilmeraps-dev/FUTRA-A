extends RefCounted
class_name FutRacaMatchRules
## Regras puras de reposição. Equipes: 0 = azul, 1 = vermelha.

static func classify_out_of_play(
	position: Vector2,
	field: Rect2,
	goal_half_width: float,
	ball_height: float,
	ball_radius: float
) -> String:
	var center_y := field.get_center().y
	var crossed_left := position.x < field.position.x - ball_radius
	var crossed_right := position.x > field.end.x + ball_radius
	var inside_goal_mouth := ball_height < 24.0 and absf(position.y - center_y) <= goal_half_width - ball_radius

	# Uma bola baixa no vão da baliza continua em jogo para a verificação de golo.
	if crossed_left and not inside_goal_mouth:
		return "left_goal_line"
	if crossed_right and not inside_goal_mouth:
		return "right_goal_line"
	if position.y < field.position.y - ball_radius or position.y > field.end.y + ball_radius:
		return "touchline"
	return ""

static func restart_decision(out_type: String, last_touch_team: int, blue_attacks_right: bool = true) -> Dictionary:
	if out_type == "touchline":
		var throw_team := 0 if last_touch_team == 1 else 1
		return {"team": throw_team, "kind": "THROW_IN"}

	# A equipe que defende a linha de fundo depende do lado de ataque de cada tempo.
	var left_defending_team := 1 if blue_attacks_right else 0
	var right_defending_team := 0 if blue_attacks_right else 1
	if out_type == "left_goal_line":
		if last_touch_team == left_defending_team:
			return {"team": 1 - left_defending_team, "kind": "CORNER"}
		return {"team": left_defending_team, "kind": "GOAL_KICK"}
	if out_type == "right_goal_line":
		if last_touch_team == right_defending_team:
			return {"team": 1 - right_defending_team, "kind": "CORNER"}
		return {"team": right_defending_team, "kind": "GOAL_KICK"}
	return {"team": 0, "kind": "THROW_IN"}

static func is_offside(
	receiver_position: Vector2,
	ball_position: Vector2,
	defending_positions: Array[Vector2],
	attacking_right: bool,
	halfway_x: float
) -> bool:
	# A regra compara o recebedor com a bola e o penúltimo adversário.
	if attacking_right:
		if receiver_position.x <= halfway_x or receiver_position.x <= ball_position.x:
			return false
		var last_defender_x := -INF
		var second_last_defender_x := -INF
		for defender in defending_positions:
			if defender.x > last_defender_x:
				second_last_defender_x = last_defender_x
				last_defender_x = defender.x
			elif defender.x > second_last_defender_x:
				second_last_defender_x = defender.x
		if second_last_defender_x == -INF:
			return false
		return receiver_position.x > second_last_defender_x + 2.0

	if receiver_position.x >= halfway_x or receiver_position.x >= ball_position.x:
		return false
	var first_defender_x := INF
	var second_defender_x := INF
	for defender in defending_positions:
		if defender.x < first_defender_x:
			second_defender_x = first_defender_x
			first_defender_x = defender.x
		elif defender.x < second_defender_x:
			second_defender_x = defender.x
	if second_defender_x == INF:
		return false
	return receiver_position.x < second_defender_x - 2.0


static func is_penalty_area(position: Vector2, attacking_right: bool, field: Rect2, depth: float = 125.0, half_width: float = 132.0) -> bool:
	var center_y := field.get_center().y
	if absf(position.y - center_y) > half_width:
		return false
	if attacking_right:
		return position.x >= field.end.x - depth
	return position.x <= field.position.x + depth
