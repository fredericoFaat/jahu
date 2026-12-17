extends Control

## ATO 5 — Las Palmas: organização da equipe.
## Minijogo: Quem deve resolver cada problema? (Associação de personagens, ferramentas e problemas).

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const CREW_DATA: Array[Dictionary] = [
	{
		"id": "barros",
		"name": "João Ribeiro de Barros",
		"tool_title": "Comandante e Piloto\n(Cartas de Voo e Comando)",
		"problem_title": "Definir a rota segura e autorizar a janela meteorológica para Cabo Verde."
	},
	{
		"id": "braga",
		"name": "Newton Braga",
		"tool_title": "Navegador e Co-piloto\n(Sextante e Cálculos de Deriva)",
		"problem_title": "Recalcular a posição astronômica e corrigir o desvio da bússola oceânica."
	},
	{
		"id": "cinquini",
		"name": "Vasco Cinquini",
		"tool_title": "Mecânico de Voo\n(Chaves de Motor e Manutenção)",
		"problem_title": "Ajustar a carburação e vedar o sistema de combustível após a escala."
	}
]

var _selected_crew_id: String = ""
var _assigned_tools: Dictionary = {}
var _assigned_problems: Dictionary = {}
var _errors: int = 0

var _crew_cards: Dictionary = {}
var _crew_status_labels: Dictionary = {}
var _tool_buttons: Dictionary = {}
var _problem_buttons: Dictionary = {}

var _feedback_label: Label
var _progress_label: Label
var _briefing_overlay: ColorRect
var _result_overlay: ColorRect
var _result_desc: Label


func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_hud()
	_build_columns()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex: Texture2D = null
	if ResourceLoader.exists("res://assets/art/menu_bg.jpg"):
		tex = load("res://assets/art/menu_bg.jpg") as Texture2D
	if tex:
		bg.texture = tex
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.08, 0.06, 0.04, 0.78)
	add_child(shade)


func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 12
	top_bar.offset_bottom = 90
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#24170f"), COLOR_GOLD))
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(115, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "ATO 5 — LAS PALMAS: ORGANIZAÇÃO DA EQUIPE"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "1º Selecione um integrante à esquerda, depois associe sua função/ferramenta e seu problema."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Completos: 0 / 3"
	_progress_label.add_theme_font_size_override("font_size", 20)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_columns() -> void:
	var grid := HBoxContainer.new()
	grid.offset_left = 24
	grid.offset_top = 108
	grid.offset_right = 1256
	grid.offset_bottom = 694
	grid.add_theme_constant_override("separation", 18)
	add_child(grid)

	# Coluna 1: Integrantes da equipe
	var col_crew := _make_column_panel("1. INTEGRANTES DA EQUIPE", grid)
	for c in CREW_DATA:
		var cid: String = c["id"]
		var card := PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, Color("#8a6b42")))
		col_crew.add_child(card)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 6)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vbox)

		var name_lbl := Label.new()
		name_lbl.text = c["name"]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 17)
		name_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		var st := Label.new()
		st.text = "Função: (pendente)\nProblema: (pendente)"
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.add_theme_font_size_override("font_size", 13)
		st.add_theme_color_override("font_color", COLOR_INK)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(st)

		_crew_cards[cid] = card
		_crew_status_labels[cid] = st

		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton:
				var mb := event as InputEventMouseButton
				if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
					_select_crew(cid, c["name"])
		)

	# Coluna 2: Funções e Ferramentas (embaralhadas)
	var col_tools := _make_column_panel("2. FUNÇÕES E FERRAMENTAS", grid)
	var shuffled_tools := CREW_DATA.duplicate()
	shuffled_tools.shuffle()
	for t in shuffled_tools:
		var tid: String = t["id"]
		var btn := _make_button(t["tool_title"], false, 130)
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void: _on_tool_clicked(tid))
		col_tools.add_child(btn)
		_tool_buttons[tid] = btn

	# Coluna 3: Problemas em Las Palmas (embaralhados)
	var col_probs := _make_column_panel("3. PROBLEMAS A RESOLVER", grid)
	var shuffled_probs := CREW_DATA.duplicate()
	shuffled_probs.shuffle()
	for p in shuffled_probs:
		var pid: String = p["id"]
		var btn := _make_button(p["problem_title"], false, 130)
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void: _on_problem_clicked(pid))
		col_probs.add_child(btn)
		_problem_buttons[pid] = btn


func _make_column_panel(title_text: String, parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.85), COLOR_GOLD))
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COLOR_GOLD)
	vbox.add_child(lbl)

	return vbox


func _build_briefing_overlay() -> void:
	_briefing_overlay = ColorRect.new()
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	add_child(_briefing_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 420)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "ATO 5 — LAS PALMAS: ORGANIZAÇÃO DA EQUIPE"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Em Las Palmas (Ilhas Canárias), antes do grande salto oceânico rumo a Cabo Verde, o Jahu enfrenta ajustes técnicos, cálculos de navegação e decisões de rota. Cada tripulante precisa assumir exatamente sua função histórica."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "MINIJOGO — QUEM DEVE RESOLVER CADA PROBLEMA?\n1) Clique em um integrante da equipe na coluna da esquerda.\n2) Em seguida, clique na função/ferramenta e no problema que pertencem a ele, respeitando os registros históricos."
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("ORGANIZAR EQUIPE >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(280, 52)
	start_btn.pressed.connect(func() -> void: _briefing_overlay.visible = false)
	vbox.add_child(start_btn)


func _build_result_overlay() -> void:
	_result_overlay = ColorRect.new()
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	_result_overlay.visible = false
	add_child(_result_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 340)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "EQUIPE PRONTA PARA DECOLAR!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	vbox.add_child(title)

	_result_desc = Label.new()
	_result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 16)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(_result_desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)

	var next_btn := _make_button("DECOLAR PARA SANTIAGO >>", true, 48)
	next_btn.custom_minimum_size = Vector2(270, 48)
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(3)
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	row.add_child(next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 48)
	menu_btn.custom_minimum_size = Vector2(200, 48)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)


func _select_crew(cid: String, cname: String) -> void:
	_selected_crew_id = cid
	_refresh_crew_cards()
	_feedback_label.text = "Selecionado: %s — escolha sua função/ferramenta e seu problema." % cname
	_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)


func _on_tool_clicked(tid: String) -> void:
	if _selected_crew_id == "":
		_feedback_label.text = "Selecione primeiro um integrante da equipe na coluna à esquerda!"
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		return
	if _assigned_tools.has(tid):
		return

	if tid == _selected_crew_id:
		_assigned_tools[tid] = true
		var btn: Button = _tool_buttons[tid]
		btn.disabled = true
		btn.add_theme_stylebox_override("disabled", _make_panel_style(Color("#d9ecc7"), Color("#2f6f2e")))
		_feedback_label.text = "✓ Função/ferramenta associada corretamente!"
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
		_refresh_crew_cards()
		_check_completion()
	else:
		_errors += 1
		_feedback_label.text = "✗ Associação incorreta! Esta função não pertence a este tripulante nos registros históricos."
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _on_problem_clicked(pid: String) -> void:
	if _selected_crew_id == "":
		_feedback_label.text = "Selecione primeiro um integrante da equipe na coluna à esquerda!"
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		return
	if _assigned_problems.has(pid):
		return

	if pid == _selected_crew_id:
		_assigned_problems[pid] = true
		var btn: Button = _problem_buttons[pid]
		btn.disabled = true
		btn.add_theme_stylebox_override("disabled", _make_panel_style(Color("#d9ecc7"), Color("#2f6f2e")))
		_feedback_label.text = "✓ Problema atribuído corretamente ao responsável!"
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
		_refresh_crew_cards()
		_check_completion()
	else:
		_errors += 1
		_feedback_label.text = "✗ Este problema deve ser resolvido por outro integrante da equipe."
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _refresh_crew_cards() -> void:
	var completed := 0
	for c in CREW_DATA:
		var cid: String = c["id"]
		var has_t := _assigned_tools.has(cid)
		var has_p := _assigned_problems.has(cid)
		var done := has_t and has_p
		if done:
			completed += 1

		var card: PanelContainer = _crew_cards[cid]
		var st: Label = _crew_status_labels[cid]
		st.text = "Função: %s\nProblema: %s" % [
			"✓ Associada" if has_t else "(pendente)",
			"✓ Associado" if has_p else "(pendente)"
		]

		if done:
			card.add_theme_stylebox_override("panel", _make_panel_style(Color("#d9ecc7"), Color("#2f6f2e")))
		elif cid == _selected_crew_id:
			card.add_theme_stylebox_override("panel", _make_panel_style(Color("#fff3d4"), COLOR_CRIMSON))
		else:
			card.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, Color("#8a6b42")))

	_progress_label.text = "Completos: %d / 3" % completed


func _check_completion() -> void:
	if _assigned_tools.size() >= CREW_DATA.size() and _assigned_problems.size() >= CREW_DATA.size():
		_result_desc.text = "Excelente liderança! Cada tripulante assumiu sua função histórica em Las Palmas.\nO Jahu está pronto para voar rumo a Santiago (Cabo Verde)!\n(Associações incorretas: %d)" % _errors
		_result_overlay.visible = true


func _make_button(label_text: String, primary: bool, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(200, min_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
	var bg := COLOR_CRIMSON if primary else COLOR_PARCHMENT
	var fg := COLOR_CREAM if primary else COLOR_INK
	var bd := COLOR_GOLD if primary else Color("#7a5c38")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("#1f571e"))
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, bd))
	btn.add_theme_stylebox_override("hover", _make_panel_style(COLOR_CRIMSON_HOVER if primary else Color("#faf0da"), COLOR_GOLD))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.2), bd))
	return btn


func _make_panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb
