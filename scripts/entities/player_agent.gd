extends RefCounted
class_name PlayerAgentData
## Persistent state for an individual footballer.
## The controlled athlete is migrated first; teammate/opponent rosters follow.

var position: Vector2
var velocity: Vector2 = Vector2.ZERO
var role: String
var team_id: int
var shirt_number: int
var stamina: float = 100.0 # Fôlego atual durante a partida (estado dinâmico).
var challenge_cooldown: float = 0.0 # Intervalo entre tentativas físicas da IA.
var dribble_touch_timer: float = 0.0 # Tempo até o próximo toque de condução.
var yellow_cards: int = 0
var sent_off: bool = false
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
# EA FC-style detailed attributes (1-99); for goalkeepers, penalties means penalty-saving ability.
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
			penalties = 74.0
			stamina_rating = 62.0
			acceleration = 58.0
			passing = 58.0
			short_passing = 58.0
			long_passing = 55.0
			vision = 58.0
			shooting = 25.0
			tackling = 35.0
		"defender":
			stamina_rating = 72.0
			pace = 66.0
			sprint_speed = 66.0
			acceleration = 66.0
			stamina_rating = 72.0
			finishing = 42.0
			shot_power = 68.0
			long_shots = 45.0
			volleys = 40.0
			penalties = 50.0
			crossing = 60.0
			curve = 55.0
			free_kick_accuracy = 48.0
			short_passing = 68.0
			long_passing = 66.0
			vision = 62.0
			balance = 65.0
			reactions = 75.0
			ball_control = 65.0
			dribbling = 60.0
			composure = 70.0
			defensive_awareness = 82.0
			interceptions = 80.0
			standing_tackle = 84.0
			sliding_tackle = 82.0
			heading_accuracy = 78.0
			jumping = 78.0
			aggression = 75.0
			strength = 78.0
			tackling = 84.0
			passing = 64.0
		"midfielder":
			stamina_rating = 82.0
			pace = 72.0
			sprint_speed = 73.0
			acceleration = 75.0
			stamina_rating = 82.0
			attacking_positioning = 72.0
			finishing = 68.0
			shot_power = 72.0
			long_shots = 74.0
			volleys = 65.0
			penalties = 68.0
			crossing = 76.0
			curve = 74.0
			free_kick_accuracy = 68.0
			balance = 76.0
			reactions = 78.0
			composure = 78.0
			defensive_awareness = 68.0
			heading_accuracy = 62.0
			interceptions = 70.0
			standing_tackle = 68.0
			sliding_tackle = 65.0
			jumping = 65.0
			aggression = 68.0
			strength = 68.0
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
			sprint_speed = 82.0
			acceleration = 84.0
			stamina_rating = 76.0
			attacking_positioning = 85.0
			crossing = 68.0
			curve = 74.0
			free_kick_accuracy = 62.0
			short_passing = 68.0
			long_passing = 58.0
			vision = 70.0
			balance = 80.0
			reactions = 84.0
			composure = 82.0
			defensive_awareness = 38.0
			heading_accuracy = 78.0
			interceptions = 35.0
			standing_tackle = 42.0
			sliding_tackle = 35.0
			jumping = 78.0
			aggression = 68.0
			strength = 76.0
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
	max_speed = 175.0 + sprint_speed * 1.05
	_apply_individual_variation()
	max_speed = 175.0 + sprint_speed * 1.05

func _apply_individual_variation() -> void:
	# Variações determinísticas por camisa/equipe: cada atleta deixa de ser uma cópia.
	# Mantém diferenças moderadas até existir banco de dados de jogadores reais.
	var seed_value: int = abs((shirt_number * 37 + team_id * 19 + role.length() * 11) % 13) - 6
	var technical_delta := float(seed_value)
	var physical_delta := float((seed_value * 2 + 3) % 9) - 4.0
	acceleration = clampf(acceleration + physical_delta, 1.0, 99.0)
	balance = clampf(balance + technical_delta * 0.6, 1.0, 99.0)
	reactions = clampf(reactions + technical_delta * 0.8, 1.0, 99.0)
	composure = clampf(composure + technical_delta * 0.7, 1.0, 99.0)
	attacking_positioning = clampf(attacking_positioning + technical_delta * 0.7, 1.0, 99.0)
	crossing = clampf(crossing + technical_delta * 0.8, 1.0, 99.0)
	curve = clampf(curve + technical_delta * 0.7, 1.0, 99.0)
	free_kick_accuracy = clampf(free_kick_accuracy + technical_delta * 0.7, 1.0, 99.0)
	long_shots = clampf(long_shots + technical_delta * 0.8, 1.0, 99.0)
	volleys = clampf(volleys + technical_delta * 0.6, 1.0, 99.0)
	penalties = clampf(penalties + technical_delta * 0.5, 1.0, 99.0)
	interceptions = clampf(interceptions + technical_delta * 0.7, 1.0, 99.0)
	heading_accuracy = clampf(heading_accuracy + technical_delta * 0.6, 1.0, 99.0)
	jumping = clampf(jumping + physical_delta * 0.8, 1.0, 99.0)
	strength = clampf(strength + physical_delta * 0.8, 1.0, 99.0)
	aggression = clampf(aggression + physical_delta * 0.7, 1.0, 99.0)
	if role == "goalkeeper":
		gk_diving = clampf(gk_diving + physical_delta * 0.7, 1.0, 99.0)
		gk_handling = clampf(gk_handling + technical_delta * 0.7, 1.0, 99.0)
		gk_kicking = clampf(gk_kicking + technical_delta * 0.6, 1.0, 99.0)
		gk_positioning = clampf(gk_positioning + technical_delta * 0.8, 1.0, 99.0)
		gk_reflexes = clampf(gk_reflexes + technical_delta * 0.9, 1.0, 99.0)
		gk_penalty_saving = clampf(gk_penalty_saving + technical_delta * 0.8, 1.0, 99.0)
	agility = clampf(agility + technical_delta * 0.7, 1.0, 99.0)
	sprint_speed = clampf(sprint_speed + physical_delta, 1.0, 99.0)
	short_passing = clampf(short_passing + technical_delta, 1.0, 99.0)
	long_passing = clampf(long_passing + technical_delta * 0.8, 1.0, 99.0)
	vision = clampf(vision + technical_delta * 0.9, 1.0, 99.0)
	ball_control = clampf(ball_control + technical_delta, 1.0, 99.0)
	dribbling = clampf(dribbling + technical_delta, 1.0, 99.0)
	finishing = clampf(finishing + technical_delta, 1.0, 99.0)
	shot_power = clampf(shot_power + physical_delta, 1.0, 99.0)
	defensive_awareness = clampf(defensive_awareness + technical_delta * 0.7, 1.0, 99.0)
	standing_tackle = clampf(standing_tackle + technical_delta, 1.0, 99.0)
	sliding_tackle = clampf(sliding_tackle + technical_delta, 1.0, 99.0)
	stamina_rating = clampf(stamina_rating + physical_delta, 1.0, 99.0)
	if role == "goalkeeper":
		# No goleiro, o atributo Penalties representa defender cobranças, não bater pênaltis.
		penalties = gk_penalty_saving

func attribute_overall(group: String) -> float:
	match group:
		"pace": return (acceleration + sprint_speed) / 2.0
		"shooting": return (attacking_positioning + finishing + shot_power + long_shots + volleys + penalties) / 6.0
		"passing": return (vision + crossing + free_kick_accuracy + short_passing + long_passing + curve) / 6.0
		"dribbling": return (agility + balance + reactions + ball_control + dribbling + composure) / 6.0
		"defending": return (interceptions + heading_accuracy + defensive_awareness + standing_tackle + sliding_tackle) / 5.0
		"physical": return (jumping + stamina_rating + strength + aggression) / 4.0
		"goalkeeping": return (gk_diving + gk_handling + gk_kicking + gk_positioning + gk_reflexes) / 5.0
	return 0.0
func apply_movement(direction: Vector2, base_speed: float, delta: float, sprinting: bool = false) -> void:
	var normalized_direction := direction.normalized() if direction.length_squared() > 0.001 else Vector2.ZERO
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

func brake(delta: float, deceleration: float = 900.0) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, maxf(0.0, deceleration) * delta)
	position += velocity * delta
	stamina = minf(max_stamina, stamina + (4.0 + stamina_rating * 0.06) * delta)

func technical_factor(attribute: float) -> float:
	return 0.78 + clampf(attribute, 1.0, 99.0) / 220.0

func effective_speed(base_speed: float) -> float:
	var stamina_factor := 0.72 if stamina <= 0.0 else (0.88 if stamina < 20.0 else 1.0)
	return base_speed * (0.78 + sprint_speed / 210.0) * stamina_factor

func stop() -> void:
	velocity = Vector2.ZERO
