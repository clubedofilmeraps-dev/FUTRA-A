extends Control

const MATCH_SCENE := "res://scenes/main.tscn"
const BUILD_LABEL := "BETA 0.2.0"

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

	var pitch := Control.new()
	pitch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.add_child(pitch)
	pitch.draw.connect(_draw_background_pitch.bind(pitch))

	var wash := ColorRect.new()
	wash.color = Color(0.025, 0.08, 0.05, 0.58)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wash)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 480)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101d18")
	style.border_color = Color("#c8a85a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 44
	style.content_margin_right = 44
	style.content_margin_top = 32
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 15)
	panel.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "FUTEBOL • SIMULAÇÃO 2D • 11 CONTRA 11"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_color_override("font_color", Color("#d7c58c"))
	eyebrow.add_theme_font_size_override("font_size", 14)
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "FUTRAÇA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#f3f5e9"))
	title.add_theme_font_size_override("font_size", 56)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Controle o jogo. Faça a diferença."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("#aab8ad"))
	subtitle.add_theme_font_size_override("font_size", 16)
	column.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 10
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
	footer.text = BUILD_LABEL + "  •  GODOT 4.5.1"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#718278"))
	footer.add_theme_font_size_override("font_size", 11)
	column.add_child(footer)

	controls_panel = PanelContainer.new()
	controls_panel.visible = false
	controls_panel.custom_minimum_size = Vector2(490, 390)
	var controls_style := StyleBoxFlat.new()
	controls_style.bg_color = Color("#172820")
	controls_style.border_color = Color("#c8a85a")
	controls_style.set_border_width_all(1)
	controls_style.set_corner_radius_all(10)
	controls_style.content_margin_left = 24
	controls_style.content_margin_right = 24
	controls_style.content_margin_top = 20
	controls_style.content_margin_bottom = 20
	controls_panel.add_theme_stylebox_override("panel", controls_style)
	var controls_column := VBoxContainer.new()
	controls_column.add_theme_constant_override("separation", 11)
	controls_panel.add_child(controls_column)

	var controls_title := Label.new()
	controls_title.text = "COMANDOS DA PARTIDA"
	controls_title.add_theme_color_override("font_color", Color("#f3f5e9"))
	controls_title.add_theme_font_size_override("font_size", 22)
	controls_column.add_child(controls_title)

	var controls_text := Label.new()
	controls_text.text = "MOVIMENTAÇÃO\nWASD ou setas: movimentar • Shift: correr\n\nCOM A BOLA\nJ: passe curto • K: passe alto/cruzamento\nL: passe em profundidade • I: finalizar\nE + I: chapa • Q + I: cavadinha • Ctrl + I: trivela\n\nSEM A BOLA\nJ: conter • I: desarme em pé • K: carrinho\nTab: trocar jogador • L: saída do goleiro perto da área\n\nPARTIDA\nP: pausar/retomar • R: reiniciar • Esc: pausar\nEsc novamente, com a partida pausada: voltar ao menu\n\nControle: analógico esquerdo, RT correr, A passe/conter,\nX passe alto/carrinho, Y profundidade/saída, B chute/desarme."
	controls_text.add_theme_color_override("font_color", Color("#c5d0c8"))
	controls_text.add_theme_font_size_override("font_size", 13)
	controls_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_column.add_child(controls_text)

	var close_button := _make_button("VOLTAR", false)
	close_button.pressed.connect(_toggle_controls)
	controls_column.add_child(close_button)
	center.add_child(controls_panel)

func _draw_background_pitch(control: Control) -> void:
	var size := control.size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var field := Rect2(size * 0.12, size * 0.76)
	control.draw_rect(field, Color(0.10, 0.34, 0.22, 0.16), false, 3.0)
	control.draw_line(Vector2(size.x * 0.5, field.position.y), Vector2(size.x * 0.5, field.end.y), Color(0.78, 0.85, 0.76, 0.13), 2.0)
	control.draw_arc(field.get_center(), size.y * 0.12, 0.0, TAU, 48, Color(0.78, 0.85, 0.76, 0.13), 2.0)

func _make_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 52)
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
