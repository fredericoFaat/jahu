extends Control

## ATO 2 — Investigação de sabotagem.
## Minijogo de objetos escondidos na oficina + pistas em documentos + priorização de exame.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# Coordenadas na resolução base 1280x720 alinhadas com assets/art/oficina_bg.jpg
const EVIDENCES: Array[Dictionary] = [
	{
		"id": "recipiente",
		"title": "Recipiente de combustível",
		"rect": Rect2(625, 515, 75, 85),
		"hint": "O recipiente suspeito do último abastecimento está guardado na prateleira inferior sob a bancada das chaves."
	},
	{
		"id": "tubulacoes",
		"title": "Tubulações",
		"rect": Rect2(960, 105, 130, 60),
		"hint": "Observe a tubulação de cobre horizontal no alto da parede direita, acima das prateleiras de peças."
	},
	{
		"id": "filtros",
		"title": "Filtros",
		"rect": Rect2(855, 330, 75, 75),
		"hint": "O filtro cilíndrico de latão acoplado diretamente ao topo do motor radial apresenta marcas recentes."
	},
	{
		"id": "conexoes",
		"title": "Pontos de conexão",
		"rect": Rect2(860, 245, 75, 70),
		"hint": "Verifique a válvula e o ponto de conexão com manômetro na coluna vertical de cobre à direita."
	},
	{
		"id": "ferramentas",
		"title": "Ferramentas de manutenção",
		"rect": Rect2(875, 520, 130, 60),
		"hint": "As ferramentas realmente usadas na manutenção ficaram na bandeja de madeira do cavalete do motor."
	}
]

const DISTRACTORS: Array[Dictionary] = [
	{"rect": Rect2(10, 410, 65, 100), "msg": "Este é apenas um tambor de óleo antigo na baía ao lado. Consulte as Pistas em Documentos!"},
	{"rect": Rect2(1210, 570, 60, 100), "msg": "Latão de água da oficina — visualmente parecido, mas não faz parte do sistema de voo."},
	{"rect": Rect2(970, 205, 75, 100), "msg": "Mangueiras de borracha reservas na prateleira; não são as tubulações principais de cobre."},
	{"rect": Rect2(1010, 410, 65, 65), "msg": "É apenas um funil comum sobre a bancada, não o filtro do motor."},
	{"rect": Rect2(560, 60, 75, 65), "msg": "Registro hidráulico da parede esquerda — não é o ponto de conexão do motor."},
	{"rect": Rect2(525, 240, 185, 110), "msg": "Essas chaves no painel da parede estão limpas e sem uso recente."}
]

const PRIORITY_IDS: Array[String] = ["filtros", "conexoes"]

var _found_ids: Dictionary = {}
var _checklist_labels: Dictionary = {}
var _hotspot_markers: Dictionary = {}
var _mistakes: int = 0
var _selected_priorities: Dictionary = {}

var _play_layer: Control
var _feedback_label: Label
var _count_label: Label

var _briefing_overlay: ColorRect
var _clues_overlay: ColorRect
var _priority_overlay: ColorRect
var _priority_feedback: Label
var _priority_buttons: Dictionary = {}
var _result_overlay: ColorRect
var _result_desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_workshop_background()
	_build_hotspots()
	_build_hud()
	_build_checklist_bar()
	_build_briefing_overlay()
	_build_clues_overlay()
	_build_priority_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _clues_overlay and _clues_overlay.visible:
		_clues_overlay.visible = false
		get_viewport().set_input_as_handled()


func _build_workshop_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex: Texture2D = null
	if ResourceLoader.exists("res://assets/art/oficina_bg.jpg"):
		tex = load("res://assets/art/oficina_bg.jpg") as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/oficina_bg.jpg"))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex:
		bg.texture = tex
	add_child(bg)

	_play_layer = Control.new()
	_play_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_play_layer)


func _build_hotspots() -> void:
	# Distratores visualmente semelhantes
	for d in DISTRACTORS:
		var r: Rect2 = d["rect"]
		var msg: String = d["msg"]
		var btn := _make_hotspot_button(r)
		btn.pressed.connect(func() -> void:
			_mistakes += 1
			_feedback_label.text = "✗ %s" % msg
			_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		)
		_play_layer.add_child(btn)

	# 5 Evidências reais
	for ev in EVIDENCES:
		var ev_id: String = ev["id"]
		var ev_title: String = ev["title"]
		var r: Rect2 = ev["rect"]

		var marker := Panel.new()
		marker.position = r.position
		marker.size = r.size
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.visible = false
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.7, 0.25, 0.22)
		sb.border_color = Color("#74e379")
		sb.set_border_width_all(3)
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		marker.add_theme_stylebox_override("panel", sb)
		_play_layer.add_child(marker)
		_hotspot_markers[ev_id] = marker

		var btn := _make_hotspot_button(r)
		btn.pressed.connect(func() -> void:
			_on_evidence_clicked(ev_id, ev_title)
		)
		_play_layer.add_child(btn)


func _make_hotspot_button(r: Rect2) -> Button:
	var btn := Button.new()
	btn.position = r.position
	btn.size = r.size
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("focus", empty)
	return btn


func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 16
	top_bar.offset_right = -16
	top_bar.offset_top = 12
	top_bar.offset_bottom = 86
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(110, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "ATO 2 — INVESTIGAÇÃO DE SABOTAGEM (ENCONTRE AS EVIDÊNCIAS)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque nos 5 componentes do sistema de combustível na oficina."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_count_label = Label.new()
	_count_label.text = "0 / 5"
	_count_label.add_theme_font_size_override("font_size", 22)
	_count_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_count_label)

	var clues_btn := _make_button("PISTAS EM DOCUMENTOS", true, 44)
	clues_btn.custom_minimum_size = Vector2(220, 44)
	clues_btn.pressed.connect(func() -> void: _clues_overlay.visible = true)
	hbox.add_child(clues_btn)


func _build_checklist_bar() -> void:
	var bar := PanelContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = 16
	bar.offset_right = -16
	bar.offset_top = -62
	bar.offset_bottom = -12
	bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	bar.add_child(hbox)

	for ev in EVIDENCES:
		var lbl := Label.new()
		lbl.text = "○ " + ev["title"]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COLOR_CREAM)
		hbox.add_child(lbl)
		_checklist_labels[ev["id"]] = lbl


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
	h.text = "ATO 2 — INVESTIGAÇÃO DE SABOTAGEM"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 28)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Durante a preparação do Jahu, surgiram suspeitas de sabotagem no sistema de combustível. Antes da decolagem, o mecânico Vasco Cinquini e João Ribeiro de Barros precisam inspecionar a oficina e identificar quais peças foram comprometidas."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR:\n1) Encontre na oficina os 5 componentes: Recipiente de combustível, Tubulações, Filtros, Pontos de conexão e Ferramentas de manutenção.\n2) Cuidado com objetos visualmente semelhantes! Use o botão 'PISTAS EM DOCUMENTOS' para confirmar cada peça.\n3) Ao encontrar todos, selecione os 2 elementos que devem ser examinados primeiro."
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("INICIAR INVESTIGAÇÃO >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(300, 52)
	start_btn.pressed.connect(func() -> void: _briefing_overlay.visible = false)
	vbox.add_child(start_btn)


func _build_clues_overlay() -> void:
	_clues_overlay = ColorRect.new()
	_clues_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clues_overlay.color = Color(0.05, 0.04, 0.03, 0.82)
	_clues_overlay.visible = false
	add_child(_clues_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clues_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 480)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "DOCUMENTOS E PISTAS DA OFICINA"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 24)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	for ev in EVIDENCES:
		var lbl := Label.new()
		lbl.text = "• %s: %s" % [ev["title"], ev["hint"]]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		vbox.add_child(lbl)

	var note := Label.new()
	note.text = "\nNOTA PERICIAL (PRIORIDADE): Para conter contaminantes antes que atinjam o motor, os primeiros itens a examinar devem ser os FILTROS e os PONTOS DE CONEXÃO."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(note)

	var close_btn := _make_button("FECHAR PISTAS", true, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(200, 44)
	close_btn.pressed.connect(func() -> void: _clues_overlay.visible = false)
	vbox.add_child(close_btn)


func _build_priority_overlay() -> void:
	_priority_overlay = ColorRect.new()
	_priority_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_priority_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	_priority_overlay.visible = false
	add_child(_priority_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_priority_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 500)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "ANÁLISE PERICIAL — O QUE EXAMINAR PRIMEIRO?"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var desc := Label.new()
	desc.text = "Você encontrou todas as 5 evidências! Selecione os 2 ELEMENTOS que devem ser examinados PRIMEIRO para descobrir por onde o contaminante entrou no sistema:"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(desc)

	for ev in EVIDENCES:
		var ev_id: String = ev["id"]
		var btn := _make_button("☐  " + ev["title"], false, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void: _toggle_priority(ev_id, ev["title"], btn))
		vbox.add_child(btn)
		_priority_buttons[ev_id] = btn

	_priority_feedback = Label.new()
	_priority_feedback.text = "Selecione 2 elementos."
	_priority_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_priority_feedback.add_theme_font_size_override("font_size", 14)
	_priority_feedback.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(_priority_feedback)

	var confirm_btn := _make_button("CONFIRMAR PRIORIDADE >>", true, 48)
	confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	confirm_btn.custom_minimum_size = Vector2(280, 48)
	confirm_btn.pressed.connect(_check_priority)
	vbox.add_child(confirm_btn)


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
	title.text = "SABOTAGEM CONTIDA!"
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
	next_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(NEXT_MISSION_SCENE))
	row.add_child(next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 48)
	menu_btn.custom_minimum_size = Vector2(200, 48)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)


func _on_evidence_clicked(ev_id: String, ev_title: String) -> void:
	if _found_ids.has(ev_id):
		return

	_found_ids[ev_id] = true
	var marker: Panel = _hotspot_markers[ev_id]
	marker.visible = true

	var lbl: Label = _checklist_labels[ev_id]
	lbl.text = "✓ " + ev_title
	lbl.add_theme_color_override("font_color", Color("#74e379"))

	_count_label.text = "%d / %d" % [_found_ids.size(), EVIDENCES.size()]
	_feedback_label.text = "✓ Evidência encontrada: %s!" % ev_title
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

	if _found_ids.size() >= EVIDENCES.size():
		_priority_overlay.visible = true


func _toggle_priority(ev_id: String, ev_title: String, btn: Button) -> void:
	if _selected_priorities.has(ev_id):
		_selected_priorities.erase(ev_id)
		btn.text = "☐  " + ev_title
	elif _selected_priorities.size() < 2:
		_selected_priorities[ev_id] = true
		btn.text = "☑  " + ev_title
	else:
		_priority_feedback.text = "Você já selecionou 2 elementos. Desmarque um para trocar."
		_priority_feedback.add_theme_color_override("font_color", COLOR_CRIMSON)


func _check_priority() -> void:
	if _selected_priorities.size() != 2:
		_priority_feedback.text = "Selecione exatamente 2 elementos para confirmar."
		_priority_feedback.add_theme_color_override("font_color", COLOR_CRIMSON)
		return

	if _selected_priorities.has("filtros") and _selected_priorities.has("conexoes"):
		_priority_overlay.visible = false
		_result_desc.text = "Excelente análise pericial! Examinando primeiro os Filtros e os Pontos de Conexão, a equipe identificou rapidamente onde o contaminante entrou e evitou danos aos motores do Jahu.\n(Equívocos na busca: %d)" % _mistakes
		_result_overlay.visible = true
	else:
		_priority_feedback.text = "✗ Prioridade incorreta! Dica dos documentos: foque onde o contaminante entra e onde fica retido antes do motor."
		_priority_feedback.add_theme_color_override("font_color", COLOR_CRIMSON)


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
