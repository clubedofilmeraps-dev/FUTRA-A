extends SceneTree

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _fail(message: String) -> void:
	push_error("SMOKE TEST: " + message)
	quit(1)

func _run_smoke_test() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		_fail("cena principal nao foi carregada")
		return
	var game = packed.instantiate()
	root.add_child(game)
	var player_count: int = 1 + game.blue_team.size() + 1 + game.red_team.size() + 1
	if player_count != 22:
		_fail("esperado 22 atletas, encontrado %d" % player_count)
		return
	if game.blue_team.size() != 9 or game.red_team.size() != 10:
		_fail("composicao dos elencos incorreta")
		return
	if game.blue_keeper.gk_penalty_saving <= 0.0:
		_fail("goleiro sem atributo de defesa de penaltis")
		return
	game.blue_score = 3
	game.red_score = 2
	game._restart_match()
	if game.blue_score != 0 or game.red_score != 0 or game.match_time != 0.0:
		_fail("reinicio nao zerou placar/cronometro")
		return
	game._set_possession(0, -1)
	game._pass_to_teammate(0)
	if game.possession_side != -1 or game.ball_velocity.length() <= 0.0:
		_fail("passe nao liberou a bola")
		return
	game.ball_position = Vector2(game.field_rect.end.x + 10.0, game.field_rect.get_center().y)
	game.ball_height = 0.0
	game._check_goal()
	if game.blue_score != 1:
		_fail("gol valido nao atualizou o placar")
		return
	if game.ball_position.distance_to(game.field_rect.get_center()) > 0.1:
		_fail("bola nao voltou ao centro apos o gol")
		return
	print("SMOKE TEST OK: 22 atletas, goleiro, reinicio, passe e gol verificados")
	game.queue_free()
	quit(0)
