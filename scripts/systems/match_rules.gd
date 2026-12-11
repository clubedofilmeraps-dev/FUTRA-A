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
	var inside_goal_mouth := ball_height < 24.0 and absf(position.y - center_y) <= goal_half_width

	# Uma bola baixa no vão da baliza continua em jogo para a verificação de golo.
	if crossed_left and not inside_goal_mouth:
		return "left_goal_line"
	if crossed_right and not inside_goal_mouth:
		return "right_goal_line"
	if position.y < field.position.y - ball_radius or position.y > field.end.y + ball_radius:
		return "touchline"
	return ""

static func restart_decision(out_type: String, last_touch_team: int) -> Dictionary:
	match out_type:
		"touchline":
			var throw_team := 0 if last_touch_team == 1 else 1
			return {"team": throw_team, "kind": "THROW_IN"}
		"left_goal_line":
			# A equipe vermelha defende a baliza esquerda.
			if last_touch_team == 0:
				return {"team": 1, "kind": "GOAL_KICK"}
			return {"team": 0, "kind": "CORNER"}
		"right_goal_line":
			# A equipe azul defende a baliza direita.
			if last_touch_team == 1:
				return {"team": 0, "kind": "GOAL_KICK"}
			return {"team": 1, "kind": "CORNER"}
	return {"team": 0, "kind": "THROW_IN"}
