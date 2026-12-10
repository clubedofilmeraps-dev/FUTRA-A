extends RefCounted

# Identificadores simples de função para orientar futuras instruções táticas.
const ROLE_GOALKEEPER := "goleiro"
const ROLE_DEFENDER := "defensor"
const ROLE_MIDFIELDER := "meio_campista"
const ROLE_FORWARD := "atacante"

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
