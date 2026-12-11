extends SceneTree

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("SMOKE TEST: cena principal nao foi carregada")
		quit(1)
		return
	var game = packed.instantiate()
	root.add_child(game)
	await process_frame
	var player_count: int = 1 + game.blue_team.size() + 1 + game.red_team.size() + 1
	if player_count != 22:
		push_error("SMOKE TEST: esperado 22 atletas, encontrado %d" % player_count)
		quit(1)
		return
	if game.blue_team.size() != 9 or game.red_team.size() != 10:
		push_error("SMOKE TEST: composicao dos elencos incorreta")
		quit(1)
		return
	game.blue_score = 3
	game.red_score = 2
	game._restart_match()
	if game.blue_score != 0 or game.red_score != 0 or game.match_time != 0.0:
		push_error("SMOKE TEST: reinicio nao zerou placar/cronometro")
		quit(1)
		return
	game._set_possession(0, -1)
	game._pass_to_teammate(0)
	if game.possession_side != -1 or game.ball_velocity.length() <= 0.0:
		push_error("SMOKE TEST: passe nao liberou a bola")
		quit(1)
		return
	print("SMOKE TEST OK: 22 atletas, reinicio e passe verificados")
	game.queue_free()
	quit(0)