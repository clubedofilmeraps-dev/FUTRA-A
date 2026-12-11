extends Control

const MATCH_SCENE := "res://scenes/prototype_match.tscn"

var controls_panel: PanelContainer
var play_button: Button

func _ready() -> void:
	_build_interface()
	play_button.grab_focus()

func _build_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("#07140f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var wash := ColorRect.new()
	wash.color = Color(0.05, 0.20, 0.12, 0.55)
	wash.position = Vector2(0, 0)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wash)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 500)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101d18")
	style.border_color = Color("#c8a85a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 42
	style.content_margin_right = 42
	style.content_margin_top = 34
	style.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "FUTEBOL • SIMULAÇÃO 2D"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_color_override("font_color", Color("#d7c58c"))
	eyebrow.add_theme_font_size_override("font_size", 15)
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "FUTRAÇA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#f3f5e9"))
	title.add_theme_font_size_override("font_size", 52)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sinta cada jogada. Construa sua história."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("#aab8ad"))
	subtitle.add_theme_font_size_override("font_size", 16)
	column.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	column.add_child(spacer)

	play_button = _make_button("JOGAR PARTIDA", true)
	play_button.pressed.connect(_start_match)
	column.add_child(play_button)

	var controls_button := _make_button("CONTROLES", false)
	controls_button.pressed.connect(_toggle_controls)
	column.add_child(controls_button)

	var quit_button := _make_button("SAIR", false)
	quit_button.pressed.connect(_quit_game)
	column.add_child(quit_button)

	var footer := Label.new()
	footer.text = "VERSÃO EM DESENVOLVIMENTO • FUTRAÇA"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#718278"))
	footer.add_theme_font_size_override("font_size", 11)
	column.add_child(footer)

	controls_panel = PanelContainer.new()
	controls_panel.visible = false
	controls_panel.position = Vector2(0, 0)
	controls_panel.custom_minimum_size = Vector2(420, 250)
	var controls_style := StyleBoxFlat.new()
	controls_style.bg_color = Color("#172820")
	controls_style.border_color = Color("#c8a85a")
	controls_style.set_border_width_all(1)
	controls_style.set_corner_radius_all(10)
	controls_style.content_margin_left = 22
	controls_style.content_margin_right = 22
	controls_style.content_margin_top = 18
	controls_style.content_margin_bottom = 18
	controls_panel.add_theme_stylebox_override("panel", controls_style)
	var controls_column := VBoxContainer.new()
	controls_column.add_theme_constant_override("separation", 10)
	controls_panel.add_child(controls_column)
	var controls_title := Label.new()
	controls_title.text = "COMANDOS DA PARTIDA"
	controls_title.add_theme_color_override("font_color", Color("#f3f5e9"))
	controls_title.add_theme_font_size_override("font_size", 20)
	controls_column.add_child(controls_title)
	var controls_text := Label.new()
	controls_text.text = "WASD / analógico: movimentar\nShift / RT: correr\nJ / A: passe curto • K / X: passe alto\nL / Y: passe em profundidade\nI / B: chutar • E + I: chapa\nQ + I: cavadinha • Ctrl + I: trivela\nB: desarme • X: carrinho (sem a bola)\nLB / Tab: trocar jogador • P / Start: pausar\nEsc: pausar ou voltar ao menu após a partida"
	controls_text.add_theme_color_override("font_color", Color("#c5d0c8"))
	controls_text.add_theme_font_size_override("font_size", 14)
	controls_column.add_child(controls_text)
	var close_button := _make_button("FECHAR", false)
	close_button.pressed.connect(_toggle_controls)
	controls_column.add_child(close_button)
	center.add_child(controls_panel)

func _make_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 54)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 18 if primary else 15)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#b99a50") if primary else Color("#24382d")
	normal.border_color = Color("#d8c17c") if primary else Color("#53685a")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#d0b263") if primary else Color("#304a39")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#92783e") if primary else Color("#1b2b22")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", Color("#10170f") if primary else Color("#edf2e9"))
	button.add_theme_color_override("font_hover_color", Color("#10170f") if primary else Color.WHITE)
	return button

func _toggle_controls() -> void:
	controls_panel.visible = not controls_panel.visible
	if controls_panel.visible:
		var close_button := controls_panel.get_child(0).get_child(2) as Button
		if close_button != null:
			close_button.grab_focus()
	else:
		play_button.grab_focus()

func _start_match() -> void:
	get_tree().change_scene_to_file(MATCH_SCENE)

func _quit_game() -> void:
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and controls_panel.visible:
		_toggle_controls()