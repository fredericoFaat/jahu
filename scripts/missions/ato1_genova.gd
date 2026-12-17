extends Control

## ATO 1 — O sonho e a resistência (Missão Gênova).
## Minijogo mobile de arrastar objetos essenciais para o planejamento em 5 segundos.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"
const ROUND_DURATION := 5.0

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const ITEMS_DATA: Array[Dictionary] = [
	{"id": "ferramentas", "title": "Ferramentas", "required": true, "texture": "res://assets/art/items/ferramentas.jpg"},
	{"id": "documentos", "title": "Documentos", "required": true, "texture": "res://assets/art/items/documentos.jpg"},
	{"id": "mapas", "title": "Mapas", "required": true, "texture": "res://assets/art/items/mapas.jpg"},
	{"id": "mala", "title": "Mala de Luxo", "required": false, "texture": "res://assets/art/items/mala_luxo.jpg"},
	{"id": "gramofone", "title": "Gramofone", "required": false, "texture": "res://assets/art/items/gramofone.jpg"},
	{"id": "guarda_chuva", "title": "Guarda-chuva", "required": false, "texture": "res://assets/art/items/guarda_chuva.jpg"}
]

var _phase_playing: bool = false
var _time_left: float = ROUND_DURATION
var _placed_required: int = 0
var _required_total: int = 3
var _funding_chosen: bool = false

var _items_layer: Control
var _drop_zone: PanelContainer
var _drop_slots_box: HBoxContainer
var _timer_label: Label
var _timer_bar: ProgressBar
var _count_label: Label
var _feedback_label: Label

var _briefing_overlay: ColorRect
var _funding_feedback: Label
var _start_btn: Button

var _result_overlay: ColorRect
var _result_title: Label
var _result_desc: Label
var _next_btn: Button
var _retry_btn: Button

var _spawned_items: Array[DraggableItem] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_hud()
	_build_playfield()
	_build_briefing_overlay()
	_build_result_overlay()
	_show_briefing()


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
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 14
	top_bar.offset_bottom = 96
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#24170f"), COLOR_GOLD))
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(115, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "ATO 1 — O SONHO E A RESISTÊNCIA (GÊNOVA)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_count_label = Label.new()
	_count_label.text = "Itens essenciais no planejamento: 0 / 3"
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
	# Área esquerda (rótulo de referência)
	var left_panel := PanelContainer.new()
	left_panel.offset_left = 24
	left_panel.offset_top = 112
	left_panel.offset_right = 624
	left_panel.offset_bottom = 694
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.1, 0.07, 0.72), Color("#8a6b42")))
	add_child(left_panel)

	var left_lbl := Label.new()
	left_lbl.text = "OBJETOS DISPONÍVEIS (ARRASTE OS ESSENCIAIS PARA A DIREITA)"
	left_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_lbl.add_theme_font_size_override("font_size", 14)
	left_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	left_panel.add_child(left_lbl)

	# Área direita: Zona de Planejamento
	_drop_zone = PanelContainer.new()
	_drop_zone.offset_left = 656
	_drop_zone.offset_top = 112
	_drop_zone.offset_right = 1256
	_drop_zone.offset_bottom = 694
	_drop_zone.add_theme_stylebox_override("panel", _make_panel_style(Color("#e8d5ae"), COLOR_GOLD))
	add_child(_drop_zone)

	var drop_vbox := VBoxContainer.new()
	drop_vbox.add_theme_constant_override("separation", 12)
	_drop_zone.add_child(drop_vbox)

	var drop_title := Label.new()
	drop_title.text = "ÁREA DO PLANEJAMENTO"
	drop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_title.add_theme_font_size_override("font_size", 24)
	drop_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	drop_vbox.add_child(drop_title)

	var drop_sub := Label.new()
	drop_sub.text = "O peso do hidroavião Jahu é limitado!\nSolte aqui apenas os equipamentos indispensáveis para o voo."
	drop_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drop_sub.add_theme_font_size_override("font_size", 15)
	drop_sub.add_theme_color_override("font_color", COLOR_INK)
	drop_vbox.add_child(drop_sub)

	_drop_slots_box = HBoxContainer.new()
	_drop_slots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_drop_slots_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drop_slots_box.add_theme_constant_override("separation", 16)
	drop_vbox.add_child(_drop_slots_box)

	_feedback_label = Label.new()
	_feedback_label.text = ""
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 16)
	_feedback_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	drop_vbox.add_child(_feedback_label)

	# Camada livre para os objetos arrastáveis ficarem acima dos painéis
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
	panel.custom_minimum_size = Vector2(860, 560)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "ATO 1 — O SONHO E A RESISTÊNCIA"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Brasil e Itália (1926–1927): O piloto João Ribeiro de Barros sonha em cruzar o Atlântico Sul a bordo do hidroavião Savoia-Marchetti S.55 'Jahu'. Sem verba oficial e com limite rígido de peso na aeronave, é preciso financiar a expedição e separar os equipamentos indispensáveis.\n\n1) Avalie a alternativa de financiamento para viabilizar a decolagem em Gênova:"
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 15)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var opt_a := _make_button("A) Vender bens pessoais e mobilizar apoio popular da colônia em São Paulo", false, 46)
	opt_a.pressed.connect(func() -> void:
		_funding_chosen = true
		_funding_feedback.text = "✓ Correto! Com esforço próprio e apoio da comunidade, os recursos mínimos foram garantidos. Agora separe os itens necessários em 5 segundos!"
		_funding_feedback.add_theme_color_override("font_color", Color("#1f571e"))
		_start_btn.disabled = false
	)
	vbox.add_child(opt_a)

	var opt_b := _make_button("B) Aguardar verba estatal por tempo indeterminado em Gênova", false, 46)
	opt_b.pressed.connect(func() -> void:
		_funding_chosen = false
		_funding_feedback.text = "✗ Sem iniciativa própria, a expedição ficaria parada e perderia a janela climática. Tente outra alternativa."
		_funding_feedback.add_theme_color_override("font_color", COLOR_CRIMSON)
		_start_btn.disabled = true
	)
	vbox.add_child(opt_b)

	var opt_c := _make_button("C) Cortar a manutenção dos motores para economizar dinheiro", false, 46)
	opt_c.pressed.connect(func() -> void:
		_funding_chosen = false
		_funding_feedback.text = "✗ Arriscado! A travessia oceânica exige motores revisados e equipamentos completos. Reavalie."
		_funding_feedback.add_theme_color_override("font_color", COLOR_CRIMSON)
		_start_btn.disabled = true
	)
	vbox.add_child(opt_c)

	_funding_feedback = Label.new()
	_funding_feedback.text = "Escolha uma alternativa de financiamento para liberar o planejamento."
	_funding_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_funding_feedback.add_theme_font_size_override("font_size", 15)
	_funding_feedback.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(_funding_feedback)

	var rule := Label.new()
	rule.text = "2) Desafio: Você terá apenas 5 SEGUNDOS para arrastar todos os objetos necessários (Ferramentas, Documentos e Mapas) para a Área do Planejamento!"
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.add_theme_font_size_override("font_size", 15)
	rule.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(rule)

	_start_btn = _make_button("COMEÇAR PREPARAÇÃO (5s) >>", true, 50)
	_start_btn.disabled = true
	_start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_btn.custom_minimum_size = Vector2(320, 50)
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
	panel.custom_minimum_size = Vector2(620, 340)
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
	_next_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(NEXT_MISSION_SCENE))
	btn_row.add_child(_next_btn)

	var menu_btn := _make_button("VOLTAR AO MENU", false, 44)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.custom_minimum_size = Vector2(200, 44)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	vbox.add_child(menu_btn)


func _show_briefing() -> void:
	_phase_playing = false
	_briefing_overlay.visible = true
	_result_overlay.visible = false


func _start_round() -> void:
	_briefing_overlay.visible = false
	_result_overlay.visible = false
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

	var shuffled := ITEMS_DATA.duplicate()
	shuffled.shuffle()

	# Grade 3x2 na área esquerda (grande e confortável para toque mobile)
	var start_x := 46.0
	var start_y := 164.0
	var step_x := 190.0
	var step_y := 178.0

	for i in range(shuffled.size()):
		var col := i % 3
		var row := int(i / 3)
		var item := DraggableItem.new()
		item.setup(shuffled[i])
		var pos := Vector2(start_x + col * step_x, start_y + row * step_y)
		item.position = pos
		item.home_position = pos
		item.can_drag = true
		item.drag_ended.connect(_on_item_dropped)
		_items_layer.add_child(item)
		_spawned_items.append(item)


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
		var slot_x := 694.0 + (_placed_required - 1) * 182.0
		var slot_y := 320.0
		var tw := create_tween()
		tw.tween_property(item, "position", Vector2(slot_x, slot_y), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_feedback_label.text = "✓ %s adicionado ao planejamento!" % item.item_title
		_feedback_label.add_theme_color_override("font_color", Color("#1f571e"))
		_update_count_ui()

		if _placed_required >= _required_total:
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

	_result_overlay.visible = true
	if victory:
		_result_title.text = "PLANEJAMENTO CONCLUÍDO!"
		_result_title.add_theme_color_override("font_color", Color("#1f571e"))
		_result_desc.text = "Excelente! Você separou ferramentas, documentos e mapas em %.1f s.\nCom os recursos organizados e sem peso supérfluo, João Ribeiro de Barros e o Jahu estão prontos para iniciar a travessia!" % (ROUND_DURATION - _time_left)
		_next_btn.visible = true
		_retry_btn.visible = false
	else:
		_result_title.text = "TEMPO ESGOTADO!"
		_result_title.add_theme_color_override("font_color", COLOR_CRIMSON)
		_result_desc.text = "Você colocou %d de 3 itens indispensáveis nos 5 segundos.\nLembre-se: para o voo são necessários Ferramentas, Documentos e Mapas." % _placed_required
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
	_count_label.text = "Itens essenciais no planejamento: %d / %d" % [_placed_required, _required_total]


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
