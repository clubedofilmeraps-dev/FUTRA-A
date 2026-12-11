extends RefCounted

# Física independente da bola. Mantém a simulação leve para PCs modestos.
# A bola não ricocheteia nas linhas: o sistema informa a saída para as regras da partida.
static func integrate(
	position: Vector2,
	velocity: Vector2,
	height: float,
	vertical_velocity: float,
	delta: float,
	field: Rect2,
	radius: float,
	goal_half_width: float,
	friction: float
) -> Dictionary:
	var next_position := position + velocity * delta
	var next_velocity := velocity.move_toward(Vector2.ZERO, friction * delta)
	var next_height := height
	var next_vertical_velocity := vertical_velocity

	if next_height > 0.0 or next_vertical_velocity > 0.0:
		next_height += next_vertical_velocity * delta
		next_vertical_velocity -= 430.0 * delta
		if next_height <= 0.0:
			next_height = 0.0
			next_vertical_velocity = 0.0
			next_velocity *= 0.88

	var center_y := field.get_center().y
	var crossed_left := next_position.x < field.position.x - radius
	var crossed_right := next_position.x > field.end.x + radius
	var inside_goal_mouth := next_height < 24.0 and absf(next_position.y - center_y) <= goal_half_width
	var out_type := ""

	if crossed_left and not inside_goal_mouth:
		out_type = "left_goal_line"
	elif crossed_right and not inside_goal_mouth:
		out_type = "right_goal_line"
	elif next_position.y < field.position.y - radius or next_position.y > field.end.y + radius:
		out_type = "touchline"

	return {
		"position": next_position,
		"velocity": next_velocity,
		"height": next_height,
		"vertical_velocity": next_vertical_velocity,
		"out_type": out_type
	}
