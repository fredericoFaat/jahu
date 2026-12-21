extends Control

## ATO 4 — Gibraltar: reparando a aeronave.
## Minijogo de troca sincronizada de peças com base em res://trocaPeças.jpeg.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://trocaPeças.jpeg"
const BASE_SIZE := Vector2(1280.0, 720.0)

const HITS_REQUIRED := 5
const BLINK_OFF_DURATION := 0.46
const BLINK_ON_DURATION := 0.64

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# Regiões das 4 peças sinalizadas em res://trocaPeças.jpeg (coordenadas base 1280x720)
const PARTS_DATA: Array[Dictionary] = [
	{
		"id": "filtro",
		"title": "Filtro de Ar/Combustível",
		"rect": Rect2(562, 122, 124, 124),
		"shape": "oval"
	},
	{
		"id": "tubo",
		"title": "Tubo em S",
		"rect": Rect2(618, 308, 140, 206),
		"shape": "rect"
	},
	{
		"id": "valvula",
		"title": "Válvula de Latão",
		"rect": Rect2(1068, 166, 92, 138),
		"shape": "oval"
	},
	{
		"id": "anel",
		"title": "Anel de Vedação",
		"rect": Rect2(860, 544, 94, 148),
		"shape": "oval"
	}
]


class PartOverlay extends Control:
	var shape: String = "oval"
	var fill_color: Color = Color(0, 0, 0, 0)
	var border_color: Color = Color(0, 0, 0, 0)
	var border_width: float = 0.0

	func set_visual(fill: Color, border: Color, width: float) -> void:
		fill_color = fill
		border_color = border
		border_width = width
		queue_redraw()

	func _draw() -> void:
		if fill_color.a <= 0.001 and (border_width <= 0.0 or border_color.a <= 0.001):
			return
		if shape == "oval":
			var rx := size.x * 0.5 - 3.0
			var ry := size.y * 0.5 - 3.0
			var center := size * 0.5
			var pts := PackedVector2Array()
			var segs := 40
			for i in range(segs):
				var a := TAU * float(i) / float(segs)
				pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
			if fill_color.a > 0.001:
				draw_colored_polygon(pts, fill_color)
			if border_width > 0.0 and border_color.a > 0.001:
				var loop := pts.duplicate()
				loop.append(pts[0])
				draw_polyline(loop, border_color, border_width, true)
		else:
			var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
			if fill_color.a > 0.001:
				draw_rect(r, fill_color, true)
			if border_width > 0.0 and border_color.a > 0.001:
				draw_rect(r, border_color, false, border_width)


var _play_layer: Control
var _top_bar: PanelContainer
var _part_nodes: Dictionary = {}
var _replaced_ids: Dictionary = {}
var _active_part_id: String = ""
var _active_hits: int = 0
var _blink_visible: bool = false
var _blink_timer: float = 0.0
var _hit_this_cycle: bool = false
var _flash_timer: float = 0.0
var _flash_color: Color = Color.TRANSPARENT

var _installed_count: int = 0
var _errors: int = 0

var _feedback_label: Label
var _progress_label: Label
var _briefing_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_and_play_layer()
	_build_part_hotspots()
	_build_hud()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


func _process(delta: float) -> void:
	if _briefing_overlay and _briefing_overlay.visible:
		return
	if _active_part_id.is_empty():
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer == 0.0:
			_refresh_active_visual()

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_visible = not _blink_visible
		if _blink_visible:
			_blink_timer = BLINK_ON_DURATION
			_hit_this_cycle = false
		else:
			_blink_timer = BLINK_OFF_DURATION
		_refresh_active_visual()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(MENU_SCENE)


func _update_play_layer_transform() -> void:
	RouteState.fit_layer_to_viewport(_play_layer, size, BASE_SIZE)
	var safe := RouteState.get_safe_margins(get_viewport())
	var ml := float(safe["left"])
	var mr := float(safe["right"])
	var mt := float(safe["top"])
	var mb := float(safe["bottom"])
	if is_instance_valid(_top_bar):
		_top_bar.offset_left = 12.0 + ml
		_top_bar.offset_right = -12.0 - mr
		_top_bar.offset_top = 8.0 + mt
		_top_bar.offset_bottom = 92.0 + mt
	if is_instance_valid(_result_banner):
		_result_banner.offset_left = 18.0 + ml
		_result_banner.offset_right = -18.0 - mr
		_result_banner.offset_top = -124.0 - mb
		_result_banner.offset_bottom = -12.0 - mb


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	return tex


func _build_background_and_play_layer() -> void:
	var tex := _load_texture_safe(BG_TEXTURE_PATH)
	_play_layer = RouteState.build_fitted_backdrop(self, tex, BASE_SIZE, "PlayLayer")


func _build_part_hotspots() -> void:
	for p in PARTS_DATA:
		var pid: String = p["id"]
		var title: String = p["title"]
		var r: Rect2 = p["rect"]
		var shape: String = p["shape"]

		var overlay := PartOverlay.new()
		overlay.position = r.position
		overlay.size = r.size
		overlay.shape = shape
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		badge_lbl.add_theme_font_size_override("font_size", 15)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

		var touch_r := r.grow(8.0)
		var btn := Button.new()
		btn.position = touch_r.position
		btn.size = touch_r.size
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty)
		btn.add_theme_stylebox_override("hover", empty)
		btn.add_theme_stylebox_override("pressed", empty)
		btn.add_theme_stylebox_override("focus", empty)

		btn.mouse_entered.connect(func() -> void:
			if not _replaced_ids.has(pid) and _active_part_id != pid:
				overlay.set_visual(Color(1.0, 0.92, 0.65, 0.14), Color(0.96, 0.84, 0.48, 0.9), 3.0)
		)
		btn.mouse_exited.connect(func() -> void:
			if not _replaced_ids.has(pid) and _active_part_id != pid:
				overlay.set_visual(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
		)
		btn.pressed.connect(func() -> void:
			_on_part_clicked(pid, title)
		)
		_play_layer.add_child(btn)

		_part_nodes[pid] = {
			"title": title,
			"overlay": overlay,
			"badge": badge,
			"badge_lbl": badge_lbl,
			"btn": btn
		}


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 12
	_top_bar.offset_right = -12
	_top_bar.offset_top = 8
	_top_bar.offset_bottom = 92
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.17, 0.23, 1.0), COLOR_GOLD))
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	_top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(115, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 4 — GIBRALTAR: TROCA SINCRONIZADA DE PEÇAS"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque em uma peça sinalizada para iniciar o pisca-pisca e acerte 5 toques cada vez que ela reaparecer."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Peças: 0 / 4"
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
	h.text = "MISSÃO 4 — GIBRALTAR: REPARANDO A AERONAVE"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Ao chegar a Gibraltar, quatro componentes essenciais do sistema mecânico do Jahu precisam ser substituídos com precisão antes da travessia pelo Atlântico."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO TROCAR CADA PEÇA:\n1) Clique em uma das 4 peças sinalizadas (Filtro, Tubo em S, Válvula ou Anel de Vedação) para fazê-la piscar.\n2) Clique novamente cada vez que a peça REAPARECER — acerte 5 cliques sincronizados para concluir a troca.\n3) Atenção: clicar em outra peça enquanto uma está piscando interrompe a troca e zera os acertos dela!"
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
	title.text = "✓ SISTEMA RECONSTRUÍDO!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("DECOLAR PARA LAS PALMAS >>", true, 46)
	next_btn.custom_minimum_size = Vector2(270, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(2, "res://scenes/missions/mission5_las_palmas.tscn", "INICIAR MISSÃO 5: LAS PALMAS >>")
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _on_part_clicked(pid: String, title: String) -> void:
	if _installed_count >= PARTS_DATA.size():
		return
	if _replaced_ids.has(pid):
		return

	# Clicou em outra peça enquanto uma já estava piscando -> para a anterior e zera seus acertos
	if not _active_part_id.is_empty() and _active_part_id != pid:
		var prev_title: String = _part_nodes[_active_part_id]["title"]
		_reset_active_part()
		_start_blinking_part(pid)
		_feedback_label.text = "⚠ '%s' parou de piscar e teve os acertos zerados! Sincronize 5 cliques em '%s'." % [prev_title, title]
		_feedback_label.add_theme_color_override("font_color", Color("#ffd180"))
		return

	# Primeiro clique nesta peça -> inicia o pisca-pisca
	if _active_part_id.is_empty():
		_start_blinking_part(pid)
		_feedback_label.text = "Troca iniciada em '%s'! Clique sempre que a peça reaparecer (0 / %d)." % [title, HITS_REQUIRED]
		_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)
		return

	# Clique na peça ativa que está piscando
	if _blink_visible and not _hit_this_cycle:
		_hit_this_cycle = true
		_active_hits += 1
		if _active_hits >= HITS_REQUIRED:
			_complete_part(pid, title)
		else:
			_flash_timer = 0.16
			_flash_color = Color("#52e063")
			_refresh_active_visual()
			_feedback_label.text = "✓ Sincronizado em '%s' (%d / %d)!" % [title, _active_hits, HITS_REQUIRED]
			_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
	elif not _blink_visible:
		_errors += 1
		_flash_timer = 0.18
		_flash_color = Color("#ef5350")
		_refresh_active_visual()
		_feedback_label.text = "✗ Fora de sincronia! Aguarde '%s' reaparecer para clicar (%d / %d)." % [title, _active_hits, HITS_REQUIRED]
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _start_blinking_part(pid: String) -> void:
	_active_part_id = pid
	_active_hits = 0
	_blink_visible = false
	_blink_timer = BLINK_OFF_DURATION
	_hit_this_cycle = false
	_flash_timer = 0.0
	_refresh_active_visual()


func _reset_active_part() -> void:
	if _active_part_id.is_empty():
		return
	var entry: Dictionary = _part_nodes[_active_part_id]
	var overlay: PartOverlay = entry["overlay"]
	var badge: PanelContainer = entry["badge"]
	overlay.set_visual(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
	badge.visible = false
	_active_part_id = ""
	_active_hits = 0
	_blink_visible = false
	_hit_this_cycle = false
	_flash_timer = 0.0


func _refresh_active_visual() -> void:
	if _active_part_id.is_empty():
		return
	var entry: Dictionary = _part_nodes[_active_part_id]
	var overlay: PartOverlay = entry["overlay"]
	var badge: PanelContainer = entry["badge"]
	var badge_lbl: Label = entry["badge_lbl"]

	badge.visible = true
	badge_lbl.text = "%d / %d" % [_active_hits, HITS_REQUIRED]

	if _flash_timer > 0.0:
		if _flash_color == Color("#52e063"):
			overlay.set_visual(Color(0.18, 0.85, 0.30, 0.28), Color("#52e063"), 4.5)
			badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.94), Color("#74e379")))
			badge_lbl.add_theme_color_override("font_color", Color("#b8f5bc"))
		else:
			overlay.set_visual(Color(0.85, 0.15, 0.15, 0.34), Color("#ef5350"), 4.5)
			badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.28, 0.06, 0.05, 0.94), Color("#ef5350")))
			badge_lbl.add_theme_color_override("font_color", Color("#ffb3ad"))
		return

	if _blink_visible:
		# Peça reapareceu: destaque luminoso convidando o clique sincronizado
		overlay.set_visual(Color(1.0, 0.90, 0.42, 0.22), Color("#ffe066"), 4.5)
		badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.16, 0.12, 0.04, 0.94), Color("#ffe066")))
		badge_lbl.add_theme_color_override("font_color", Color("#fff3b0"))
	else:
		# Peça "apagada": máscara escura cobrindo a peça para dar o efeito claro de piscar
		overlay.set_visual(Color(0.05, 0.08, 0.11, 0.88), Color(0.65, 0.56, 0.38, 0.55), 2.0)
		badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.10, 0.13, 0.90), Color(0.60, 0.52, 0.36, 0.70)))
		badge_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.70, 0.85))


func _complete_part(pid: String, title: String) -> void:
	_replaced_ids[pid] = true
	_active_part_id = ""
	_active_hits = 0
	_blink_visible = false
	_hit_this_cycle = false
	_flash_timer = 0.0

	var entry: Dictionary = _part_nodes[pid]
	var overlay: PartOverlay = entry["overlay"]
	var badge: PanelContainer = entry["badge"]
	var badge_lbl: Label = entry["badge_lbl"]
	overlay.set_visual(Color(0.16, 0.80, 0.28, 0.24), Color("#52e063"), 4.5)
	badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.94), Color("#74e379")))
	badge_lbl.text = "✓ TROCADA"
	badge_lbl.add_theme_color_override("font_color", Color("#b8f5bc"))
	badge.visible = true

	_installed_count += 1
	_progress_label.text = "Peças: %d / %d" % [_installed_count, PARTS_DATA.size()]
	_feedback_label.text = "✓ %s trocada com sucesso!" % title
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

	if _installed_count >= PARTS_DATA.size():
		_result_desc.text = "Inspeção concluída! Todas as 4 peças foram trocadas com precisão em Gibraltar. O Jahu está pronto para voar até Las Palmas! (Cliques fora de sincronia: %d)" % _errors
		_result_banner.visible = true


func _make_badge_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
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
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb
