extends Control

## ATO 4 — Gibraltar: reparando a aeronave.
## Minijogo: Reconstrua o sistema (quebra-cabeça mecânico arrastando peças da estante para o esquema).

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const PARTS_DATA: Array[Dictionary] = [
	{
		"id": "tanque",
		"title": "Tanque Auxiliar",
		"slot_label": "1. RESERVATÓRIO",
		"slot_pos": Vector2(542, 206),
		"tex": "res://assets/art/items/combustivel.jpg"
	},
	{
		"id": "bomba",
		"title": "Bomba Mecânica",
		"slot_label": "2. BOMBEAMENTO",
		"slot_pos": Vector2(782, 206),
		"tex": "res://assets/art/items/ferramentas.jpg"
	},
	{
		"id": "filtro",
		"title": "Filtro de Malha",
		"slot_label": "3. FILTRAGEM",
		"slot_pos": Vector2(1022, 206),
		"tex": "res://assets/art/items/bussola.jpg"
	},
	{
		"id": "valvula",
		"title": "Válvula de Pressão",
		"slot_label": "4. CONTROLE",
		"slot_pos": Vector2(782, 416),
		"tex": "res://assets/art/items/mapas.jpg"
	},
	{
		"id": "carburador",
		"title": "Carburador",
		"slot_label": "5. MISTURA / MOTOR",
		"slot_pos": Vector2(542, 416),
		"tex": "res://assets/art/items/documentos.jpg"
	}
]

var _installed_count: int = 0
var _errors: int = 0
var _parts_layer: Control
var _slots: Dictionary = {}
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
	_build_shelf_and_blueprint()
	_build_briefing_overlay()
	_build_result_overlay()
	_spawn_shelf_parts()
	_briefing_overlay.visible = true


func _build_background() -> void:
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

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.05, 0.04, 0.72)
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
	title.text = "ATO 4 — GIBRALTAR: REPARANDO A AERONAVE"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Arraste as peças novas da estante até suas posições no esquema mecânico."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Peças: 0 / 5"
	_progress_label.add_theme_font_size_override("font_size", 20)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_shelf_and_blueprint() -> void:
	# Esquerda: Estante de peças novas
	var shelf := PanelContainer.new()
	shelf.offset_left = 22
	shelf.offset_top = 104
	shelf.offset_right = 440
	shelf.offset_bottom = 696
	shelf.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.12, 0.08, 0.90), Color("#8a6b42")))
	add_child(shelf)

	var shelf_lbl := Label.new()
	shelf_lbl.text = "ESTANTE DE PEÇAS NOVAS"
	shelf_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shelf_lbl.add_theme_font_size_override("font_size", 16)
	shelf_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	shelf.add_child(shelf_lbl)

	# Direita: Esquema simplificado do conjunto mecânico
	var bp_panel := PanelContainer.new()
	bp_panel.offset_left = 462
	bp_panel.offset_top = 104
	bp_panel.offset_right = 1258
	bp_panel.offset_bottom = 696
	bp_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#e8d5ae"), COLOR_GOLD))
	add_child(bp_panel)

	var bp_overlay := BlueprintOverlay.new()
	bp_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp_panel.add_child(bp_overlay)

	var bp_title := Label.new()
	bp_title.text = "ESQUEMA SIMPLIFICADO — SISTEMA DE ALIMENTAÇÃO S.55"
	bp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bp_title.add_theme_font_size_override("font_size", 18)
	bp_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	bp_panel.add_child(bp_title)

	# Camada de encaixes e peças arrastáveis
	_parts_layer = Control.new()
	_parts_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parts_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parts_layer)

	for p in PARTS_DATA:
		var slot := PanelContainer.new()
		slot.position = p["slot_pos"]
		slot.custom_minimum_size = Vector2(156, 156)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", _make_panel_style(Color(0.2, 0.3, 0.4, 0.16), Color("#3b556e")))
		_parts_layer.add_child(slot)

		var lbl := Label.new()
		lbl.text = p["slot_label"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		slot.add_child(lbl)

		_slots[p["id"]] = slot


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
	h.text = "ATO 4 — GIBRALTAR: REPARANDO A AERONAVE"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Ao chegar a Gibraltar, o sistema mecânico de alimentação do Jahu precisa de revisão completa antes da travessia oceânica. As peças novas chegaram à oficina e aguardam instalação."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "MINIJOGO — RECONSTRUA O SISTEMA:\n• As 5 peças novas estão na ESTANTE à esquerda.\n• Arraste cada peça até sua respectiva posição no ESQUEMA SIMPLIFICADO à direita para concluir a inspeção!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("INICIAR REPAROS >>", true, 52)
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
	title.text = "SISTEMA RECONSTRUÍDO!"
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

	var next_btn := _make_button("DECOLAR PARA LAS PALMAS >>", true, 48)
	next_btn.custom_minimum_size = Vector2(280, 48)
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(2, "res://scenes/missions/ato5_las_palmas.tscn", "INICIAR ATO 5: LAS PALMAS >>")
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	row.add_child(next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 48)
	menu_btn.custom_minimum_size = Vector2(200, 48)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)


func _spawn_shelf_parts() -> void:
	var shuffled := PARTS_DATA.duplicate()
	shuffled.shuffle()

	var shelf_positions: Array[Vector2] = [
		Vector2(56, 158),
		Vector2(246, 158),
		Vector2(56, 336),
		Vector2(246, 336),
		Vector2(150, 514)
	]

	for i in range(shuffled.size()):
		var p: Dictionary = shuffled[i]
		var item := DraggableItem.new()
		item.setup({
			"id": p["id"],
			"title": p["title"],
			"required": true,
			"texture": p["tex"]
		})
		item.position = shelf_positions[i]
		item.home_position = shelf_positions[i]
		item.can_drag = true
		item.drag_ended.connect(_on_part_dropped)
		_parts_layer.add_child(item)


func _on_part_dropped(item: DraggableItem, drop_pos: Vector2) -> void:
	var target_slot: PanelContainer = _slots[item.item_id]
	var target_rect := target_slot.get_global_rect()
	var item_center := item.global_position + item.size * 0.5

	if target_rect.has_point(drop_pos) or target_rect.has_point(item_center):
		item.mark_placed()
		var tw := create_tween()
		tw.tween_property(item, "position", target_slot.position, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_installed_count += 1
		_progress_label.text = "Peças: %d / 5" % _installed_count
		_feedback_label.text = "✓ %s instalado corretamente no esquema!" % item.item_title
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

		if _installed_count >= PARTS_DATA.size():
			_result_desc.text = "Inspeção concluída! Todas as 5 peças novas foram instaladas no conjunto mecânico de Gibraltar.\nO Jahu está pronto para voar até Las Palmas!\n(Tentativas incorretas: %d)" % _errors
			_result_overlay.visible = true
	else:
		_errors += 1
		_feedback_label.text = "✗ Posição incorreta! Encaixe '%s' no ponto correspondente do esquema." % item.item_title
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		item.return_home()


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
