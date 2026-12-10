extends RefCounted
## Persistent state for an individual footballer.
## The controlled athlete is migrated first; teammate/opponent rosters follow.

var position: Vector2
var velocity: Vector2 = Vector2.ZERO
var role: String
var team_id: int
var shirt_number: int
var stamina: float = 100.0 # Fôlego atual durante a partida (estado dinâmico).
var max_stamina: float = 100.0
var stamina_rating: float = 70.0 # Atributo-base EA FC (1-99).
var max_speed: float = 250.0
var pace: float = 70.0
var acceleration: float = 70.0
var agility: float = 70.0
var strength: float = 70.0
var passing: float = 70.0
var shooting: float = 70.0
var tackling: float = 70.0
# EA FC-style detailed attributes (1-99); penalties is present for all positions.
var sprint_speed: float = 70.0
var attacking_positioning: float = 70.0
var finishing: float = 70.0
var shot_power: float = 70.0
var long_shots: float = 70.0
var volleys: float = 70.0
var penalties: float = 70.0
var crossing: float = 70.0
var curve: float = 70.0
var free_kick_accuracy: float = 70.0
var long_passing: float = 70.0
var short_passing: float = 70.0
var vision: float = 70.0
var balance: float = 70.0
var reactions: float = 70.0
var ball_control: float = 70.0
var dribbling: float = 70.0
var composure: float = 70.0
var defensive_awareness: float = 70.0
var heading_accuracy: float = 70.0
var interceptions: float = 70.0
var standing_tackle: float = 70.0
var sliding_tackle: float = 70.0
var jumping: float = 70.0
var aggression: float = 70.0
var gk_diving: float = 50.0
var gk_handling: float = 50.0
var gk_kicking: float = 50.0
var gk_positioning: float = 50.0
var gk_reflexes: float = 50.0
var gk_penalty_saving: float = 50.0 # Capacidade específica de defender cobranças de pênalti.
var is_controlled: bool = false
var has_ball: bool = false

func _init(start_position: Vector2 = Vector2.ZERO, player_role: String = "forward", team: int = 0, number: int = 10) -> void:
	position = start_position
	role = player_role
	team_id = team
	shirt_number = number
	match role:
		"goalkeeper":
			stamina_rating = 62.0
			pace = 42.0
			sprint_speed = 40.0
			gk_diving = 76.0
			gk_handling = 74.0
			gk_kicking = 70.0
			gk_positioning = 76.0
			gk_reflexes = 78.0
			gk_penalty_saving = 74.0
			penalties = 55.0
			acceleration = 58.0
			passing = 58.0
			shooting = 25.0
			tackling = 35.0
		"defender":
			stamina_rating = 72.0
			pace = 66.0
			defensive_awareness = 82.0
			interceptions = 80.0
			standing_tackle = 84.0
			sliding_tackle = 82.0
			heading_accuracy = 78.0
			strength = 78.0
			tackling = 84.0
			passing = 64.0
		"midfielder":
			stamina_rating = 82.0
			pace = 72.0
			short_passing = 84.0
			long_passing = 80.0
			vision = 83.0
			ball_control = 82.0
			dribbling = 78.0
			agility = 76.0
			passing = 82.0
			tackling = 68.0
		"forward":
			stamina_rating = 76.0
			pace = 80.0
			finishing = 86.0
			attacking_positioning = 85.0
			shot_power = 82.0
			volleys = 78.0
			long_shots = 76.0
			penalties = 76.0
			ball_control = 82.0
			dribbling = 82.0
			agility = 78.0
			shooting = 84.0
			passing = 68.0
			tackling = 48.0
	max_speed = 175.0 + pace * 1.05

func apply_movement(direction: Vector2, base_speed: float, delta: float, sprinting: bool = false) -> void:
	var normalized_direction := direction.normalized() if direction.length_squared() > 0.001 else Vector2.ZERO
	var stamina_factor := 0.72 if stamina <= 0.0 else (0.88 if stamina < 20.0 else 1.0)
	var speed := effective_speed(base_speed)
	if sprinting and normalized_direction != Vector2.ZERO and stamina > 0.0:
		speed *= 1.42
		stamina = maxf(0.0, stamina - (18.0 - stamina_rating * 0.08) * delta)
	else:
		stamina = minf(max_stamina, stamina + (4.0 + stamina_rating * 0.06) * delta)
	var target_velocity := normalized_direction * speed
	var response := (0.65 + acceleration / 100.0) * 520.0
	velocity = velocity.move_toward(target_velocity, response * delta)
	position += velocity * delta

func technical_factor(attribute: float) -> float:
	return 0.78 + clampf(attribute, 1.0, 99.0) / 220.0

func effective_speed(base_speed: float) -> float:
	var stamina_factor := 0.72 if stamina <= 0.0 else (0.88 if stamina < 20.0 else 1.0)
	return base_speed * (0.78 + sprint_speed / 210.0) * stamina_factor

func stop() -> void:
	velocity = Vector2.ZERO
