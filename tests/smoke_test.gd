extends SceneTree

const BallPhysics = preload("res://scripts/systems/ball_physics.gd")
const MatchRules = preload("res://scripts/systems/match_rules.gd")

var finished := false

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _fail(message: String) -> void:
	if finished:
		return
	finished = true
	push_error("SMOKE TEST FAILED: " + message)
	quit(1)

func _run_smoke_test() -> void:
	print("SMOKE: iniciando")
	var menu_packed: PackedScene = load("res://scenes/menu.tscn")
	if menu_packed == null:
		_fail("cena do menu principal nao carregou")
		return
	var menu_instance = menu_packed.instantiate()
	root.add_child(menu_instance)
	if menu_instance.get_child_count() < 2:
		_fail("menu principal nao construiu a interface")
		return
	if menu_instance.MATCH_SCENE != "res://scenes/main.tscn":
		_fail("menu nao aponta para o motor completo da partida")
		return
	print("SMOKE: menu principal integrado ao motor completo")
	menu_instance.queue_free()
	await process_frame
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		_fail("cena principal nao carregou")
		return
	print("SMOKE: cena carregada")
	var game = packed.instantiate()
	root.add_child(game)
	print("SMOKE: cena instanciada")
	if game.blue_team.size() != 9 or game.red_team.size() != 10:
		_fail("elencos de linha incorretos")
		return
	if game.blue_keeper == null or game.red_keeper == null:
		_fail("goleiros ausentes")
		return
	if absf(game.blue_keeper.penalties - game.blue_keeper.gk_penalty_saving) > 0.01:
		_fail("Penalties do goleiro deve representar defesa de penalti")
		return
	var total: int = 1 + game.blue_team.size() + game.red_team.size() + 2
	if total != 22:
		_fail("esperados 22 atletas, encontrados %d" % total)
		return
	print("SMOKE: 22 atletas confirmados")

	# Regressao: o estado pausado deve congelar o relogio, mesmo com delta alto.
	game.match_clock_running = true
	game.match_time = 42.0
	game.match_paused = true
	game._process(1.0)
	if absf(game.match_time - 42.0) > 0.001:
		_fail("relogio avancou durante a pausa")
		return
	# O comando de continuar deve retomar o relogio sem acumular o delta da pausa.
	game.frame_just_pressed_keys[KEY_P] = true
	game._process(1.0 / 30.0)
	if game.match_paused or game.match_time <= 42.0 or game.match_time > 42.05:
		_fail("retomada apos pausa nao restaurou o relogio de forma segura")
		return
	print("SMOKE: pausa e retomada do cronometro confirmadas")

	# Regressao: um frame atrasado nao pode provocar salto fisico descontrolado.
	var time_before_large_delta: float = game.match_time
	game._process(1.0)
	if game.match_time - time_before_large_delta > 0.051:
		_fail("delta alto nao foi limitado para proteger a simulacao")
		return
	print("SMOKE: limitacao de delta apos queda de FPS confirmada")

	# Regressao: o motor da partida avanca em unidades fixas de 1/60 s.
	game._restart_match()
	game.match_clock_running = true
	game.match_time = 0.0
	game._simulate_match_tick(1.0 / 60.0)
	if absf(game.match_time - (1.0 / 60.0)) > 0.00001:
		_fail("passo fixo da simulacao nao corresponde a 60 Hz")
		return
	print("SMOKE: passo fixo de simulacao 60 Hz confirmado")

	# Regressao: um comando de passe deve ser consumido uma unica vez,
	# mesmo quando o frame renderizado executa tres passos fixos.
	game._restart_match()
	game.frame_just_pressed_keys[KEY_J] = true
	game._process(0.05)
	if game.blue_passes != 1:
		_fail("passe do usuario foi perdido ou executado mais de uma vez (passes=%d)" % game.blue_passes)
		return
	print("SMOKE: passe do usuario e consumo unico de input confirmados")

	# Integracao: executa dez segundos simulados de uma partida completa,
	# verificando se os 22 atletas e a bola permanecem em estados validos.
	game._restart_match()
	game.match_rng.seed = 12345
	game._pass_to_teammate(0)
	for tick in range(600):
		game._simulate_match_tick(1.0 / 60.0)
		if game.match_finished:
			break
	if not is_finite(game.ball_position.x) or not is_finite(game.ball_position.y):
		_fail("bola entrou em estado numerico invalido durante a simulacao")
		return
	var actors: Array = [game.user_player, game.blue_keeper, game.red_keeper]
	actors.append_array(game.blue_team)
	actors.append_array(game.red_team)
	for actor in actors:
		if actor.sent_off:
			continue
		if not is_finite(actor.position.x) or not is_finite(actor.position.y):
			_fail("atleta entrou em estado numerico invalido durante a simulacao")
			return
		if actor.position.x < game.field_rect.position.x - 0.1 or actor.position.x > game.field_rect.end.x + 0.1 or actor.position.y < game.field_rect.position.y - 0.1 or actor.position.y > game.field_rect.end.y + 0.1:
			_fail("atleta saiu dos limites do campo durante a simulacao")
			return
	print("SMOKE: dez segundos de partida 11x11 sem estados invalidos")

	# A mesma semente e os mesmos comandos devem produzir o mesmo estado final.
	var first_ball_position: Vector2 = game.ball_position
	var first_blue_score: int = game.blue_score
	var first_red_score: int = game.red_score
	game._restart_match()
	game.match_rng.seed = 12345
	game._pass_to_teammate(0)
	for tick in range(600):
		game._simulate_match_tick(1.0 / 60.0)
		if game.match_finished:
			break
	if game.ball_position.distance_to(first_ball_position) > 0.001 or game.blue_score != first_blue_score or game.red_score != first_red_score:
		_fail("a simulacao nao foi deterministica para a mesma semente e comandos")
		return
	print("SMOKE: simulacao deterministica por semente confirmada")

	# Regressao: a bola percorre o campo entre toques e pode escapar do alcance.
	game._restart_match()
	game.user_player.velocity = Vector2(180.0, 0.0)
	game.facing = Vector2.RIGHT
	game.ball_position = game.user_player.position + Vector2(22.0, 0.0)
	game.ball_velocity = Vector2.ZERO
	game.user_player.dribble_touch_timer = 0.0
	game._update_carrier_touch(game.user_player, game.facing, 1.0 / 60.0)
	if game.ball_velocity.length() < 1.0:
		_fail("conducao nao aplicou velocidade a bola")
		return
	var ball_before_touch_step: Vector2 = game.ball_position
	game._update_ball(1.0 / 60.0)
	if game.ball_position.distance_to(ball_before_touch_step) < 0.1:
		_fail("bola ficou colada ao jogador em vez de percorrer o campo")
		return
	game.ball_position = game.user_player.position + Vector2(50.0, 0.0)
	game.ball_velocity = Vector2(700.0, 0.0)
	game._update_ball(1.0 / 60.0)
	if game.possession_side != -1 or game.ball_velocity.length() < 1.0:
		_fail("bola fora do alcance nao soltou a posse ou perdeu a velocidade")
		return
	print("SMOKE: toques de conducao e perda de posse confirmados")
	game._restart_match() # Isola os testes de regras que seguem a simulacao longa.
	var lane_test_player = game.red_team[0]
	var lane_test_original: Vector2 = lane_test_player.position
	lane_test_player.position = Vector2(200.0, 100.0)
	if game._pass_lane_clear(Vector2(100.0, 100.0), Vector2(300.0, 100.0), [lane_test_player], 25.0):
		_fail("corredor de passe bloqueado foi classificado como livre")
		return
	lane_test_player.position = Vector2(200.0, 150.0)
	if not game._pass_lane_clear(Vector2(100.0, 100.0), Vector2(300.0, 100.0), [lane_test_player], 25.0):
		_fail("defensor fora do corredor bloqueou passe")
		return
	lane_test_player.position = lane_test_original
	print("SMOKE: avaliacao de corredor de passe confirmada")
	if game.field_rect.size.x < 1150.0 or game.field_rect.size.y < 625.0:
		_fail("campo ampliado nao foi aplicado")
		return
	game._give_restart_possession(0, Vector2(game.field_rect.position.x + 72.0, game.field_rect.get_center().y), "GOAL_KICK")
	if not game.blue_keeper_has_ball or not game.keeper_control_mode or game.possession_side != -1:
		_fail("tiro de meta azul nao foi entregue ao goleiro controlavel")
		return
	if game.user_player.position.distance_to(game.field_rect.get_center()) > 500.0:
		_fail("tiro de meta teleportou o atacante para a frente")
		return
	game._distribute_blue_keeper_ball(false, false)
	if game.blue_keeper_has_ball or game.keeper_control_mode or not game.match_clock_running or game.ball_velocity.length() < 1.0:
		_fail("passe manual do goleiro nao liberou a bola nem retomou o relogio")
		return
	game._restart_match()
	game._give_restart_possession(0, Vector2(game.field_rect.position.x + 72.0, game.field_rect.get_center().y), "GOAL_KICK")
	game._update_goalkeepers(8.0)
	if game.blue_keeper_has_ball or game.keeper_control_mode:
		_fail("goleiro reteve a bola por mais de oito segundos")
		return
	game._restart_match()
	var keeper_center_y: float = game.field_rect.get_center().y
	var keeper_target_y: float = game._goalkeeper_target_y(game.blue_keeper, true)
	if keeper_target_y < keeper_center_y - 132.1 or keeper_target_y > keeper_center_y + 132.1:
		_fail("goleiro saiu da faixa lateral de protecao da area")
		return
	game.user_player.position = game.field_rect.get_center()
	game.blue_keeper.position = game.field_rect.get_center()
	game._resolve_player_spacing(1.0 / 30.0)
	if game.user_player.position.distance_to(game.blue_keeper.position) < 20.0:
		_fail("dois atletas sobrepostos nao foram separados")
		return
	game._restart_match()
	var kickoff_center: Vector2 = game.field_rect.get_center()
	game._setup_kickoff(1)
	for athlete in game.blue_team:
		if game.blue_attacks_right and athlete.position.x > kickoff_center.x - 111.0:
			_fail("jogador azul invadiu o campo adversario na saida vermelha")
			return
		if not game.blue_attacks_right and athlete.position.x < kickoff_center.x + 111.0:
			_fail("jogador azul invadiu o campo adversario na saida vermelha")
			return
	if game.user_player.position.distance_to(game.ball_position) < 105.0:
		_fail("adversario ficou a menos de 9,15 m na saida vermelha")
		return
	game._restart_match()
	game.user_player.position = Vector2(450.0, 250.0)
	game._set_possession(-1, -1)
	game.ball_position = game.user_player.position + Vector2(18.0, 0.0)
	game.ball_velocity = Vector2(120.0, 0.0)
	game._resolve_ball_reception()
	if game.possession_side != 0:
		_fail("jogador nao dominou uma bola recebivel")
		return
	game._restart_match()
	print("SMOKE: dimensoes, tiro de meta pelo goleiro e dominio confirmados")
	var original_user = game.user_player
	game._set_possession(1, 2)
	if game.possession_side != 0 or game.user_player == original_user or game.blue_team[2] != original_user:
		_fail("controle nao mudou automaticamente para o companheiro que dominou")
		return
	var nearest_already_controlled = game.user_player
	game._select_nearest_blue_defender(nearest_already_controlled.position + Vector2(1.0, 0.0))
	if game.user_player != nearest_already_controlled:
		_fail("troca automatica abandonou o defensor que ja era o mais proximo")
		return
	game._restart_match()
	game.blue_team[0].position = Vector2(600.0, 360.0)
	game.user_player.position = Vector2(200.0, 200.0)
	game.red_team[0].position = Vector2(610.0, 360.0)
	game._set_possession(2, 0)
	if game.user_player.position.distance_to(Vector2(600.0, 360.0)) > 0.1:
		_fail("controle defensivo nao selecionou o jogador azul mais proximo")
		return
	game._restart_match()
	print("SMOKE: troca automática para receptor e defensor mais proximo confirmada")
	if game.possession_side != 0 or game.ball_position.distance_to(game.field_rect.get_center()) > 0.1:
		_fail("pontape inicial azul nao foi configurado no centro")
		return
	game._begin_second_half()
	if game.blue_attacks_right or not game.halftime_done or game.possession_side != 2:
		_fail("intervalo nao inverteu os lados nem concedeu a saida ao vermelho")
		return
	var second_half_left_corner := MatchRules.restart_decision("left_goal_line", 0, false)
	var second_half_right_corner := MatchRules.restart_decision("right_goal_line", 1, false)
	if second_half_left_corner["team"] != 1 or second_half_left_corner["kind"] != "CORNER":
		_fail("escanteio do segundo tempo na linha esquerda incorreto")
		return
	if second_half_right_corner["team"] != 0 or second_half_right_corner["kind"] != "CORNER":
		_fail("escanteio do segundo tempo na linha direita incorreto")
		return
	for defender in game.red_team:
		defender.position = Vector2(400.0, 360.0)
	game.red_keeper.position = Vector2(game.field_rect.position.x + 25.0, 360.0)
	if not game._is_offside(Vector2(300.0, 300.0), Vector2(500.0, 360.0), false):
		_fail("impedimento azul no segundo tempo usou a defesa errada")
		return
	for defender in game.blue_team:
		defender.position = Vector2(800.0, 360.0)
	game.user_player.position = Vector2(800.0, 360.0)
	game.blue_keeper.position = Vector2(game.field_rect.end.x - 25.0, 360.0)
	if not game._is_offside(Vector2(900.0, 300.0), Vector2(700.0, 360.0), true):
		_fail("impedimento vermelho no segundo tempo usou a defesa errada")
		return
	game.ball_position = Vector2(game.field_rect.position.x - 10.0, game.field_rect.get_center().y)
	game._check_goal()
	if game.blue_score != 1 or game.possession_side != 2:
		_fail("gol azul no segundo tempo nao foi computado corretamente")
		return
	game._restart_match()
	var field := Rect2(Vector2(90.0, 55.0), Vector2(1100.0, 610.0))
	var throw_decision := MatchRules.restart_decision("touchline", 0)
	if not MatchRules.is_penalty_area(Vector2(field.end.x - 80.0, field.get_center().y), true, field):
		_fail("area de penalti direita nao foi reconhecida")
		return
	if not MatchRules.is_penalty_area(Vector2(field.position.x + 80.0, field.get_center().y), false, field):
		_fail("area de penalti esquerda nao foi reconhecida")
		return
	if MatchRules.is_penalty_area(Vector2(field.end.x - 80.0, field.position.y + 20.0), true, field):
		_fail("posicao fora da largura da area foi marcada como penalti")
		return
	var left_goal_decision := MatchRules.restart_decision("left_goal_line", 0)
	var corner_decision := MatchRules.restart_decision("right_goal_line", 0)
	if throw_decision["team"] != 1 or throw_decision["kind"] != "THROW_IN":
		_fail("lateral nao foi atribuido ao adversario do ultimo toque")
		return
	if left_goal_decision["team"] != 1 or left_goal_decision["kind"] != "GOAL_KICK":
		_fail("tiro de meta na linha esquerda incorreto")
		return
	if corner_decision["team"] != 1 or corner_decision["kind"] != "CORNER":
		_fail("escanteio na linha direita incorreto")
		return
	var boundary_state := BallPhysics.integrate(Vector2(500.0, 57.0), Vector2(0.0, -100.0), 0.0, 0.0, 0.10, field, 7.0, 48.0, 185.0)
	if boundary_state["out_type"] != "touchline":
		_fail("bola cruzando a lateral nao foi identificada")
		return
	var post_out := MatchRules.classify_out_of_play(Vector2(field.position.x - 10.0, field.get_center().y + 45.0), field, 48.0, 0.0, 7.0)
	if post_out != "left_goal_line":
		_fail("bola que passa por fora da trave foi tratada como gol")
		return
	var goal_mouth := MatchRules.classify_out_of_play(Vector2(field.position.x - 10.0, field.get_center().y + 35.0), field, 48.0, 0.0, 7.0)
	if goal_mouth != "":
		_fail("bola que passa dentro da baliza foi tratada como fora")
		return
	game.last_touch_team = 0
	game.ball_position = Vector2(500.0, 45.0)
	game._handle_out_of_play("touchline")
	if game.possession_side != 2 or game.throw_ins != 1 or game.offside_exempt_team != 1:
		_fail("reposicao de lateral nao entregou posse e excecao de impedimento corretamente")
		return
	print("SMOKE: laterais, escanteios e tiros de meta confirmados")
	var right_defenders: Array[Vector2] = [Vector2(1100.0, 360.0), Vector2(800.0, 200.0), Vector2(760.0, 520.0), Vector2(700.0, 360.0)]
	if not MatchRules.is_offside(Vector2(820.0, 300.0), Vector2(650.0, 360.0), right_defenders, true, 640.0):
		_fail("impedimento no ataque para a direita nao detectado")
		return
	if MatchRules.is_offside(Vector2(790.0, 300.0), Vector2(650.0, 360.0), right_defenders, true, 640.0):
		_fail("jogador atras do penultimo defensor foi marcado impedido")
		return
	var left_defenders: Array[Vector2] = [Vector2(115.0, 360.0), Vector2(390.0, 200.0), Vector2(430.0, 520.0), Vector2(500.0, 360.0)]
	if not MatchRules.is_offside(Vector2(380.0, 300.0), Vector2(600.0, 360.0), left_defenders, false, 640.0):
		_fail("impedimento no ataque para a esquerda nao detectado")
		return
	if MatchRules.is_offside(Vector2(400.0, 300.0), Vector2(600.0, 360.0), left_defenders, false, 640.0):
		_fail("jogador em posicao legal foi marcado impedido")
		return
	game._award_offside(true, Vector2(900.0, 360.0))
	if game.offsides != 1 or game.possession_side != 2:
		_fail("tiro livre indireto do impedimento nao concedido corretamente")
		return
	print("SMOKE: impedimento bilateral e tiro livre indireto confirmados")
	game._award_free_kick(0, Vector2(600.0, 320.0), "TESTE DE TIRO LIVRE")
	if game.free_kicks != 2 or (game.possession_side != 0 and game.possession_side != 1):
		_fail("tiro livre nao foi concedido a equipe correta")
		return
	print("SMOKE: concessao de tiro livre confirmada")
	var free_kicks_before_area_foul: int = game.free_kicks
	game._award_foul(0, game.field_rect.get_center(), "TESTE", game.blue_attacks_right)
	if game.penalty_mode or game.free_kicks != free_kicks_before_area_foul + 1:
		_fail("falta fora da area foi marcada incorretamente como penalti")
		return
	game._award_foul(0, Vector2(game.field_rect.end.x - 90.0, game.field_rect.get_center().y), "TESTE", game.blue_attacks_right)
	if not game.penalty_mode or game.penalty_team != 0 or game.penalties_awarded_blue != 1:
		_fail("falta dentro da area nao gerou penalti azul")
		return
	game._take_penalty(game.user_player, game._blue_attack_direction(), 0.35, 0)
	if not game.penalty_shot_taken or game.ball_velocity.length() < 400.0 or game.blue_shots <= 0:
		_fail("cobranca de penalti azul nao foi executada")
		return
	game.red_keeper.penalties = 1.0
	var low_keeper_penalty_reach: float = game._keeper_save_reach(game.red_keeper)
	var low_penalty_catch_probability: float = game._keeper_catch_probability(game.red_keeper)
	game.red_keeper.penalties = 99.0
	var high_keeper_penalty_reach: float = game._keeper_save_reach(game.red_keeper)
	var high_penalty_catch_probability: float = game._keeper_catch_probability(game.red_keeper)
	if high_keeper_penalty_reach <= low_keeper_penalty_reach or high_penalty_catch_probability <= low_penalty_catch_probability:
		_fail("atributo Penalties do goleiro nao aumentou alcance e probabilidade de defesa")
		return
	game._restart_match()
	game._award_foul(1, Vector2(game.field_rect.position.x + 90.0, game.field_rect.get_center().y), "TESTE", not game.blue_attacks_right)
	if not game.penalty_mode or game.penalty_team != 1 or game.penalties_awarded_red != 1:
		_fail("falta dentro da area nao gerou penalti vermelho")
		return
	game._execute_ai_penalty()
	if not game.penalty_shot_taken or game.ball_velocity.length() < 400.0 or game.red_shots <= 0:
		_fail("cobranca de penalti da IA nao foi executada")
		return
	game._restart_match()
	print("SMOKE: penaltis azul/vermelho e defesa de penalti do goleiro confirmados")
	game._issue_card(game.user_player, false, false)
	if game.user_player.yellow_cards != 1 or game.yellow_cards_blue != 1 or game.user_player.sent_off:
		_fail("primeiro cartao amarelo nao foi registrado corretamente")
		return
	game._issue_card(game.user_player, false, false)
	if not game.user_player.sent_off or game.red_cards_blue != 1:
		_fail("segundo amarelo nao expulsou o jogador")
		return
	var dismissed_position: Vector2 = game.user_player.position
	game._update_teammates(1.0 / 30.0)
	if game.user_player.position != dismissed_position:
		_fail("jogador expulso voltou a participar da partida")
		return
	game._restart_match()
	print("SMOKE: cartoes amarelos, segundo amarelo e expulsao confirmados")
	game.possession_side = 1
	game.possession_index = 0
	game.blue_team[0].position = Vector2(700.0, 300.0)
	game.blue_team[0].velocity = Vector2.ZERO
	var blue_shots_before: int = game.blue_shots
	game._execute_ai_shot(game.blue_team[0], Vector2(game.field_rect.end.x, game.field_rect.get_center().y), true)
	if game.blue_shots != blue_shots_before + 1 or game.ball_velocity.length() <= 0.0:
		_fail("finalizacao variada da IA azul nao foi executada")
		return
	game._set_possession(2, 0)
	game.red_team[0].position = Vector2(500.0, 300.0)
	var red_passes_before: int = game.red_passes
	game._execute_ai_pass(game.red_team[0], Vector2(300.0, 260.0), false)
	if game.red_passes != red_passes_before + 1 or game.ball_velocity.length() <= 0.0:
		_fail("passe variado da IA vermelha nao foi executado")
		return
	print("SMOKE: variacao de finalizacao e passes da IA confirmada")
	game._set_possession(0, -1)
	game._pass_to_teammate(0)
	if game.possession_side != -1 or game.ball_velocity.length() <= 0.0:
		_fail("passe curto nao liberou a bola")
		return
	print("SMOKE: passe curto confirmado")
	game._set_possession(0, -1)
	game._pass_to_teammate(3)
	if game.ball_vertical_velocity <= 0.0:
		_fail("passe alto nao aplicou elevacao")
		return
	print("SMOKE: passe alto confirmado")
	game._set_possession(0, -1)
	var user_shots_before: int = game.blue_shots
	game._shoot_ball("TRIVELA", 0.94, true)
	if absf(game.ball_curve) < 1.0 or game.blue_shots != user_shots_before + 1:
		_fail("finalizacao de trivela sem efeito ou estatistica")
		return
	print("SMOKE: finalizacao com efeito confirmada")
	game._set_possession(0, -1)
	game._shoot_ball("BICO", 1.0)
	if game.ball_velocity.length() <= 0.0:
		_fail("bico nao gerou velocidade")
		return
	print("SMOKE: bico confirmado")
	game.blue_score = 2
	game.red_score = 1
	game._restart_match()
	if game.blue_score != 0 or game.red_score != 0 or game.match_time != 0.0 or not game.blue_attacks_right or game.halftime_done:
		_fail("reinicio nao restaurou primeiro tempo e lado inicial")
		return
	print("SMOKE: reinicio confirmado")
	var keeper_reach_before: float = game._keeper_save_reach(game.red_keeper)
	game.red_keeper.gk_diving = 99.0
	var keeper_reach_after: float = game._keeper_save_reach(game.red_keeper)
	if keeper_reach_after <= keeper_reach_before:
		_fail("atributo de mergulho nao aumenta alcance do goleiro")
		return
	game.possession_side = -1
	game.ball_position = Vector2(game.field_rect.end.x - 90.0, game.field_rect.get_center().y)
	game.red_keeper.position.x = game.field_rect.end.x - 25.0
	game._update_goalkeepers(0.5)
	if game.red_keeper.position.x >= game.field_rect.end.x - 25.0:
		_fail("goleiro nao ajustou profundidade em aproximacao adversaria")
		return
	game.ball_position = Vector2(game.field_rect.end.x + 10.0, game.field_rect.get_center().y)
	game.ball_height = 0.0
	game._check_goal()
	if game.blue_score != 1:
		_fail("gol valido nao atualizou placar")
		return
	if game.ball_position.distance_to(game.field_rect.get_center()) > 0.1 or game.possession_side != 2:
		_fail("gol nao reiniciou com pontape inicial da equipe que sofreu")
		return
	if game.red_team[0].position.distance_to(game.field_rect.get_center()) > 23.0:
		_fail("jogador do pontape inicial nao foi posicionado no centro")
		return
	print("SMOKE: gol e pontape inicial adversario confirmados")
	if game.match_clock_running:
		_fail("cronometro deveria parar antes da nova saida")
		return
	for frame in range(6):
		game._process(1.0 / 30.0)
	if game.match_time > 0.001:
		_fail("cronometro avancou com bola parada antes da saida")
		return
	game._release_ball(Vector2(260.0, 0.0))
	if not game.match_clock_running:
		_fail("cronometro nao iniciou quando a bola entrou em jogo")
		return
	print("SMOKE: cronometro parado na saida e retomado com a bola em jogo")
	print("SMOKE: simulando partida completa")
	for frame in range(10000):
		# O teste automatizado simula o comando do usuário para não deixar
		# uma cobrança azul aguardando entrada física indefinidamente.
		if game.penalty_mode and game.penalty_team == 0 and not game.penalty_shot_taken:
			game._take_penalty(game.user_player, game._blue_attack_direction(), 0.0, 0)
		game._process(1.0 / 30.0)
	print("SMOKE: tempo final %.3f | pausado=%s | finalizado=%s" % [game.match_time, str(game.match_paused), str(game.match_finished)])
	if not game.match_finished or game.match_time < 179.9 or not game.halftime_done or game.blue_attacks_right:
		_fail("partida nao concluiu os dois tempos ou nao trocou de lado")
		return
	if game.blue_team.size() != 9 or game.red_team.size() != 10:
		_fail("elencos foram corrompidos durante a partida")
		return
	if not game.user_player.sent_off and not game.field_rect.has_point(game.user_player.position):
		_fail("jogador controlado ativo saiu dos limites do campo")
		return
	for athlete in game.blue_team:
		if athlete.sent_off:
			continue
		if not game.field_rect.has_point(athlete.position):
			_fail("jogador azul saiu dos limites do campo")
			return
	for athlete in game.red_team:
		if athlete.sent_off:
			continue
		if not game.field_rect.has_point(athlete.position):
			_fail("jogador vermelho saiu dos limites do campo")
			return
	print("SMOKE: simulacao de partida completa concluida; placar %d x %d" % [game.blue_score, game.red_score])
	game.queue_free()
	finished = true
	print("SMOKE TEST OK")
	quit(0)