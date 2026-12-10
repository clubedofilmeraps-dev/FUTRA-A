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
var is_controlled: bool = true
var has_ball: bool = false

func _init(start_position: Vector2 = Vector2.ZERO, player_role: String = "forward", team: int = 0, number: int = 10) -> void:
	position = start_position
	role = player_role
	team_id = team
	shirt_number = number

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

func stop() -> void:
	velocity = Vector2.ZERO
