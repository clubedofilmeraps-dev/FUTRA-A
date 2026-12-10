extends RefCounted

# Movimento compartilhado dos atletas de linha. A IA escolhe o alvo;
# este sistema aplica deslocamento limitado e mantém o jogador dentro do campo.
static func move_player(
	position: Vector2,
	target: Vector2,
	speed: float,
	delta: float,
	field: Rect2,
	radius: float
) -> Vector2:
	var next_position := position.move_toward(target, maxf(0.0, speed) * delta)
	return Vector2(
		clampf(next_position.x, field.position.x + radius, field.end.x - radius),
		clampf(next_position.y, field.position.y + radius, field.end.y - radius)
	)

static func support_target(base: Vector2, ball: Vector2, field: Rect2, forward: float, width: float) -> Vector2:
	var target := base
	if ball.x > field.get_center().x:
		target.x += forward
	if ball.y < field.get_center().y - 35.0:
		target.y += width
	elif ball.y > field.get_center().y + 35.0:
		target.y -= width
	return target
