extends Control

## ATO 6 — Cabo Verde (Santiago): a prova mais difícil.
## A permanência prolongada e a malária contraída por João Ribeiro de Barros.
## Minijogo de reflexo e precisão: clique no objeto que piscar (soro, remédio, oxigênio ou testa)
## antes que o tempo do pisca-pisca acabe, sustentando a sequência por 10 segundos.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://hospitalSantiago.jpg"
const BASE_SIZE := Vector2(1280.0, 720.0)

const SEQUENCE_DURATION := 10.0
const WINDOW_START := 1.85
const WINDOW_END := 1.45
const NEXT_BLINK_GAP := 0.22
const RESET_PAUSE := 1.15

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# 4 objetos interativos mapeados sobre res://hospitalSantiago.jpg (base 1280x720)
const OBJECTS_DATA: Array[Dictionary] = [
	{
		"id": "soro",
		"title": "Soro",
		"action": "Verificar Soro",
		"success": "Soro ajustado!",
		"rect": Rect2(300, 108, 104, 152),
		"shape": "rect"
	},
	{
		"id": "testa",
		"title": "Suor na Testa",
		"action": "Limpar Suor",
		"success": "Suor limpo da testa de João Ribeiro!",
		"rect": Rect2(626, 252, 118, 112),
		"shape": "oval"
	},
	{
		"id": "remedio",
		"title": "Remédio na Mesa",
		"action": "Dar Remédio",
		"success": "Remédio administrado!",
		"rect": Rect2(886, 414, 176, 132),
		"shape": "rect"
	},
	{
		"id": "oxigenio",
		"title": "Ajuste de Oxigênio",
		"action": "Ajustar Oxigênio",
		"success": "Fluxo de oxigênio estabilizado!",
		"rect": Rect2(1096, 352, 144, 188),
		"shape": "rect"
	}
]


class CareOverlay extends Control:
	var shape: String = "rect"
	var fill_color: Color = Color(0, 0, 0, 0)
	var border_color: Color = Color(0, 0, 0, 0)
	var border_width: float = 0.0
	var timer_ratio: float = -1.0

	func set_visual(fill: Color, border: Color, width: float, ratio: float = -1.0) -> void:
		fill_color = fill
		border_color = border
		border_width = width
		timer_ratio = ratio
		queue_redraw()

	func _draw() -> void:
		if fill_color.a > 0.001 or (border_width > 0.0 and border_color.a > 0.001):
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

		if timer_ratio >= 0.0:
			var bar_w := size.x - 12.0
			var bar_h := 8.0
			var bar_pos := Vector2(6.0, size.y + 6.0)
			draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.08, 0.06, 0.04, 0.85), true)
			var fill_col := Color("#ffe066") if timer_ratio > 0.35 else Color("#ff6b6b")
			draw_rect(Rect2(bar_pos + Vector2(1, 1), Vector2(maxf(0.0, (bar_w - 2.0) * timer_ratio), bar_h - 2.0)), fill_col, true)
			draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color("#d4ae6a"), false, 1.5)


var _play_layer: Control
var _top_bar: PanelContainer
var _obj_nodes: Dictionary = {} # id -> {data, overlay, badge, badge_lbl, flash_timer, flash_color}
var _bag_order: Array[String] = []

var _started: bool = false
var _completed: bool = false
var _restarting: bool = false
var _restart_timer: float = 0.0

var _elapsed_time: float = 0.0
var _attempts: int = 1
var _hits: int = 0

var _active_id: String = ""
var _last_id: String = ""
var _window_duration: float = WINDOW_START
var _window_remaining: float = 0.0
var _gap_timer: float = 0.0
var _blink_phase: float = 0.0

var _feedback_label: Label
var _timer_label: Label
var _timer_bar: ProgressBar
var _briefing_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_and_play_layer()
	_build_hotspots()
	_build_hud()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


func _process(delta: float) -> void:
	_update_object_flashes(delta)

	if not _started or _completed:
		return

	if _restarting:
		_restart_timer -= delta
		if _restart_timer <= 0.0:
			_begin_sequence()
		return

	# Avança o cronômetro da sequência de 10 segundos
	_elapsed_time = minf(_elapsed_time + delta, SEQUENCE_DURATION)
	_update_timer_ui()

	if _elapsed_time >= SEQUENCE_DURATION:
		_complete_mission()
		return

	# Intervalo curto entre um acerto e o próximo objeto piscando
	if _active_id.is_empty():
		_gap_timer -= delta
		if _gap_timer <= 0.0:
			_activate_next_object()
		return

	# Objeto ativo piscando: conta o tempo limite para o clique
	_window_remaining -= delta
	_blink_phase += delta * 15.0
	if _window_remaining <= 0.0:
		var missed_title: String = _obj_nodes[_active_id]["data"]["title"]
		_trigger_sequence_reset(_active_id, "✗ Tempo esgotado em '%s'! Recomeçando a sequência de 10 segundos..." % missed_title)
		return

	_render_active_blink()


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
		_top_bar.offset_left = 14.0 + ml
		_top_bar.offset_right = -14.0 - mr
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


func _build_hotspots() -> void:
	for obj in OBJECTS_DATA:
		var oid: String = obj["id"]
		var r: Rect2 = obj["rect"]

		var overlay := CareOverlay.new()
		overlay.shape = obj["shape"]
		overlay.position = r.position
		overlay.size = r.size
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_play_layer.add_child(overlay)

		var badge := PanelContainer.new()
		badge.position = Vector2(r.position.x - 14.0, r.position.y - 34.0)
		badge.custom_minimum_size = Vector2(r.size.x + 28.0, 28.0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.14, 0.10, 0.06, 0.86), Color("#9a7846")))
		_play_layer.add_child(badge)

		var badge_lbl := Label.new()
		badge_lbl.text = obj["title"]
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 13)
		badge_lbl.add_theme_color_override("font_color", COLOR_CREAM)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

		var btn := _make_transparent_button(r.grow(10.0))
		btn.tooltip_text = obj["title"]
		btn.pressed.connect(func() -> void:
			_on_object_clicked(oid)
		)
		_play_layer.add_child(btn)

		_obj_nodes[oid] = {
			"data": obj,
			"overlay": overlay,
			"badge": badge,
			"badge_lbl": badge_lbl,
			"flash_timer": 0.0,
			"flash_color": Color.TRANSPARENT
		}


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 14
	_top_bar.offset_right = -14
	_top_bar.offset_top = 8
	_top_bar.offset_bottom = 92
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.94), COLOR_GOLD))
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	_top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 44)
	back_btn.custom_minimum_size = Vector2(110, 44)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "ATO 6 — CABO VERDE (SANTIAGO): A PROVA MAIS DIFÍCIL"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque rapidamente no objeto que começar a piscar para cuidar de João Ribeiro de Barros."
	_feedback_label.add_theme_font_size_override("font_size", 13)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	var timer_box := VBoxContainer.new()
	timer_box.custom_minimum_size = Vector2(210, 0)
	timer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_box.add_theme_constant_override("separation", 4)
	hbox.add_child(timer_box)

	_timer_label = Label.new()
	_timer_label.text = "Sequência: 0.0s / 10.0s"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_label.add_theme_font_size_override("font_size", 17)
	_timer_label.add_theme_color_override("font_color", COLOR_GOLD)
	timer_box.add_child(_timer_label)

	_timer_bar = ProgressBar.new()
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = SEQUENCE_DURATION
	_timer_bar.value = 0.0
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(200, 14)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.05, 0.03, 0.95)
	bar_bg.border_color = Color("#7a5c38")
	bar_bg.set_border_width_all(1)
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_left = 4
	bar_bg.corner_radius_bottom_right = 4
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#52e063")
	bar_fill.corner_radius_top_left = 3
	bar_fill.corner_radius_top_right = 3
	bar_fill.corner_radius_bottom_left = 3
	bar_fill.corner_radius_bottom_right = 3
	_timer_bar.add_theme_stylebox_override("background", bar_bg)
	_timer_bar.add_theme_stylebox_override("fill", bar_fill)
	timer_box.add_child(_timer_bar)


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
	h.text = "ATO 6 — CABO VERDE: A PROVA MAIS DIFÍCIL"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "A permanência prolongada na ilha de Santiago trouxe o maior desafio da expedição: o comandante João Ribeiro de Barros contraiu malária e foi internado no hospital local. Sem sua recuperação, a travessia do Atlântico Sul corre o risco de terminar aqui."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR:\n1) Fique atento ao quarto: o Soro, o Remédio sobre a mesa, o Ajuste de Oxigênio e o Suor na testa de João Ribeiro vão piscar alternadamente.\n2) Clique no objeto que acabou de piscar antes que a barra de tempo dele se esgote.\n3) Mantenha a sequência por 10 segundos sem errar ou perder o tempo — se falhar, a sequência recomeça do zero!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("INICIAR CUIDADOS >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(280, 52)
	start_btn.pressed.connect(func() -> void:
		_briefing_overlay.visible = false
		_started = true
		_begin_sequence()
	)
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
	title.text = "✓ JOÃO RIBEIRO DE BARROS ESTÁ RECUPERADO!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("DECOLAR PARA A TRAVESSIA >>", true, 46)
	next_btn.custom_minimum_size = Vector2(300, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(4, "res://scenes/missions/mission7_travessia.tscn", "INICIAR TRAVESSIA: NAVEGAÇÃO NOTURNA >>")
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _begin_sequence() -> void:
	_restarting = false
	_elapsed_time = 0.0
	_hits = 0
	_active_id = ""
	_gap_timer = 0.15
	_bag_order.clear()
	_reset_all_visuals()
	_update_timer_ui()
	_feedback_label.text = "Atenção! Clique em cada objeto assim que ele começar a piscar!"
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)


func _refill_bag() -> void:
	_bag_order.clear()
	for obj in OBJECTS_DATA:
		_bag_order.append(obj["id"])
	_bag_order.shuffle()
	# Garante que nunca repita o mesmo objeto imediatamente
	if not _last_id.is_empty() and _bag_order.size() > 1 and _bag_order[0] == _last_id:
		var tmp := _bag_order[0]
		_bag_order[0] = _bag_order[1]
		_bag_order[1] = tmp


func _activate_next_object() -> void:
	if _bag_order.is_empty():
		_refill_bag()
	_active_id = _bag_order.pop_front()
	_last_id = _active_id

	var progress := clampf(_elapsed_time / SEQUENCE_DURATION, 0.0, 1.0)
	_window_duration = lerpf(WINDOW_START, WINDOW_END, progress)
	_window_remaining = _window_duration
	_blink_phase = 0.0

	var entry: Dictionary = _obj_nodes[_active_id]
	var data: Dictionary = entry["data"]
	var badge: PanelContainer = entry["badge"]
	var badge_lbl: Label = entry["badge_lbl"]
	badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.32, 0.22, 0.04, 0.96), Color("#ffe066")))
	badge_lbl.text = "⚡ %s!" % String(data["action"]).to_upper()
	badge_lbl.add_theme_color_override("font_color", Color("#fff5b8"))

	_feedback_label.text = "Agora! Clique em: %s" % data["title"]
	_feedback_label.add_theme_color_override("font_color", Color("#ffe066"))
	_render_active_blink()


func _render_active_blink() -> void:
	if _active_id.is_empty() or not _obj_nodes.has(_active_id):
		return
	var entry: Dictionary = _obj_nodes[_active_id]
	var overlay: CareOverlay = entry["overlay"]
	var pulse := 0.5 + 0.5 * sin(_blink_phase)
	var ratio := clampf(_window_remaining / maxf(_window_duration, 0.01), 0.0, 1.0)
	var border_col := Color("#ffe066") if ratio > 0.35 else Color("#ff6b6b")
	var fill_col := Color(border_col.r, border_col.g, border_col.b, 0.14 + 0.24 * pulse)
	var width := 3.5 + 2.5 * pulse
	overlay.set_visual(fill_col, border_col, width, ratio)


func _on_object_clicked(oid: String) -> void:
	if not _started or _completed or _restarting:
		return

	if _active_id.is_empty():
		return

	if oid != _active_id:
		var clicked_title: String = _obj_nodes[oid]["data"]["title"]
		var expected_title: String = _obj_nodes[_active_id]["data"]["title"]
		_trigger_sequence_reset(oid, "✗ Clicou em '%s' (era '%s')! Recomeçando a sequência de 10 segundos..." % [clicked_title, expected_title])
		return

	# Acerto dentro do tempo!
	_hits += 1
	var entry: Dictionary = _obj_nodes[oid]
	var data: Dictionary = entry["data"]
	_set_idle_badge(oid)
	entry["flash_timer"] = 0.28
	entry["flash_color"] = Color("#52e063")
	(entry["overlay"] as CareOverlay).set_visual(Color(0.20, 0.85, 0.35, 0.26), Color("#52e063"), 4.0, -1.0)

	_feedback_label.text = "✓ %s Continue mantendo a sequência!" % data["success"]
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

	_active_id = ""
	_gap_timer = NEXT_BLINK_GAP


func _trigger_sequence_reset(highlight_id: String, msg: String) -> void:
	_restarting = true
	_restart_timer = RESET_PAUSE
	_attempts += 1

	if not _active_id.is_empty():
		_set_idle_badge(_active_id)
		(_obj_nodes[_active_id]["overlay"] as CareOverlay).set_visual(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0, -1.0)

	if _obj_nodes.has(highlight_id):
		var entry: Dictionary = _obj_nodes[highlight_id]
		entry["flash_timer"] = RESET_PAUSE * 0.9
		entry["flash_color"] = Color("#ef5350")
		(entry["overlay"] as CareOverlay).set_visual(Color(0.90, 0.20, 0.18, 0.30), Color("#ef5350"), 4.5, -1.0)

	_active_id = ""
	_feedback_label.text = msg
	_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _complete_mission() -> void:
	_completed = true
	_active_id = ""
	_elapsed_time = SEQUENCE_DURATION
	_update_timer_ui()

	for oid in _obj_nodes.keys():
		var entry: Dictionary = _obj_nodes[oid]
		var badge: PanelContainer = entry["badge"]
		var badge_lbl: Label = entry["badge_lbl"]
		badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.94), Color("#74e379")))
		badge_lbl.text = "✓ " + String(entry["data"]["title"])
		badge_lbl.add_theme_color_override("font_color", Color("#b8f5bc"))
		(entry["overlay"] as CareOverlay).set_visual(Color(0.18, 0.80, 0.30, 0.16), Color("#52e063"), 3.0, -1.0)

	_feedback_label.text = "✓ Sequência concluída! A febre cedeu e João Ribeiro de Barros está fora de perigo!"
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
	_result_desc.text = "Após dias difíceis em Santiago, os cuidados surtiram efeito e o comandante venceu a malária! O Jahu está pronto para o grande salto atlântico rumo a Fernando de Noronha. (Acertos: %d | Tentativas: %d)" % [_hits, _attempts]
	_result_banner.visible = true


func _update_object_flashes(delta: float) -> void:
	for oid in _obj_nodes.keys():
		var entry: Dictionary = _obj_nodes[oid]
		var t := float(entry["flash_timer"])
		if t > 0.0:
			t -= delta
			entry["flash_timer"] = maxf(t, 0.0)
			if t <= 0.0 and oid != _active_id and not _completed:
				(entry["overlay"] as CareOverlay).set_visual(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0, -1.0)


func _reset_all_visuals() -> void:
	for oid in _obj_nodes.keys():
		var entry: Dictionary = _obj_nodes[oid]
		entry["flash_timer"] = 0.0
		_set_idle_badge(oid)
		(entry["overlay"] as CareOverlay).set_visual(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0, -1.0)


func _set_idle_badge(oid: String) -> void:
	if not _obj_nodes.has(oid):
		return
	var entry: Dictionary = _obj_nodes[oid]
	var badge: PanelContainer = entry["badge"]
	var badge_lbl: Label = entry["badge_lbl"]
	badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.14, 0.10, 0.06, 0.84), Color("#9a7846")))
	badge_lbl.text = entry["data"]["title"]
	badge_lbl.add_theme_color_override("font_color", COLOR_CREAM)


func _update_timer_ui() -> void:
	_timer_label.text = "Sequência: %.1fs / %.1fs" % [_elapsed_time, SEQUENCE_DURATION]
	_timer_bar.value = _elapsed_time


func _make_transparent_button(r: Rect2) -> Button:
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


func _make_badge_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _make_button(label_text: String, primary: bool, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(200, min_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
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
