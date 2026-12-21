extends Control

## Menu principal 2D de "Jahu: A Travessia do Atlântico" baseado em res://menuInicio.png.

const FLIGHT_SCENE := "res://scenes/missions/mission1_genova.tscn"
const MENU_BG_PATH := "res://menuInicio.png"
const BASE_SIZE := Vector2(1280.0, 720.0)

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

const ROUTE_STOPS: Array[Dictionary] = [
	{"name": "GÊNOVA", "desc": "Partida original na Itália (outubro de 1926)."},
	{"name": "ALICANTE", "desc": "Escala na costa espanhola do Mediterrâneo."},
	{"name": "GIBRALTAR", "desc": "Saída do Mediterrâneo rumo ao Atlântico."},
	{"name": "LAS PALMAS", "desc": "Ilhas Canárias — preparação para o oceano aberto."},
	{"name": "CABO VERDE", "desc": "Praia / Porto Grande — última escala antes da travessia."},
	{"name": "SÃO PAULO", "desc": "Chegada triunfal ao Brasil em 1927."}
]

var _ui_layer: Control
var _modal_backdrop: ColorRect
var _modal_title: Label
var _modal_body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_hotspot_buttons()
	_build_modal()
	resized.connect(_update_ui_layer_transform)
	call_deferred("_update_ui_layer_transform")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _modal_backdrop and _modal_backdrop.visible:
			_modal_backdrop.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _modal_backdrop and _modal_backdrop.visible:
		_modal_backdrop.visible = false
		get_viewport().set_input_as_handled()


func _update_ui_layer_transform() -> void:
	RouteState.fit_layer_to_viewport(_ui_layer, size, BASE_SIZE)


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	return tex


func _build_background() -> void:
	if has_node("HotspotLayer"):
		return
	var tex := _load_texture_safe(MENU_BG_PATH)
	_ui_layer = RouteState.build_fitted_backdrop(self, tex, BASE_SIZE, "HotspotLayer")


func _build_hotspot_buttons() -> void:
	# Botões interativos alinhados exatamente sobre a arte de menuInicio.png (base 1280x720)
	_add_hotspot_button(Rect2(1006, 150, 254, 54), "Diário da Expedição", _open_diary_modal)
	_add_hotspot_button(Rect2(1006, 210, 254, 54), "Rota da Viagem", _open_route_modal)
	_add_hotspot_button(Rect2(1006, 270, 254, 54), "A Tripulação", _open_crew_modal)
	_add_hotspot_button(Rect2(1006, 330, 254, 54), "Configurações", _open_settings_modal)
	_add_hotspot_button(Rect2(482, 628, 280, 48), "Iniciar Missão — Gênova", _start_expedition)


func _add_hotspot_button(rect: Rect2, tip: String, callback: Callable) -> void:
	var btn := Button.new()
	btn.position = rect.position
	btn.size = rect.size
	btn.tooltip_text = tip
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var empty := StyleBoxEmpty.new()
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 0.94, 0.72, 0.16)
	hover_sb.border_color = Color(0.96, 0.84, 0.50, 0.92)
	hover_sb.set_border_width_all(2)
	hover_sb.corner_radius_top_left = 8
	hover_sb.corner_radius_top_right = 8
	hover_sb.corner_radius_bottom_left = 8
	hover_sb.corner_radius_bottom_right = 8

	var press_sb := StyleBoxFlat.new()
	press_sb.bg_color = Color(0.18, 0.08, 0.04, 0.24)
	press_sb.border_color = COLOR_GOLD
	press_sb.set_border_width_all(2)
	press_sb.corner_radius_top_left = 8
	press_sb.corner_radius_top_right = 8
	press_sb.corner_radius_bottom_left = 8
	press_sb.corner_radius_bottom_right = 8

	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.pressed.connect(callback)
	_ui_layer.add_child(btn)


func _build_modal() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.name = "ModalBackdrop"
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.05, 0.04, 0.03, 0.72)
	_modal_backdrop.visible = false
	_modal_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_modal_backdrop.visible = false
	)
	add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 360)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(520, 220)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_body)

	var close_btn := _make_menu_button("FECHAR", true, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(180, 48)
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
	_add_modal_text("Etapas históricas da travessia do Atlântico Sul:")
	for i in range(ROUTE_STOPS.size()):
		var stop: Dictionary = ROUTE_STOPS[i]
		_add_modal_text("%d. %s — %s" % [i + 1, stop["name"], stop["desc"]])
	_modal_backdrop.visible = true


func _open_crew_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "A TRIPULAÇÃO"
	_add_modal_text("• Cmt João Ribeiro de Barros — Comandante e idealizador da expedição.", COLOR_CRIMSON)
	_add_modal_text("• Cap Newton Braga — Navegador.", COLOR_INK)
	_add_modal_text("• Vasco Cinquini — Mecânico de voo.", COLOR_INK)
	_add_modal_text("• Arthur Cunha — Co-piloto na etapa europeia.", COLOR_INK)
	_add_modal_text("• Cap João Negrão — Co-piloto na travessia atlântica a partir de Cabo Verde.", COLOR_INK)
	_modal_backdrop.visible = true


func _open_settings_modal() -> void:
	_clear_modal_body()
	_modal_title.text = "CONFIGURAÇÕES"

	if not RouteState.is_mobile():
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
	vol.custom_minimum_size = Vector2(0, 36)
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	vol.value_changed.connect(func(v: float) -> void:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	)
	_modal_body.add_child(vol)
	_modal_backdrop.visible = true
