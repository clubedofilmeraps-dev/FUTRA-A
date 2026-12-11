extends RefCounted

const MatchRules = preload("res://scripts/systems/match_rules.gd")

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

	var out_type := MatchRules.classify_out_of_play(next_position, field, goal_half_width, next_height, radius)

	return {
		"position": next_position,
		"velocity": next_velocity,
		"height": next_height,
		"vertical_velocity": next_vertical_velocity,
		"out_type": out_type
	}
