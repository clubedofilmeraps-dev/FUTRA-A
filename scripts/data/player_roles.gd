extends RefCounted

# Identificadores simples de função para orientar futuras instruções táticas.
const ROLE_GOALKEEPER := "goalkeeper"
const ROLE_DEFENDER := "defender"
const ROLE_MIDFIELDER := "midfielder"
const ROLE_FORWARD := "forward"

static func blue_roles() -> Array[String]:
	return [
		ROLE_FORWARD,
		ROLE_DEFENDER, ROLE_DEFENDER, ROLE_DEFENDER, ROLE_DEFENDER,
		ROLE_MIDFIELDER, ROLE_MIDFIELDER, ROLE_MIDFIELDER,
		ROLE_FORWARD
	]

static func red_roles() -> Array[String]:
	return [
		ROLE_FORWARD,
		ROLE_DEFENDER, ROLE_DEFENDER, ROLE_DEFENDER, ROLE_DEFENDER,
		ROLE_MIDFIELDER, ROLE_MIDFIELDER, ROLE_MIDFIELDER,
		ROLE_FORWARD, ROLE_FORWARD
	]
