extends RefCounted
## Persistent state for an individual footballer.
## The controlled athlete is migrated first; teammate/opponent rosters follow.

var position: Vector2
var velocity: Vector2 = Vector2.ZERO
var role: String
var team_id: int
var shirt_number: int
var stamina: float = 100.0
var max_stamina: float = 100.0
var max_speed: float = 250.0
var pace: float = 70.0
var acceleration: float = 70.0
var agility: float = 70.0
var strength: float = 70.0
var passing: float = 70.0
var shooting: float = 70.0
var tackling: float = 70.0
var is_controlled: bool = false
var has_ball: bool = false

func _init(start_position: Vector2 = Vector2.ZERO, player_role: String = "forward", team: int = 0, number: int = 10) -> void:
	position = start_position
	role = player_role
	team_id = team
	shirt_number = number
	match role:
		"goalkeeper":
			pace = 62.0
			acceleration = 58.0
			passing = 58.0
			shooting = 25.0
			tackling = 35.0
		"defender":
			pace = 66.0
			strength = 78.0
			tackling = 84.0
			passing = 64.0
		"midfielder":
			pace = 72.0
			agility = 76.0
			passing = 82.0
			tackling = 68.0
		"forward":
			pace = 80.0
			agility = 78.0
			shooting = 84.0
			passing = 68.0
			tackling = 48.0
	max_speed = 175.0 + pace * 1.05

func apply_movement(direction: Vector2, base_speed: float, delta: float, sprinting: bool = false) -> void:
	var normalized_direction := direction.normalized() if direction.length_squared() > 0.001 else Vector2.ZERO
	var stamina_factor := 0.72 if stamina <= 0.0 else (0.88 if stamina < 20.0 else 1.0)
	var speed := base_speed * stamina_factor
	if sprinting and normalized_direction != Vector2.ZERO and stamina > 0.0:
		speed *= 1.42
		stamina = maxf(0.0, stamina - 18.0 * delta)
	else:
		stamina = minf(max_stamina, stamina + 8.0 * delta)
	velocity = normalized_direction * speed
	position += velocity * delta

func technical_factor(attribute: float) -> float:
	return 0.78 + clampf(attribute, 1.0, 99.0) / 220.0

func effective_speed(base_speed: float) -> float:
	var stamina_factor := 0.72 if stamina <= 0.0 else (0.88 if stamina < 20.0 else 1.0)
	return base_speed * (0.82 + pace / 250.0) * stamina_factor

func stop() -> void:
	velocity = Vector2.ZERO
