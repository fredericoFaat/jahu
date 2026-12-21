extends Control

## ATO 1 — O sonho e a resistência (Missão Gênova).
## Minijogo mobile de arrastar objetos essenciais para o planejamento em 5 segundos.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"
const PLANNING_ART_PATH := "res://assets/art/ato1_area_planejamento_jahu.jpg"
const ROUND_DURATION := 5.0
const REQUIRED_COUNT_PER_ROUND := 3
const UNNECESSARY_COUNT_PER_ROUND := 3

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const REQUIRED_POOL: Array[Dictionary] = [
	{"id": "ferramentas", "title": "Ferramentas", "required": true, "texture": "res://assets/art/items/ferramentas.jpg"},
	{"id": "documentos", "title": "Documentos", "required": true, "texture": "res://assets/art/items/documentos.jpg"},
	{"id": "mapas", "title": "Mapas", "required": true, "texture": "res://assets/art/items/mapas.jpg"},
	{"id": "bussola", "title": "Bússola", "required": true, "texture": "res://assets/art/items/bussola.jpg"},
	{"id": "combustivel", "title": "Combustível", "required": true, "texture": "res://assets/art/items/combustivel.jpg"}
]

const UNNECESSARY_POOL: Array[Dictionary] = [
	{"id": "mala", "title": "Mala de Luxo", "required": false, "texture": "res://assets/art/items/mala_luxo.jpg"},
	{"id": "gramofone", "title": "Gramofone", "required": false, "texture": "res://assets/art/items/gramofone.jpg"},
	{"id": "guarda_chuva", "title": "Guarda-chuva", "required": false, "texture": "res://assets/art/items/guarda_chuva.jpg"},
	{"id": "livros", "title": "Livros Pesados", "required": false, "texture": "res://assets/art/items/livros.jpg"}
]

var _phase_playing: bool = false
var _time_left: float = ROUND_DURATION
var _placed_required: int = 0
var _current_required_names: Array[String] = []

var _top_bar: PanelContainer
var _left_panel: PanelContainer
var _items_layer: Control
var _drop_zone: PanelContainer
var _timer_label: Label
var _timer_bar: ProgressBar
var _count_label: Label
var _feedback_label: Label

var _briefing_overlay: ColorRect
var _start_btn: Button

var _result_overlay: ColorRect
var _result_title: Label
var _result_desc: Label
var _next_btn: Button
var _retry_btn: Button

var _success_banner: PanelContainer
var _success_desc: Label

var _spawned_items: Array[DraggableItem] = []


func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_hud()
	_build_playfield()
	_build_briefing_overlay()
	_build_result_overlay()
	_show_briefing()
	resized.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(MENU_SCENE)


func _apply_responsive_layout() -> void:
	var safe := RouteState.get_safe_margins(get_viewport())
	var ml := float(safe["left"])
	var mr := float(safe["right"])
	var mt := float(safe["top"])
	var mb := float(safe["bottom"])

	if is_instance_valid(_top_bar):
		_top_bar.offset_left = 18.0 + ml
		_top_bar.offset_right = -18.0 - mr
		_top_bar.offset_top = 12.0 + mt
		_top_bar.offset_bottom = 94.0 + mt

	if is_instance_valid(_left_panel):
		_left_panel.offset_left = 18.0 + ml
		_left_panel.offset_top = 108.0 + mt
		_left_panel.offset_right = -10.0
		_left_panel.offset_bottom = -18.0 - mb

	if is_instance_valid(_drop_zone):
		_drop_zone.offset_left = 10.0
		_drop_zone.offset_top = 108.0 + mt
		_drop_zone.offset_right = -18.0 - mr
		_drop_zone.offset_bottom = -18.0 - mb

	if is_instance_valid(_success_banner):
		_success_banner.offset_left = 18.0 + ml
		_success_banner.offset_right = -18.0 - mr
		_success_banner.offset_bottom = -14.0 - mb
		_success_banner.offset_top = -124.0 - mb

	_relayout_spawned_items()


func _process(delta: float) -> void:
	if not _phase_playing:
		return

	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_update_timer_ui()
		_end_round(false)
		return

	_update_timer_ui()


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := load("res://assets/art/menu_bg.jpg") as Texture2D
	if tex:
		bg.texture = tex
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.05, 0.04, 0.68)
	add_child(shade)


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 18
	_top_bar.offset_right = -18
	_top_bar.offset_top = 14
	_top_bar.offset_bottom = 96
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#24170f"), COLOR_GOLD))
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	_top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(115, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 1 — O SONHO E A RESISTÊNCIA (GÊNOVA)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_count_label = Label.new()
	_count_label.text = "Materiais necessários no planejamento: 0 / %d" % REQUIRED_COUNT_PER_ROUND
	_count_label.add_theme_font_size_override("font_size", 15)
	_count_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_count_label)

	var timer_box := VBoxContainer.new()
	timer_box.custom_minimum_size = Vector2(230, 0)
	hbox.add_child(timer_box)

	_timer_label = Label.new()
	_timer_label.text = "TEMPO: 5.0 s"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_label.add_theme_font_size_override("font_size", 22)
	_timer_label.add_theme_color_override("font_color", COLOR_CREAM)
	timer_box.add_child(_timer_label)

	_timer_bar = ProgressBar.new()
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = ROUND_DURATION
	_timer_bar.value = ROUND_DURATION
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(220, 14)
	timer_box.add_child(_timer_bar)


func _build_playfield() -> void:
	_left_panel = PanelContainer.new()
	_left_panel.anchor_left = 0.0
	_left_panel.anchor_top = 0.0
	_left_panel.anchor_right = 0.49
	_left_panel.anchor_bottom = 1.0
	_left_panel.offset_left = 18
	_left_panel.offset_top = 108
	_left_panel.offset_right = -10
	_left_panel.offset_bottom = -18
	_left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.1, 0.07, 0.72), Color("#8a6b42")))
	add_child(_left_panel)

	var left_lbl := Label.new()
	left_lbl.text = "OBJETOS DISPONÍVEIS (ARRASTE OS ESSENCIAIS PARA A DIREITA)"
	left_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_lbl.add_theme_font_size_override("font_size", 14)
	left_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	_left_panel.add_child(left_lbl)

	_drop_zone = PanelContainer.new()
	_drop_zone.anchor_left = 0.51
	_drop_zone.anchor_top = 0.0
	_drop_zone.anchor_right = 1.0
	_drop_zone.anchor_bottom = 1.0
	_drop_zone.offset_left = 10
	_drop_zone.offset_top = 108
	_drop_zone.offset_right = -18
	_drop_zone.offset_bottom = -18
	_drop_zone.add_theme_stylebox_override("panel", _make_panel_style(Color("#e8d5ae"), COLOR_GOLD))
	add_child(_drop_zone)

	var drop_vbox := VBoxContainer.new()
	drop_vbox.add_theme_constant_override("separation", 10)
	_drop_zone.add_child(drop_vbox)

	var drop_title := Label.new()
	drop_title.text = "ÁREA DO PLANEJAMENTO"
	drop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_title.add_theme_font_size_override("font_size", 24)
	drop_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	drop_vbox.add_child(drop_title)

	var drop_sub := Label.new()
	drop_sub.text = "O peso do hidroavião Jahu é limitado!\nSolte aqui apenas os materiais indispensáveis para o voo."
	drop_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drop_sub.add_theme_font_size_override("font_size", 15)
	drop_sub.add_theme_color_override("font_color", COLOR_INK)
	drop_vbox.add_child(drop_sub)

	var hangar_frame := PanelContainer.new()
	hangar_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hangar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color("#e8d5ae")
	frame_sb.border_color = Color("#c4a36e")
	frame_sb.set_border_width_all(2)
	frame_sb.corner_radius_top_left = 6
	frame_sb.corner_radius_top_right = 6
	frame_sb.corner_radius_bottom_left = 6
	frame_sb.corner_radius_bottom_right = 6
	frame_sb.content_margin_left = 4
	frame_sb.content_margin_right = 4
	frame_sb.content_margin_top = 4
	frame_sb.content_margin_bottom = 4
	hangar_frame.add_theme_stylebox_override("panel", frame_sb)
	drop_vbox.add_child(hangar_frame)

	var hangar_art := TextureRect.new()
	hangar_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hangar_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hangar_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hangar_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hangar_tex := load(PLANNING_ART_PATH) as Texture2D
	if hangar_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(PLANNING_ART_PATH))
		if img and not img.is_empty():
			hangar_tex = ImageTexture.create_from_image(img)
	if hangar_tex:
		hangar_art.texture = hangar_tex
	hangar_frame.add_child(hangar_art)

	_feedback_label = Label.new()
	_feedback_label.text = ""
	_feedback_label.custom_minimum_size = Vector2(0, 24)
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 16)
	_feedback_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	drop_vbox.add_child(_feedback_label)

	_items_layer = Control.new()
	_items_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_items_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_items_layer)


func _build_briefing_overlay() -> void:
	_briefing_overlay = ColorRect.new()
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.color = Color(0.05, 0.04, 0.03, 0.85)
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
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "MISSÃO 1 — O SONHO E A RESISTÊNCIA"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 28)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Brasil e Itália (1926–1927): O piloto João Ribeiro de Barros sonha em realizar a primeira travessia aérea do Atlântico Sul a bordo do hidroavião Savoia-Marchetti S.55 'Jahu'. Mesmo enfrentando grandes dificuldades para conseguir apoio e recursos, a expedição está prestes a ganhar forma em Gênova — mas cada quilo a bordo importa."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var challenge_box := PanelContainer.new()
	challenge_box.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(challenge_box)

	var challenge_lbl := Label.new()
	challenge_lbl.text = "COMO JOGAR O DESAFIO:\n• Você terá 5 SEGUNDOS para organizar a expedição.\n• Arraste para a ÁREA DO PLANEJAMENTO apenas os 3 materiais necessários para o voo (como ferramentas, documentos, mapas, bússola ou combustível).\n• Evite os itens desnecessários para não sobrecarregar o Jahu!"
	challenge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	challenge_lbl.add_theme_font_size_override("font_size", 15)
	challenge_lbl.add_theme_color_override("font_color", COLOR_INK)
	challenge_box.add_child(challenge_lbl)

	_start_btn = _make_button("COMEÇAR A PREPARAÇÃO (5s) >>", true, 54)
	_start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_btn.custom_minimum_size = Vector2(340, 54)
	_start_btn.pressed.connect(_start_round)
	vbox.add_child(_start_btn)


func _build_result_overlay() -> void:
	_result_overlay = ColorRect.new()
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.color = Color(0.05, 0.04, 0.03, 0.85)
	_result_overlay.visible = false
	add_child(_result_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 350)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_result_title)

	_result_desc = Label.new()
	_result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 16)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(_result_desc)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	_retry_btn = _make_button("TENTAR NOVAMENTE (5s)", true, 48)
	_retry_btn.custom_minimum_size = Vector2(240, 48)
	_retry_btn.pressed.connect(_start_round)
	btn_row.add_child(_retry_btn)

	_next_btn = _make_button("PRÓXIMA MISSÃO >>", true, 48)
	_next_btn.custom_minimum_size = Vector2(240, 48)
	_next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(0, "res://scenes/missions/mission2_sabotagem.tscn", "INICIAR MISSÃO 2 >>")
		get_tree().change_scene_to_file(NEXT_MISSION_SCENE)
	)
	btn_row.add_child(_next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 44)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.custom_minimum_size = Vector2(200, 44)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	vbox.add_child(menu_btn)

	# Faixa inferior de conclusão com sucesso (sem sombreamento, mantendo o resultado visível)
	_success_banner = PanelContainer.new()
	_success_banner.anchor_left = 0.0
	_success_banner.anchor_right = 1.0
	_success_banner.anchor_top = 1.0
	_success_banner.anchor_bottom = 1.0
	_success_banner.offset_left = 18
	_success_banner.offset_right = -18
	_success_banner.offset_top = -124
	_success_banner.offset_bottom = -14
	_success_banner.visible = false
	_success_banner.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	add_child(_success_banner)

	var banner_hbox := HBoxContainer.new()
	banner_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_hbox.add_theme_constant_override("separation", 18)
	_success_banner.add_child(banner_hbox)

	var banner_text := VBoxContainer.new()
	banner_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_text.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_text.add_theme_constant_override("separation", 4)
	banner_hbox.add_child(banner_text)

	var banner_title := Label.new()
	banner_title.text = "✓ PLANEJAMENTO CONCLUÍDO!"
	banner_title.add_theme_font_size_override("font_size", 20)
	banner_title.add_theme_color_override("font_color", Color("#1f571e"))
	banner_text.add_child(banner_title)

	_success_desc = Label.new()
	_success_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_success_desc.add_theme_font_size_override("font_size", 14)
	_success_desc.add_theme_color_override("font_color", COLOR_INK)
	banner_text.add_child(_success_desc)

	var banner_next := _make_button("PRÓXIMA MISSÃO >>", true, 46)
	banner_next.custom_minimum_size = Vector2(220, 46)
	banner_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_next.pressed.connect(func() -> void:
		RouteState.setup_flight(0, "res://scenes/missions/mission2_sabotagem.tscn", "INICIAR MISSÃO 2 >>")
		get_tree().change_scene_to_file(NEXT_MISSION_SCENE)
	)
	banner_hbox.add_child(banner_next)

	var banner_menu := _make_button("MENU", false, 46)
	banner_menu.custom_minimum_size = Vector2(120, 46)
	banner_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	banner_hbox.add_child(banner_menu)


func _show_briefing() -> void:
	_phase_playing = false
	_briefing_overlay.visible = true
	_result_overlay.visible = false
	_success_banner.visible = false


func _start_round() -> void:
	_briefing_overlay.visible = false
	_result_overlay.visible = false
	_success_banner.visible = false
	_feedback_label.text = ""
	_time_left = ROUND_DURATION
	_placed_required = 0
	_update_count_ui()
	_update_timer_ui()
	_spawn_items()
	_phase_playing = true


func _spawn_items() -> void:
	for item in _spawned_items:
		if is_instance_valid(item):
			item.queue_free()
	_spawned_items.clear()
	_current_required_names.clear()

	# Sorteia novos itens a cada tentativa a partir dos dois conjuntos
	var req_pool := REQUIRED_POOL.duplicate()
	req_pool.shuffle()
	var unnec_pool := UNNECESSARY_POOL.duplicate()
	unnec_pool.shuffle()

	var round_items: Array[Dictionary] = []
	for i in range(REQUIRED_COUNT_PER_ROUND):
		var chosen: Dictionary = req_pool[i]
		round_items.append(chosen)
		_current_required_names.append(chosen["title"])
	for i in range(UNNECESSARY_COUNT_PER_ROUND):
		round_items.append(unnec_pool[i])

	round_items.shuffle()

	for i in range(round_items.size()):
		var item := DraggableItem.new()
		item.setup(round_items[i])
		var pos := _get_grid_slot_pos(i)
		item.position = pos
		item.home_position = pos
		item.can_drag = true
		item.drag_ended.connect(_on_item_dropped)
		_items_layer.add_child(item)
		_spawned_items.append(item)


func _get_grid_slot_pos(index: int) -> Vector2:
	var col := index % 3
	var row := int(index / 3)
	var rect := _left_panel.get_rect()
	var card_w := 156.0
	var card_h := 156.0
	var inner_w := maxf(rect.size.x - 36.0, card_w * 3.0)
	var inner_h := maxf(rect.size.y - 76.0, card_h * 2.0)
	var gap_x := (inner_w - card_w * 3.0) * 0.25
	var gap_y := minf((inner_h - card_h * 2.0) / 3.0, 42.0)
	var start_x := rect.position.x + 18.0 + gap_x
	var start_y := rect.position.y + 52.0 + gap_y
	return Vector2(start_x + col * (card_w + gap_x), start_y + row * (card_h + gap_y))


func _get_placed_slot_pos(slot_index: int) -> Vector2:
	var rect := _drop_zone.get_rect()
	var card_w := 156.0
	var inner_w := maxf(rect.size.x - 36.0, card_w * 3.0)
	var gap_x := (inner_w - card_w * 3.0) * 0.25
	var slot_x := rect.position.x + 18.0 + gap_x + float(slot_index) * (card_w + gap_x)
	var slot_y := rect.end.y - 206.0
	return Vector2(slot_x, slot_y)


func _relayout_spawned_items() -> void:
	if not is_instance_valid(_left_panel) or not is_instance_valid(_drop_zone):
		return
	var placed_idx := 0
	for i in range(_spawned_items.size()):
		var item := _spawned_items[i]
		if not is_instance_valid(item):
			continue
		var grid_pos := _get_grid_slot_pos(i)
		item.home_position = grid_pos
		if item.is_placed:
			item.position = _get_placed_slot_pos(placed_idx)
			placed_idx += 1
		else:
			item.position = grid_pos


func _on_item_dropped(item: DraggableItem, drop_pos: Vector2) -> void:
	if not _phase_playing:
		item.return_home()
		return

	var zone_rect := _drop_zone.get_global_rect()
	var item_center := item.global_position + item.size * 0.5
	var inside := zone_rect.has_point(drop_pos) or zone_rect.has_point(item_center)

	if not inside:
		item.return_home()
		return

	if item.is_required:
		item.mark_placed()
		_placed_required += 1
		var target_pos := _get_placed_slot_pos(_placed_required - 1)
		var tw := create_tween()
		tw.tween_property(item, "position", target_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_feedback_label.text = "✓ %s adicionado ao planejamento!" % item.item_title
		_feedback_label.add_theme_color_override("font_color", Color("#1f571e"))
		_update_count_ui()

		if _placed_required >= REQUIRED_COUNT_PER_ROUND:
			_end_round(true)
	else:
		_feedback_label.text = "✗ %s é desnecessário! O Jahu não pode levar peso extra." % item.item_title
		_feedback_label.add_theme_color_override("font_color", COLOR_CRIMSON)
		item.flash_rejected()


func _end_round(victory: bool) -> void:
	_phase_playing = false
	for item in _spawned_items:
		if is_instance_valid(item):
			item.can_drag = false

	var req_list := ", ".join(_current_required_names)
	if victory:
		_result_overlay.visible = false
		_success_desc.text = "Excelente! Você separou os materiais necessários (%s) em %.1f s. João Ribeiro de Barros e o Jahu estão prontos para iniciar a travessia!" % [req_list, ROUND_DURATION - _time_left]
		_success_banner.visible = true
	else:
		_success_banner.visible = false
		_result_overlay.visible = true
		_result_title.text = "TEMPO ESGOTADO!"
		_result_title.add_theme_color_override("font_color", COLOR_CRIMSON)
		_result_desc.text = "Você colocou %d de %d materiais necessários nos 5 segundos.\nNesta tentativa, os itens necessários eram: %s.\nTente novamente — novos itens serão sorteados!" % [_placed_required, REQUIRED_COUNT_PER_ROUND, req_list]
		_next_btn.visible = false
		_retry_btn.visible = true


func _update_timer_ui() -> void:
	_timer_label.text = "TEMPO: %.1f s" % _time_left
	_timer_bar.value = _time_left
	if _time_left <= 2.0:
		_timer_label.add_theme_color_override("font_color", Color("#ff7b72"))
	else:
		_timer_label.add_theme_color_override("font_color", COLOR_CREAM)


func _update_count_ui() -> void:
	_count_label.text = "Materiais necessários no planejamento: %d / %d" % [_placed_required, REQUIRED_COUNT_PER_ROUND]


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
	btn.add_theme_stylebox_override("disabled", _make_panel_style(Color("#6b5c4d"), Color("#9a8b7a")))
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
