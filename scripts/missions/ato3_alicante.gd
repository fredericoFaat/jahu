extends Control

## ATO 2 (Sequência) — Alicante: a detenção.
## Minijogo: Monte o processo de liberação clicando nos documentos sobre a mesa (montagemProcesso.png) na ordem correta.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://montagemProcesso.png"
const BASE_SIZE := Vector2(1280.0, 720.0)

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# 7 documentos na mesa (coordenadas na resolução base 1280x720 alinhadas com montagemProcesso.png)
# step = 1..4 indica a etapa oficial; step = 0 indica documento irrelevante (distrator).
const DESK_DOCUMENTS: Array[Dictionary] = [
	{
		"id": "diplomatica",
		"step": 4,
		"title": "Telegrama Oficial",
		"rect": Rect2(58, 128, 288, 224)
	},
	{
		"id": "pessoais",
		"step": 1,
		"title": "Passaportes e Brevês da Tripulação",
		"rect": Rect2(350, 92, 286, 268)
	},
	{
		"id": "jornal",
		"step": 0,
		"title": "Recorte de Jornais",
		"rect": Rect2(642, 82, 332, 272)
	},
	{
		"id": "diario",
		"step": 3,
		"title": "Diário de Bordo",
		"rect": Rect2(980, 84, 258, 268)
	},
	{
		"id": "plano_voo",
		"step": 3,
		"title": "Plano de Vôo e Autorizações de Escalas",
		"rect": Rect2(70, 368, 466, 290)
	},
	{
		"id": "hospedagem",
		"step": 0,
		"title": "Fatura de Hospedagem",
		"rect": Rect2(562, 362, 310, 282)
	},
	{
		"id": "aeronave",
		"step": 2,
		"title": "Certificado de Matrícula da Aeronave",
		"rect": Rect2(884, 362, 366, 286)
	}
]

const TOTAL_REQUIRED := 5

var _current_step: int = 1
var _attached_count: int = 0
var _attached_ids: Dictionary = {}
var _errors: int = 0

var _play_layer: Control
var _feedback_label: Label
var _progress_label: Label

var _briefing_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_and_desk()
	_build_document_hotspots()
	_build_hud()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


func _update_play_layer_transform() -> void:
	if _play_layer == null:
		return
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var s := maxf(vp.x / BASE_SIZE.x, vp.y / BASE_SIZE.y)
	_play_layer.size = BASE_SIZE
	_play_layer.scale = Vector2(s, s)
	_play_layer.position = (vp - BASE_SIZE * s) * 0.5


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	return tex


func _build_background_and_desk() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := _load_texture_safe(BG_TEXTURE_PATH)
	if tex:
		bg.texture = tex
	add_child(bg)

	_play_layer = Control.new()
	_play_layer.size = BASE_SIZE
	add_child(_play_layer)


func _build_document_hotspots() -> void:
	for doc in DESK_DOCUMENTS:
		var r: Rect2 = doc["rect"]
		var doc_id: String = doc["id"]
		var doc_step: int = doc["step"]
		var doc_title: String = doc["title"]

		var overlay := Panel.new()
		overlay.position = r.position
		overlay.size = r.size
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		_play_layer.add_child(overlay)

		var badge_center := CenterContainer.new()
		badge_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(badge_center)

		var badge := PanelContainer.new()
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_center.add_child(badge)

		var badge_lbl := Label.new()
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 16)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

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

		btn.mouse_entered.connect(func() -> void:
			if not _attached_ids.has(doc_id):
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(1.0, 0.92, 0.68, 0.10), Color(0.92, 0.78, 0.45, 0.85), 3))
		)
		btn.mouse_exited.connect(func() -> void:
			if not _attached_ids.has(doc_id) and not badge.visible:
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)
		btn.pressed.connect(func() -> void:
			_on_document_clicked(doc_id, doc_step, doc_title, overlay, badge, badge_lbl)
		)
		_play_layer.add_child(btn)


func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 4
	top_bar.offset_right = -4
	top_bar.offset_top = 2
	top_bar.offset_bottom = 74
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.08, 0.05, 1.0), COLOR_GOLD))
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 42)
	back_btn.custom_minimum_size = Vector2(115, 42)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 2 (SEQUÊNCIA) — MONTE O PROCESSO DE LIBERAÇÃO"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Clique nos documentos espalhados sobre a mesa na ordem correta do processo."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Anexados: 0 / %d" % TOTAL_REQUIRED
	_progress_label.add_theme_font_size_override("font_size", 20)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_briefing_overlay() -> void:
	_briefing_overlay = ColorRect.new()
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	add_child(_briefing_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 430)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "MISSÃO 2 (PARTE 2) — PROCESSO DE LIBERAÇÃO"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Com a sabotagem contida, o Jahu enfrenta a burocracia portuária e a detenção em Alicante. Para liberar a aeronave, clique nos documentos sobre a mesa na sequência oficial correta."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "ORDEM DO PROCESSO:\n1. Identificar os documentos pessoais dos integrantes da tripulação.\n2. Localizar os documentos da aeronave.\n3. Encontrar os registros da viagem (Diário de Bordo e Plano de Vôo).\n4. Selecionar os documentos para a comunicação diplomática.\n\nCliques fora da ordem ou em papéis irrelevantes serão rejeitados!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("ORGANIZAR DOCUMENTOS >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(300, 52)
	start_btn.pressed.connect(func() -> void: _briefing_overlay.visible = false)
	vbox.add_child(start_btn)


func _build_result_overlay() -> void:
	_result_banner = PanelContainer.new()
	_result_banner.anchor_left = 0.0
	_result_banner.anchor_right = 1.0
	_result_banner.anchor_top = 1.0
	_result_banner.anchor_bottom = 1.0
	_result_banner.offset_left = 18
	_result_banner.offset_right = -18
	_result_banner.offset_top = -124
	_result_banner.offset_bottom = -12
	_result_banner.visible = false
	_result_banner.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	add_child(_result_banner)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	_result_banner.add_child(hbox)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	text_box.add_theme_constant_override("separation", 4)
	hbox.add_child(text_box)

	var title := Label.new()
	title.text = "✓ PROCESSO PROTOCOLADO!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("DECOLAR PARA GIBRALTAR >>", true, 46)
	next_btn.custom_minimum_size = Vector2(260, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(1, "res://scenes/missions/mission4_gibraltar.tscn", "INICIAR MISSÃO 4: GIBRALTAR >>")
		get_tree().change_scene_to_file(NEXT_MISSION_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _is_step_complete(step_num: int) -> bool:
	for doc in DESK_DOCUMENTS:
		if doc["step"] == step_num and not _attached_ids.has(doc["id"]):
			return false
	return true


func _on_document_clicked(doc_id: String, doc_step: int, doc_title: String, overlay: Panel, badge: PanelContainer, badge_lbl: Label) -> void:
	if _attached_count >= TOTAL_REQUIRED:
		return
	if _attached_ids.has(doc_id):
		return

	if doc_step == _current_step:
		_attached_ids[doc_id] = true
		_attached_count += 1
		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.16, 0.78, 0.28, 0.22), Color("#52e063"), 4))
		badge.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.25, 0.10, 0.94), Color("#74e379")))
		badge_lbl.text = "✓ ANEXADO (%d/%d)" % [_attached_count, TOTAL_REQUIRED]
		badge_lbl.add_theme_color_override("font_color", Color("#b8f5bc"))
		badge.visible = true

		_progress_label.text = "Anexados: %d / %d" % [_attached_count, TOTAL_REQUIRED]
		_feedback_label.text = "✓ %s anexado ao processo!" % doc_title
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

		if _is_step_complete(_current_step):
			_current_step += 1

		if _attached_count >= TOTAL_REQUIRED:
			_result_desc.text = "Você montou o processo de liberação na ordem correta! O Jahu está liberado para seguir rumo a Gibraltar. (Rejeições: %d)" % _errors
			_result_banner.visible = true
	else:
		_errors += 1
		if doc_step == 0:
			_feedback_label.text = "✗ REJEITADO! %s não faz parte do processo oficial de liberação." % doc_title
		else:
			_feedback_label.text = "✗ REJEITADO! %s está fora da ordem correta do processo." % doc_title
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))

		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.86, 0.16, 0.14, 0.26), Color("#ef5350"), 4))
		badge.add_theme_stylebox_override("panel", _make_panel_style(Color(0.28, 0.06, 0.05, 0.94), Color("#ef5350")))
		badge_lbl.text = "✗ REJEITADO!"
		badge_lbl.add_theme_color_override("font_color", Color("#ffb3ad"))
		badge.visible = true

		var tw := create_tween()
		tw.tween_interval(0.65)
		tw.tween_callback(func() -> void:
			if is_instance_valid(overlay) and not _attached_ids.has(doc_id):
				badge.visible = false
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)


func _make_highlight_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	return sb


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
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
