extends RefCounted

# Física independente da bola. Mantém a simulação leve para PCs modestos.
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

	var top := field.position.y + radius
	var bottom := field.end.y - radius
	if next_position.y < top or next_position.y > bottom:
		next_velocity.y *= -0.72
	next_position.y = clampf(next_position.y, top, bottom)

	var left := field.position.x + radius
	var right := field.end.x - radius
	if next_position.x < left and absf(next_position.y - field.get_center().y) > goal_half_width:
		next_velocity.x *= -0.72
		next_position.x = left
	elif next_position.x > right and absf(next_position.y - field.get_center().y) > goal_half_width:
		next_velocity.x *= -0.72
		next_position.x = right

	return {
		"position": next_position,
		"velocity": next_velocity,
		"height": next_height,
		"vertical_velocity": next_vertical_velocity
	}
