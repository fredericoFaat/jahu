extends Control

## ATO 4 — Gibraltar: reparando a aeronave.
## Minijogo: Monte o sistema (baseado em sistemaMecanico.png).

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# Regiões das 4 peças na estante esquerda de res://sistemaMecanico.png (558x308)
const PARTS_DATA: Array[Dictionary] = [
	{
		"id": "filtro",
		"title": "Filtro de Ar/Combustível",
		"atlas": Rect2(34, 62, 82, 54),
		"slot_label": "1. FILTRO",
		"slot_pos": Vector2(360, 175)
	},
	{
		"id": "tubo",
		"title": "Tubo em S",
		"atlas": Rect2(34, 180, 84, 52),
		"slot_label": "2. DUTO EM S",
		"slot_pos": Vector2(590, 260)
	},
	{
		"id": "valvula",
		"title": "Válvula de Latão",
		"atlas": Rect2(32, 124, 86, 48),
		"slot_label": "3. VÁLVULA",
		"slot_pos": Vector2(820, 240)
	},
	{
		"id": "anel",
		"title": "Anel de Vedação",
		"atlas": Rect2(34, 240, 84, 48),
		"slot_label": "4. VEDAÇÃO",
		"slot_pos": Vector2(820, 470)
	}
]

var _base_tex: Texture2D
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
	_load_reference_texture()
	_build_background()
	_build_hud()
	_build_shelf_and_schematic()
	_build_briefing_overlay()
	_build_result_overlay()
	_spawn_shelf_parts()
	_briefing_overlay.visible = true


func _load_reference_texture() -> void:
	if ResourceLoader.exists("res://sistemaMecanico.png"):
		_base_tex = load("res://sistemaMecanico.png") as Texture2D
	if _base_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://sistemaMecanico.png"))
		if img and not img.is_empty():
			_base_tex = ImageTexture.create_from_image(img)


func _build_background() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#162936")
	add_child(bg)


func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 12
	top_bar.offset_bottom = 90
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#1e313f"), COLOR_GOLD))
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
	title.text = "ATO 4 — GIBRALTAR: MINIJOGO MONTE O SISTEMA"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Arraste as 4 peças novas da estante esquerda para os encaixes amarelos do esquema."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Peças: 0 / 4"
	_progress_label.add_theme_font_size_override("font_size", 20)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_shelf_and_schematic() -> void:
	# Estante vertical à esquerda (conforme sistemaMecanico.png)
	var shelf := PanelContainer.new()
	shelf.offset_left = 20
	shelf.offset_top = 104
	shelf.offset_right = 248
	shelf.offset_bottom = 702
	shelf.add_theme_stylebox_override("panel", _make_panel_style(Color("#1b2f3d"), Color("#8a6b42")))
	add_child(shelf)

	var shelf_lbl := Label.new()
	shelf_lbl.text = "PEÇAS NOVAS"
	shelf_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shelf_lbl.add_theme_font_size_override("font_size", 15)
	shelf_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	shelf.add_child(shelf_lbl)

	# Esquema mecânico à direita usando a porção direita de sistemaMecanico.png
	var schematic_panel := PanelContainer.new()
	schematic_panel.offset_left = 264
	schematic_panel.offset_top = 104
	schematic_panel.offset_right = 1260
	schematic_panel.offset_bottom = 702
	schematic_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#1e2d38"), COLOR_GOLD))
	add_child(schematic_panel)

	if _base_tex:
		var atlas := AtlasTexture.new()
		atlas.atlas = _base_tex
		atlas.region = Rect2(138, 42, 416, 262)
		var tex_rect := TextureRect.new()
		tex_rect.texture = atlas
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.modulate = Color(1, 1, 1, 0.78)
		schematic_panel.add_child(tex_rect)

	var bp_overlay := BlueprintOverlay.new()
	bp_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bp_overlay)

	_parts_layer = Control.new()
	_parts_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parts_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parts_layer)

	var rects_for_overlay: Array[Rect2] = []
	for p in PARTS_DATA:
		var slot_pos: Vector2 = p["slot_pos"]
		var slot_size := Vector2(156, 134)
		var slot := PanelContainer.new()
		slot.position = slot_pos
		slot.custom_minimum_size = slot_size
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.14, 0.82), Color("#f4c842")))
		_parts_layer.add_child(slot)

		var lbl := Label.new()
		lbl.text = p["slot_label"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color("#f4c842"))
		slot.add_child(lbl)

		_slots[p["id"]] = slot
		rects_for_overlay.append(Rect2(slot_pos, slot_size))

	bp_overlay.slot_rects = rects_for_overlay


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
	story.text = "Ao chegar a Gibraltar, o conjunto mecânico do Jahu precisa ser reconstruído antes da travessia pelo Atlântico. As peças novas aguardam na estante."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "MINIJOGO — MONTE O SISTEMA:\n• Arraste as 4 peças novas (Filtro, Tubo em S, Válvula e Anel de Vedação) da estante à esquerda até os encaixes pontilhados amarelos no esquema à direita."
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

	for i in range(shuffled.size()):
		var p: Dictionary = shuffled[i]
		var atlas: AtlasTexture = null
		if _base_tex:
			atlas = AtlasTexture.new()
			atlas.atlas = _base_tex
			atlas.region = p["atlas"]

		var item := DraggableItem.new()
		item.setup({
			"id": p["id"],
			"title": p["title"],
			"required": true,
			"texture_res": atlas
		})
		item.custom_minimum_size = Vector2(156, 130)
		var pos := Vector2(56.0, 140.0 + float(i) * 140.0)
		item.position = pos
		item.home_position = pos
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
		_progress_label.text = "Peças: %d / 4" % _installed_count
		_feedback_label.text = "✓ %s instalado corretamente no sistema!" % item.item_title
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

		if _installed_count >= PARTS_DATA.size():
			_result_desc.text = "Inspeção concluída! Todas as 4 peças foram instaladas no sistema mecânico de Gibraltar.\nO Jahu está pronto para voar até Las Palmas!\n(Tentativas incorretas: %d)" % _errors
			_result_overlay.visible = true
	else:
		_errors += 1
		_feedback_label.text = "✗ Posição incorreta! Encaixe '%s' no local correspondente do esquema." % item.item_title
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
