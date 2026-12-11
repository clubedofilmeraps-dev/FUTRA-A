extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("PROTOTYPE TEST FAILED: " + reason)
	quit(1)

func _run() -> void:
	var packed := load("res://scenes/prototype_match.tscn") as PackedScene
	if packed == null:
		_fail("nova cena nao carregou")
		return
	var match_node := packed.instantiate()
	root.add_child(match_node)
	await process_frame
	if match_node.players.size() != 22:
		_fail("a partida nao criou 22 atletas")
		return
	if match_node.selected_player < 0 or match_node.selected_player >= 11:
		_fail("jogador controlavel nao pertence ao time azul")
		return
	var initial_clock: float = match_node.clock
	match_node._physics_process(1.0 / 60.0)
	if match_node.clock >= initial_clock:
		_fail("relogio nao avancou")
		return
	match_node.carrier = match_node.selected_player
	match_node._kick_ball(match_node.selected_player, true, false)
	if match_node.carrier != -1 or match_node.ball_velocity.length() < 100.0:
		_fail("chute nao liberou a bola com velocidade")
		return
	match_node.ball_position = Vector2(match_node.FIELD.end.x + 10.0, match_node.CENTER.y)
	match_node._check_goals()
	if match_node.score[0] != 1:
		_fail("gol azul nao atualizou o placar")
		return
	match_node.paused = true
	var paused_clock: float = match_node.clock
	match_node._physics_process(0.5)
	if match_node.clock != paused_clock:
		_fail("relogio avancou durante a pausa")
		return
	print("PROTOTYPE TEST OK: 22 atletas, relogio, chute, gol e pausa")
	match_node.queue_free()
	quit(0)
