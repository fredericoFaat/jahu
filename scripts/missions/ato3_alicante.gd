extends Control

## ATO 3 — Alicante: a detenção.
## Minijogo: Monte o processo de liberação (sequência de cliques em documentos espalhados).

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const PROCESS_STEPS: Array[Dictionary] = [
	{
		"step": 1,
		"id": "pessoais",
		"title": "Documentos Pessoais\nda Tripulação",
		"detail": "Passaportes e brevês de João Ribeiro de Barros, Newton Braga e Vasco Cinquini.",
		"stamp": "TRIPULAÇÃO"
	},
	{
		"step": 2,
		"id": "aeronave",
		"title": "Documentos da\nAeronave",
		"detail": "Certificado de matrícula e aeronavegabilidade do hidroavião S.55 'Jahu'.",
		"stamp": "AERONAVE"
	},
	{
		"step": 3,
		"id": "viagem",
		"title": "Registros da\nViagem",
		"detail": "Diário de bordo, plano de voo e autorizações da escala Gênova–Alicante.",
		"stamp": "ROTA DE VOO"
	},
	{
		"step": 4,
		"id": "diplomatica",
		"title": "Comunicação\nDiplomática",
		"detail": "Ofício consular e telegrama oficial solicitando a liberação do voo.",
		"stamp": "CONSULADO"
	}
]

const DISTRACTOR_DOCS: Array[Dictionary] = [
	{
		"id": "hospedagem",
		"title": "Recibo de\nHospedagem",
		"detail": "Fatura de hotel da equipe na passagem anterior.",
		"stamp": "ARQUIVO"
	},
	{
		"id": "jornal",
		"title": "Recorte de\nJornal Local",
		"detail": "Notícia sobre a chegada do hidroavião ao porto espanhol.",
		"stamp": "IMPRENSA"
	}
]

# Posições espalhadas sobre a mesa (1280x720) e pequenas inclinações para aspecto natural
const DESK_SLOTS: Array[Dictionary] = [
	{"pos": Vector2(64, 150), "rot": -4.0},
	{"pos": Vector2(318, 138), "rot": 3.5},
	{"pos": Vector2(576, 156), "rot": -2.5},
	{"pos": Vector2(84, 405), "rot": 4.2},
	{"pos": Vector2(342, 418), "rot": -3.8},
	{"pos": Vector2(598, 398), "rot": 2.8}
]

var _current_step_index: int = 0
var _errors: int = 0
var _desk_layer: Control
var _step_labels: Array[Label] = []
var _feedback_label: Label
var _progress_label: Label

var _briefing_overlay: ColorRect
var _result_overlay: ColorRect
var _result_desc: Label

var _doc_cards: Array[PanelContainer] = []


func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_hud()
	_build_desk_and_dossier()
	_build_briefing_overlay()
	_build_result_overlay()
	_spawn_documents()
	_briefing_overlay.visible = true


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := load("res://assets/art/menu_bg.jpg") as Texture2D
	if tex:
		bg.texture = tex
	add_child(bg)

	var desk_tint := ColorRect.new()
	desk_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk_tint.color = Color(0.14, 0.08, 0.04, 0.84)
	add_child(desk_tint)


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
	title.text = "ATO 3 — ALICANTE: A DETENÇÃO (PROCESSO DE LIBERAÇÃO)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Clique nos documentos da mesa na ordem correta do processo (1 a 4)."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Etapa: 1 / 4"
	_progress_label.add_theme_font_size_override("font_size", 20)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_desk_and_dossier() -> void:
	# Área da mesa (esquerda) onde os documentos ficam espalhados
	var desk_frame := PanelContainer.new()
	desk_frame.offset_left = 22
	desk_frame.offset_top = 104
	desk_frame.offset_right = 870
	desk_frame.offset_bottom = 696
	desk_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.14, 0.08, 0.78), Color("#8a6b42")))
	add_child(desk_frame)

	_desk_layer = Control.new()
	_desk_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desk_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desk_layer)

	# Pasta do Processo (direita) mostrando a ordem correta
	var dossier := PanelContainer.new()
	dossier.offset_left = 890
	dossier.offset_top = 104
	dossier.offset_right = 1258
	dossier.offset_bottom = 696
	dossier.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	add_child(dossier)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	dossier.add_child(vbox)

	var h := Label.new()
	h.text = "PROCESSO DE LIBERAÇÃO"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 21)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var sub := Label.new()
	sub.text = "Ordem obrigatória para protocolar nas autoridades de Alicante:"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(sub)

	var step_texts := [
		"1. Documentos pessoais da tripulação",
		"2. Documentos da aeronave",
		"3. Registros da viagem",
		"4. Comunicação diplomática"
	]
	for i in range(step_texts.size()):
		var step_panel := PanelContainer.new()
		step_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
		vbox.add_child(step_panel)

		var lbl := Label.new()
		lbl.text = "○ " + step_texts[i]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		step_panel.add_child(lbl)
		_step_labels.append(lbl)

	_refresh_dossier_highlights()


func _build_briefing_overlay() -> void:
	_briefing_overlay = ColorRect.new()
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	add_child(_briefing_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 440)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "ATO 3 — ALICANTE: A DETENÇÃO"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 28)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Após decolar de Gênova, o hidroavião 'Jahu' é retido pelas autoridades em Alicante, na Espanha, por questões burocráticas e diplomáticas. Para retomar a travessia do Atlântico, João Ribeiro de Barros precisa montar rapidamente o processo oficial de liberação."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR (SEQUÊNCIA DE CLIQUES):\nClique nos documentos espalhados sobre a mesa na ordem exata do processo:\n1. Documentos pessoais dos integrantes da tripulação\n2. Documentos da aeronave\n3. Registros da viagem\n4. Comunicação diplomática"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("MONTAR PROCESSO >>", true, 52)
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
	title.text = "JAHU LIBERADO EM ALICANTE!"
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

	var next_btn := _make_button("PRÓXIMA MISSÃO >>", true, 48)
	next_btn.custom_minimum_size = Vector2(240, 48)
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(2)
		get_tree().change_scene_to_file(NEXT_MISSION_SCENE)
	)
	row.add_child(next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 48)
	menu_btn.custom_minimum_size = Vector2(200, 48)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)


func _spawn_documents() -> void:
	for card in _doc_cards:
		if is_instance_valid(card):
			card.queue_free()
	_doc_cards.clear()

	var all_docs: Array[Dictionary] = []
	for s in PROCESS_STEPS:
		all_docs.append(s)
	for d in DISTRACTOR_DOCS:
		all_docs.append(d)
	all_docs.shuffle()

	for i in range(all_docs.size()):
		var doc: Dictionary = all_docs[i]
		var slot: Dictionary = DESK_SLOTS[i]
		var card := _create_document_card(doc, slot["pos"], slot["rot"])
		_desk_layer.add_child(card)
		_doc_cards.append(card)


func _create_document_card(doc: Dictionary, pos: Vector2, rot_deg: float) -> PanelContainer:
	var card := PanelContainer.new()
	card.position = pos
	card.custom_minimum_size = Vector2(236, 210)
	card.rotation_degrees = rot_deg
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", _make_panel_style(Color("#f3e6ca"), Color("#8a6b42")))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	var stamp := Label.new()
	stamp.text = "[ %s ]" % doc["stamp"]
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_theme_font_size_override("font_size", 12)
	stamp.add_theme_color_override("font_color", COLOR_CRIMSON)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(stamp)

	var title := Label.new()
	title.text = doc["title"]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(title)

	var detail := Label.new()
	detail.text = doc["detail"]
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 13)
	detail.add_theme_color_override("font_color", Color("#4a3423"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(detail)

	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "CLIQUE PARA ANEXAR"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 12)
	status.add_theme_color_override("font_color", Color("#7a5c38"))
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(status)

	var doc_id: String = doc["id"]
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_on_document_clicked(doc_id, card, status)
	)
	return card


func _on_document_clicked(doc_id: String, card: PanelContainer, status_lbl: Label) -> void:
	if _current_step_index >= PROCESS_STEPS.size():
		return
	if card.has_meta("done"):
		return

	var expected: Dictionary = PROCESS_STEPS[_current_step_index]
	if doc_id == expected["id"]:
		card.set_meta("done", true)
		card.add_theme_stylebox_override("panel", _make_panel_style(Color("#d9ecc7"), Color("#2f6f2e")))
		status_lbl.text = "✓ ANEXADO (PASSO %d)" % expected["step"]
		status_lbl.add_theme_color_override("font_color", Color("#1f571e"))

		_current_step_index += 1
		_refresh_dossier_highlights()
		_feedback_label.text = "✓ Passo %d concluído! Documento anexado ao processo." % expected["step"]
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

		if _current_step_index >= PROCESS_STEPS.size():
			_progress_label.text = "Concluído!"
			_result_desc.text = "Você montou o processo de liberação na ordem correta!\nCom a documentação da tripulação, da aeronave, os registros da viagem e o ofício diplomático protocolados, o Jahu foi liberado para seguir rumo a Gibraltar.\n(Cliques fora de ordem: %d)" % _errors
			_result_overlay.visible = true
		else:
			_progress_label.text = "Etapa: %d / 4" % (_current_step_index + 1)
	else:
		_errors += 1
		_feedback_label.text = "✗ Ordem incorreta! O próximo passo do processo é: %d. %s" % [expected["step"], expected["title"].replace("\n", " ")]
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		card.add_theme_stylebox_override("panel", _make_panel_style(Color("#f4c7c3"), COLOR_CRIMSON))
		var tw := create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(func() -> void:
			if is_instance_valid(card) and not card.has_meta("done"):
				card.add_theme_stylebox_override("panel", _make_panel_style(Color("#f3e6ca"), Color("#8a6b42")))
		)


func _refresh_dossier_highlights() -> void:
	for i in range(_step_labels.size()):
		var lbl := _step_labels[i]
		var txt := lbl.text.substr(2)
		if i < _current_step_index:
			lbl.text = "✓ " + txt
			lbl.add_theme_color_override("font_color", Color("#1f571e"))
		elif i == _current_step_index:
			lbl.text = "▶ " + txt
			lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		else:
			lbl.text = "○ " + txt
			lbl.add_theme_color_override("font_color", COLOR_INK)


func _make_button(label_text: String, primary: bool, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(200, min_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 15)
	var bg := COLOR_CRIMSON if primary else COLOR_PARCHMENT
	var fg := COLOR_CREAM if primary else COLOR_INK
	var bd := COLOR_GOLD if primary else Color("#7a5c38")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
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
