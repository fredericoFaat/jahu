extends Control

## Menu principal 2D de "Jahu: A Travessia do Atlântico".

const FLIGHT_SCENE := "res://scenes/missions/ato1_genova.tscn"

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_CRIMSON_PRESS := Color("#5b1511")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_PARCHMENT_HOVER := Color("#faf0da")
const COLOR_PARCHMENT_PRESS := Color("#dfcaa1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_BORDER_DARK := Color("#7a5c38")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

var _artwork: Control
var _modal_backdrop: ColorRect
var _modal_title: Label
var _modal_body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_artwork_layer()
	_build_title_header()
	_build_right_menu()
	_build_mission_card()
	_build_modal()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _modal_backdrop and _modal_backdrop.visible:
		_modal_backdrop.visible = false
		get_viewport().set_input_as_handled()


func _build_background() -> void:
	if has_node("Background"):
		return
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := load("res://assets/art/menu_bg.jpg") as Texture2D
	if tex:
		bg.texture = tex
	add_child(bg)


func _build_artwork_layer() -> void:
	var script_res := load("res://scripts/menu/menu_artwork.gd") as Script
	_artwork = Control.new()
	_artwork.name = "ArtworkOverlay"
	_artwork.set_script(script_res)
	_artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_artwork)


func _build_title_header() -> void:
	var header := VBoxContainer.new()
	header.name = "TitleHeader"
	header.anchor_left = 0.5
	header.anchor_right = 0.5
	header.offset_left = -260
	header.offset_right = 260
	header.offset_top = 18
	header.offset_bottom = 175
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)

	var title := Label.new()
	title.text = "JAHU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 66)
	title.add_theme_color_override("font_color", Color("#e9ca88"))
	title.add_theme_color_override("font_shadow_color", Color(0.12, 0.07, 0.03, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	header.add_child(title)

	var ribbon := PanelContainer.new()
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ribbon_style := StyleBoxFlat.new()
	ribbon_style.bg_color = COLOR_CRIMSON
	ribbon_style.border_color = COLOR_GOLD
	ribbon_style.set_border_width_all(2)
	ribbon_style.content_margin_left = 26
	ribbon_style.content_margin_right = 26
	ribbon_style.content_margin_top = 5
	ribbon_style.content_margin_bottom = 5
	ribbon_style.corner_radius_top_left = 4
	ribbon_style.corner_radius_top_right = 4
	ribbon_style.corner_radius_bottom_left = 4
	ribbon_style.corner_radius_bottom_right = 4
	ribbon.add_theme_stylebox_override("panel", ribbon_style)
	header.add_child(ribbon)

	var ribbon_lbl := Label.new()
	ribbon_lbl.text = "A TRAVESSIA DO ATLÂNTICO"
	ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon_lbl.add_theme_font_size_override("font_size", 18)
	ribbon_lbl.add_theme_color_override("font_color", COLOR_CREAM)
	ribbon.add_child(ribbon_lbl)

	var subtitle := Label.new()
	subtitle.text = "UMA AVENTURA HISTÓRICA INTERATIVA\n◆"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#f2e4c8"))
	subtitle.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.02, 0.85))
	subtitle.add_theme_constant_override("shadow_offset_x", 1)
	subtitle.add_theme_constant_override("shadow_offset_y", 1)
	header.add_child(subtitle)


func _build_right_menu() -> void:
	var panel := VBoxContainer.new()
	panel.name = "MenuButtons"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -274
	panel.offset_right = -26
	panel.offset_top = 74
	panel.offset_bottom = 426
	panel.add_theme_constant_override("separation", 10)
	add_child(panel)

	var btn_continue := _make_menu_button("▶  CONTINUAR EXPEDIÇÃO", true, 68)
	btn_continue.pressed.connect(_start_expedition)
	panel.add_child(btn_continue)

	var btn_diary := _make_menu_button("DIÁRIO DA EXPEDIÇÃO", false, 56)
	btn_diary.pressed.connect(_open_diary_modal)
	panel.add_child(btn_diary)

	var btn_route := _make_menu_button("ROTA DA VIAGEM", false, 56)
	btn_route.pressed.connect(_open_route_modal)
	panel.add_child(btn_route)

	var btn_crew := _make_menu_button("A TRIPULAÇÃO", false, 56)
	btn_crew.pressed.connect(_open_crew_modal)
	panel.add_child(btn_crew)

	var btn_settings := _make_menu_button("CONFIGURAÇÕES", false, 56)
	btn_settings.pressed.connect(_open_settings_modal)
	panel.add_child(btn_settings)


func _build_mission_card() -> void:
	var card := PanelContainer.new()
	card.name = "MissionCard"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -280
	card.offset_right = 155
	card.offset_top = -188
	card.offset_bottom = -20

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#ead7b2")
	card_style.border_color = Color("#b08f5a")
	card_style.set_border_width_all(2)
	card_style.shadow_color = Color(0, 0, 0, 0.45)
	card_style.shadow_size = 8
	card_style.shadow_offset = Vector2(0, 4)
	card_style.content_margin_left = 24
	card_style.content_margin_right = 24
	card_style.content_margin_top = 12
	card_style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", card_style)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var header := Label.new()
	header.text = "———  PRÓXIMA MISSÃO  ———"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(header)

	var city := Label.new()
	city.text = "GÊNOVA"
	add_theme_color_override_safe(city, Color("#8b251c"))
	city.add_theme_font_size_override("font_size", 24)
	vbox.add_child(city)

	var desc := Label.new()
	desc.text = "Preparar o Jahu e a expedição para a grande travessia."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color("#3b2717"))
	vbox.add_child(desc)

	var start_btn := _make_menu_button("INICIAR MISSÃO  >>", true, 40)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(250, 40)
	start_btn.pressed.connect(_start_expedition)
	vbox.add_child(start_btn)


func _build_modal() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.name = "ModalBackdrop"
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.05, 0.04, 0.03, 0.72)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 340)
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PARCHMENT
	style.border_color = COLOR_GOLD
	style.set_border_width_all(3)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 14
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	_modal_title = Label.new()
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_title.add_theme_font_size_override("font_size", 24)
	_modal_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	root.add_child(_modal_title)

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 8)
	root.add_child(_modal_body)

	var close_btn := _make_menu_button("FECHAR", true, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(160, 40)
	close_btn.pressed.connect(func() -> void: _modal_backdrop.visible = false)
	root.add_child(close_btn)


func _make_menu_button(label_text: String, primary: bool, min_height: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(220, min_height)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 15 if primary else 14)

	var base_bg := COLOR_CRIMSON if primary else COLOR_PARCHMENT
	var hover_bg := COLOR_CRIMSON_HOVER if primary else COLOR_PARCHMENT_HOVER
	var press_bg := COLOR_CRIMSON_PRESS if primary else COLOR_PARCHMENT_PRESS
	var border_col := COLOR_GOLD if primary else COLOR_BORDER_DARK
	var font_col := COLOR_CREAM if primary else COLOR_INK

	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)

	btn.add_theme_stylebox_override("normal", _make_btn_style(base_bg, border_col))
	btn.add_theme_stylebox_override("hover", _make_btn_style(hover_bg, COLOR_GOLD))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(press_bg, border_col))
	btn.add_theme_stylebox_override("focus", _make_btn_style(hover_bg, COLOR_GOLD))
	return btn


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	return sb


func _clear_modal_body() -> void:
	for child in _modal_body.get_children():
		child.queue_free()


func _add_modal_text(text: String, bold_color: Color = COLOR_INK) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", bold_color)
	_modal_body.add_child(lbl)


func _start_expedition() -> void:
	get_tree().change_scene_to_file(FLIGHT_SCENE)


func _open_diary_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "DIÁRIO DA EXPEDIÇÃO"
	_add_modal_text("Outubro de 1926 — Gênova, Itália.\n")
	_add_modal_text("A bordo do hidroavião Savoia-Marchetti S.55 batizado de 'Jahu', a tripulação brasileira prepara a primeira travessia aérea do Atlântico Sul sem escalas entre a África e a América do Sul.")
	_add_modal_text("Cada etapa exigirá navegação precisa, controle de combustível e resistência às tempestades oceânicas.")
	_modal_backdrop.visible = true


func _open_route_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "ROTA DA VIAGEM"
	_add_modal_text("Selecione uma escala para destacar no mapa:")
	var stops: Array = _artwork.get("ROUTE_STOPS")
	for i in range(stops.size()):
		var stop: Dictionary = stops[i]
		var btn := _make_menu_button("%d. %s — %s" % [i + 1, stop["name"], stop["desc"]], false, 34)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		btn.pressed.connect(func() -> void:
			_artwork.set("highlighted_stop", idx)
			_artwork.queue_redraw()
		)
		_modal_body.add_child(btn)
	_modal_backdrop.visible = true


func _open_crew_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "A TRIPULAÇÃO"
	_add_modal_text("• João Ribeiro de Barros — Comandante e idealizador da expedição.", COLOR_CRIMSON)
	_add_modal_text("• Newton Braga — Navegador e co-piloto.", COLOR_INK)
	_add_modal_text("• Vasco Cinquini — Mecânico de voo.", COLOR_INK)
	_add_modal_text("• João Negrão — Co-piloto (integrou a etapa final a partir de Cabo Verde).", COLOR_INK)
	_modal_backdrop.visible = true


func _open_settings_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "CONFIGURAÇÕES"

	var fs_check := CheckBox.new()
	fs_check.text = "Tela Cheia (Fullscreen)"
	fs_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs_check.add_theme_color_override("font_color", COLOR_INK)
	fs_check.toggled.connect(func(pressed: bool) -> void:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
		)
	)
	_modal_body.add_child(fs_check)

	_add_modal_text("Volume Geral:")
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	vol.value_changed.connect(func(v: float) -> void:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	)
	_modal_body.add_child(vol)
	_modal_backdrop.visible = true


func add_theme_color_override_safe(lbl: Label, col: Color) -> void:
	lbl.add_theme_color_override("font_color", col)
