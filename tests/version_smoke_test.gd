extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("VERSION TEST FAILED: " + reason)
	quit(1)

func _run() -> void:
	var menu_scene := load("res://scenes/menu.tscn") as PackedScene
	if menu_scene == null:
		_fail("menu nao carregou")
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	if menu.MATCH_SCENE != "res://scenes/main.tscn":
		_fail("botao jogar nao aponta para o motor completo da partida")
		return
	if menu.play_button == null or menu.controls_panel == null:
		_fail("menu nao construiu os botoes essenciais")
		return
	if menu.controls_panel.visible:
		_fail("painel de controles deve iniciar fechado")
		return
	var match_scene := load(menu.MATCH_SCENE) as PackedScene
	if match_scene == null:
		_fail("cena completa da partida nao carregou")
		return
	var match_node := match_scene.instantiate()
	root.add_child(match_node)
	await process_frame
	var actors: Array = [match_node.user_player, match_node.blue_keeper, match_node.red_keeper]
	actors.append_array(match_node.blue_team)
	actors.append_array(match_node.red_team)
	if actors.size() != 22:
		_fail("versao nova nao inicializou 22 atletas")
		return
	if match_node.field_rect.size.x < 1150.0 or match_node.field_rect.size.y < 625.0:
		_fail("campo da partida completa nao foi inicializado")
		return
	print("VERSION TEST OK: menu, cena principal e 22 atletas")
	menu.queue_free()
	match_node.queue_free()
	quit(0)
