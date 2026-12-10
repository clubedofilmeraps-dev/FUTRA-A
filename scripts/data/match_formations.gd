extends RefCounted

# Formação-base 4-3-3 simplificada: 9 jogadores de linha + atleta controlado.
static func blue_outfield() -> Array[Vector2]:
	var positions: Array[Vector2] = [
		Vector2(300, 360),
		Vector2(390, 170), Vector2(390, 285), Vector2(390, 435), Vector2(390, 550),
		Vector2(535, 190), Vector2(535, 360), Vector2(535, 530),
		Vector2(465, 360)
	]
	return positions

static func red_outfield() -> Array[Vector2]:
	var positions: Array[Vector2] = [
		Vector2(880, 360),
		Vector2(790, 170), Vector2(790, 285), Vector2(790, 435), Vector2(790, 550),
		Vector2(645, 190), Vector2(645, 360), Vector2(645, 530),
		Vector2(715, 285), Vector2(715, 435)
	]
	return positions
