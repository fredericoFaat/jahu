extends Control

## ATO 7 — Travessia do Atlântico Sul: Navegação Noturna.
## Entre Santiago e Fernando de Noronha, em alto-mar, o Jahu não pousa:
## segue voando sob uma noite nublada. O céu é dividido em uma matriz 5x5 onde a
## constelação da Ursa Maior aparece e desaparece durante 7 segundos de voo.
## Após os 7 segundos, o jogador deve clicar nos espaços na sequência exata das aparições.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://travessiaNoturna.jpg"
const BASE_SIZE := Vector2(1280.0, 720.0)

const GRID_COLS := 5
const GRID_ROWS := 5
const GRID_RECT := Rect2(84.0, 98.0, 1112.0, 360.0)
const CELL_GAP := 6.0

const FLIGHT_DURATION := 7.0
const APPEARANCE_COUNT := 5
const SLOT_DURATION := FLIGHT_DURATION / float(APPEARANCE_COUNT) # 1.4s por aparição
const VISIBLE_RATIO := 0.80 # ~1.12s visível, ~0.28s encoberta pelas nuvens
const RETRY_PAUSE := 1.45

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

enum Phase { BRIEFING, OBSERVING, RECALL, WRONG_PAUSE, COMPLETED }


class SkyCell extends Control:
	## Célula individual da matriz 5x5 do céu noturno que desenha a Ursa Maior e o feedback visual.
	const URSA_STARS: Array[Vector2] = [
		Vector2(0.14, 0.34), # Alkaid (ponta da cauda)
		Vector2(0.29, 0.27), # Mizar
		Vector2(0.43, 0.38), # Alioth
		Vector2(0.56, 0.48), # Megrez
		Vector2(0.60, 0.72), # Phecda
		Vector2(0.81, 0.74), # Merak
		Vector2(0.85, 0.44)  # Dubhe
	]
	const URSA_EDGES: Array[Vector2i] = [
		Vector2i(0, 1),
		Vector2i(1, 2),
		Vector2i(2, 3),
		Vector2i(3, 4),
		Vector2i(4, 5),
		Vector2i(5, 6),
		Vector2i(6, 3)
	]

	var coord_label: String = ""
	var ursa_alpha: float = 0.0
	var twinkle_phase: float = 0.0
	var is_hovered: bool = false
	var interactive: bool = false
	var matched_order: int = 0 # 0 = não acertado; 1..N = ordem acertada
	var wrong_flash: float = 0.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)

		# Fundo e grade astronômica translúcida
		var bg_col := Color(0.04, 0.08, 0.16, 0.16)
		var border_col := Color(0.58, 0.76, 0.96, 0.28)
		var border_w := 1.4

		if wrong_flash > 0.0:
			bg_col = Color(0.75, 0.14, 0.14, 0.34 * wrong_flash)
			border_col = Color(1.0, 0.38, 0.36, 0.95)
			border_w = 3.0
		elif matched_order > 0:
			bg_col = Color(0.10, 0.38, 0.20, 0.28)
			border_col = Color("#6be67a")
			border_w = 2.6
		elif ursa_alpha > 0.02:
			bg_col = Color(0.10, 0.18, 0.34, 0.26 * ursa_alpha)
			border_col = Color(0.95, 0.85, 0.52, 0.35 + 0.60 * ursa_alpha)
			border_w = 2.2
		elif interactive and is_hovered:
			bg_col = Color(0.92, 0.82, 0.50, 0.18)
			border_col = Color("#ffe066")
			border_w = 2.5

		draw_rect(r, bg_col, true)
		draw_rect(r.grow(-1.0), border_col, false, border_w)

		# Coordenada náutica discreta no canto superior esquerdo (ex.: A1..E5)
		var font := ThemeDB.fallback_font
		var lbl_alpha := 0.52 if interactive else 0.30
		draw_string(font, Vector2(6.0, 15.0), coord_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.84, 0.90, 1.0, lbl_alpha))

		# Desenha a constelação Ursa Maior quando visível ou já acertada
		var draw_alpha := 1.0 if matched_order > 0 else ursa_alpha
		if draw_alpha > 0.01:
			_draw_ursa_major(draw_alpha, matched_order > 0)

		# Selo de ordem quando acertado na fase de memória
		if matched_order > 0:
			var badge_center := Vector2(size.x - 16.0, 16.0)
			draw_circle(badge_center, 11.0, Color(0.08, 0.26, 0.12, 0.94))
			draw_arc(badge_center, 11.0, 0.0, TAU, 20, Color("#74e379"), 1.8, true)
			var num_txt := str(matched_order)
			var tw := font.get_string_size(num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, badge_center + Vector2(-tw * 0.5, 4.5), num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e8ffe9"))

		# Marcação X em caso de erro
		if wrong_flash > 0.05:
			var cx := size * 0.5
			var d := minf(size.x, size.y) * 0.22
			var err_col := Color(1.0, 0.45, 0.42, clampf(wrong_flash, 0.0, 1.0))
			draw_line(cx + Vector2(-d, -d), cx + Vector2(d, d), err_col, 3.5, true)
			draw_line(cx + Vector2(d, -d), cx + Vector2(-d, d), err_col, 3.5, true)

	func _draw_ursa_major(alpha: float, matched: bool) -> void:
		var pts: Array[Vector2] = []
		var pad := Vector2(14.0, 12.0)
		var usable := size - pad * 2.0
		for p in URSA_STARS:
			pts.append(pad + Vector2(p.x * usable.x, p.y * usable.y))

		# Brilho suave de fundo da constelação
		var center := size * 0.5
		var halo_col := Color(0.45, 0.95, 0.58, 0.14 * alpha) if matched else Color(0.98, 0.88, 0.52, 0.18 * alpha)
		draw_circle(center, minf(size.x, size.y) * 0.44, halo_col)

		# Linhas luminosas ligando as 7 estrelas da Ursa Maior
		var line_col := Color(0.62, 0.96, 0.72, 0.85 * alpha) if matched else Color(0.98, 0.90, 0.58, 0.82 * alpha)
		for edge in URSA_EDGES:
			draw_line(pts[edge.x], pts[edge.y], line_col, 1.9, true)

		# Estrelas com cintilação
		for i in range(pts.size()):
			var sp := pts[i]
			var tw := 0.82 + 0.18 * sin(twinkle_phase + float(i) * 1.15)
			var star_r := (3.1 if i in [0, 5, 6] else 2.5) * tw
			var glow_col := Color(0.75, 1.0, 0.82, 0.38 * alpha) if matched else Color(1.0, 0.94, 0.68, 0.42 * alpha)
			var core_col := Color(1.0, 1.0, 0.95, 0.98 * alpha)
			draw_circle(sp, star_r * 2.3, glow_col)
			# Raios em cruz da estrela
			var ray := star_r * 2.5
			draw_line(sp + Vector2(-ray, 0), sp + Vector2(ray, 0), Color(1.0, 0.98, 0.86, 0.68 * alpha), 1.1, true)
			draw_line(sp + Vector2(0, -ray), sp + Vector2(0, ray), Color(1.0, 0.98, 0.86, 0.68 * alpha), 1.1, true)
			draw_circle(sp, star_r, core_col)


class CloudVeilLayer extends Control:
	## Camada sutil de nuvens noturnas deslizando pelo céu enquanto o Jahu voa.
	var clouds: Array[Dictionary] = []

	func setup_clouds(area_size: Vector2) -> void:
		clouds.clear()
		for i in range(9):
			clouds.append({
				"pos": Vector2(float(i) * 165.0, 108.0 + float((i * 53) % 340)),
				"rx": 95.0 + float((i * 29) % 70),
				"ry": 26.0 + float((i * 17) % 24),
				"speed": 22.0 + float((i * 13) % 28),
				"alpha": 0.08 + float(i % 3) * 0.035,
				"wrap_w": area_size.x + 260.0
			})

	func step_clouds(delta: float) -> void:
		for c in clouds:
			var p: Vector2 = c["pos"]
			p.x -= float(c["speed"]) * delta
			if p.x < -160.0:
				p.x += float(c["wrap_w"])
			c["pos"] = p
		queue_redraw()

	func _draw() -> void:
		for c in clouds:
			var p: Vector2 = c["pos"]
			var rx := float(c["rx"])
			var ry := float(c["ry"])
			var a := float(c["alpha"])
			var col := Color(0.16, 0.22, 0.34, a)
			for off in [Vector2(-rx * 0.35, 4.0), Vector2(0.0, -5.0), Vector2(rx * 0.38, 3.0)]:
				var pts := PackedVector2Array()
				var segs := 18
				for k in range(segs):
					var ang := TAU * float(k) / float(segs)
					pts.append(p + off + Vector2(cos(ang) * rx * 0.52, sin(ang) * ry))
				draw_colored_polygon(pts, col)


var _play_layer: Control
var _top_bar: PanelContainer
var _clouds_layer: CloudVeilLayer
var _cells: Array[SkyCell] = []
var _cell_buttons: Array[Button] = []

var _phase: Phase = Phase.BRIEFING
var _flight_elapsed: float = 0.0
var _anim_time: float = 0.0
var _pause_timer: float = 0.0
var _attempts: int = 1

var _sequence: Array[int] = []
var _recall_index: int = 0
var _active_slot: int = -1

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
	_build_sky_grid()
	_build_hud()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


func _process(delta: float) -> void:
	_anim_time += delta

	# Nuvens noturnas e leve movimento de voo contínuo do Jahu
	if _clouds_layer:
		_clouds_layer.step_clouds(delta)

	for cell in _cells:
		var needs_redraw := false
		if cell.ursa_alpha > 0.01 or cell.matched_order > 0:
			cell.twinkle_phase += delta * 5.2
			needs_redraw = true
		if cell.wrong_flash > 0.0:
			cell.wrong_flash = maxf(cell.wrong_flash - delta * 1.1, 0.0)
			needs_redraw = true
		if needs_redraw:
			cell.queue_redraw()

	match _phase:
		Phase.OBSERVING:
			_process_observing(delta)
		Phase.WRONG_PAUSE:
			_pause_timer -= delta
			if _pause_timer <= 0.0:
				_start_observation_round()


func _process_observing(delta: float) -> void:
	_flight_elapsed = minf(_flight_elapsed + delta, FLIGHT_DURATION)
	_update_timer_ui()

	if _flight_elapsed >= FLIGHT_DURATION:
		_enter_recall_phase()
		return

	var slot_idx := mini(int(_flight_elapsed / SLOT_DURATION), _sequence.size() - 1)
	var slot_t := fmod(_flight_elapsed, SLOT_DURATION) / SLOT_DURATION

	# Calcula opacidade suave (aparece e desaparece entre as nuvens)
	var alpha := 0.0
	if slot_t < VISIBLE_RATIO:
		var vis_t := slot_t / VISIBLE_RATIO
		if vis_t < 0.22:
			alpha = vis_t / 0.22
		elif vis_t > 0.78:
			alpha = (1.0 - vis_t) / 0.22
		else:
			alpha = 1.0

	var target_cell_idx := _sequence[slot_idx]
	if slot_idx != _active_slot:
		_active_slot = slot_idx
		_feedback_label.text = "✦ Aparição %d de %d — memorize a posição da Ursa Maior no céu! (%s)" % [
			slot_idx + 1,
			_sequence.size(),
			_cells[target_cell_idx].coord_label
		]
		_feedback_label.add_theme_color_override("font_color", Color("#ffe066"))

	for i in range(_cells.size()):
		var desired := alpha if i == target_cell_idx else 0.0
		if absf(_cells[i].ursa_alpha - desired) > 0.004:
			_cells[i].ursa_alpha = desired
			_cells[i].queue_redraw()


func _start_observation_round() -> void:
	_phase = Phase.OBSERVING
	_flight_elapsed = 0.0
	_recall_index = 0
	_active_slot = -1
	_generate_sequence()

	for cell in _cells:
		cell.ursa_alpha = 0.0
		cell.matched_order = 0
		cell.wrong_flash = 0.0
		cell.interactive = false
		cell.queue_redraw()

	for btn in _cell_buttons:
		btn.mouse_default_cursor_shape = Control.CURSOR_ARROW

	_update_timer_ui()
	_feedback_label.text = "O Jahu segue voando pela noite nublada! Memorize onde a Ursa Maior aparece durante 7 segundos..."
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)


func _generate_sequence() -> void:
	var pool: Array[int] = []
	for i in range(GRID_COLS * GRID_ROWS):
		pool.append(i)
	pool.shuffle()
	_sequence.clear()
	for i in range(APPEARANCE_COUNT):
		_sequence.append(pool[i])


func _enter_recall_phase() -> void:
	_phase = Phase.RECALL
	_recall_index = 0
	_flight_elapsed = FLIGHT_DURATION
	_update_timer_ui()

	for cell in _cells:
		cell.ursa_alpha = 0.0
		cell.interactive = true
		cell.queue_redraw()

	for btn in _cell_buttons:
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_timer_label.text = "Memória: 0 / %d" % _sequence.size()
	_timer_bar.max_value = float(_sequence.size())
	_timer_bar.value = 0.0
	_feedback_label.text = "AGORA! Toque nos %d espaços da matriz 5×5 na ordem exata em que a Ursa Maior apareceu!" % _sequence.size()
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))


func _on_cell_clicked(cell_idx: int) -> void:
	if _phase != Phase.RECALL:
		return

	var cell := _cells[cell_idx]
	if cell.matched_order > 0:
		return

	var expected_idx := _sequence[_recall_index]
	if cell_idx == expected_idx:
		_recall_index += 1
		cell.matched_order = _recall_index
		cell.ursa_alpha = 1.0
		cell.queue_redraw()

		_timer_label.text = "Memória: %d / %d" % [_recall_index, _sequence.size()]
		_timer_bar.value = float(_recall_index)

		if _recall_index >= _sequence.size():
			_complete_mission()
		else:
			_feedback_label.text = "✓ Posição %d (%s) correta! Clique na próxima aparição (%d / %d)." % [
				_recall_index,
				cell.coord_label,
				_recall_index,
				_sequence.size()
			]
			_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
	else:
		# Erro na sequência -> reinicia o voo de observação de 7 segundos
		_attempts += 1
		_phase = Phase.WRONG_PAUSE
		_pause_timer = RETRY_PAUSE
		cell.wrong_flash = 1.0
		cell.queue_redraw()

		for c in _cells:
			c.interactive = false
			c.queue_redraw()

		_feedback_label.text = "✗ Sequência incorreta em %s! As nuvens cobriram o céu — observando novo voo de 7 segundos..." % cell.coord_label
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _complete_mission() -> void:
	_phase = Phase.COMPLETED
	for c in _cells:
		c.interactive = false
		c.queue_redraw()

	_feedback_label.text = "✓ Rumo astronômico confirmado! A Ursa Maior guiou o Jahu com precisão pelo Atlântico Sul!"
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
	_result_desc.text = "Mesmo sob densas nuvens noturnas em alto-mar, você memorizou todas as %d aparições da Ursa Maior e manteve o Jahu no rumo certo para Fernando de Noronha! (Tentativas: %d)" % [_sequence.size(), _attempts]
	_result_banner.visible = true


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
		_top_bar.offset_bottom = 90.0 + mt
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
	if tex == null:
		var fallback := ColorRect.new()
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.color = Color("#081326")
		add_child(fallback)
	_play_layer = RouteState.build_fitted_backdrop(self, tex, BASE_SIZE, "PlayLayer")

	_clouds_layer = CloudVeilLayer.new()
	_clouds_layer.size = BASE_SIZE
	_clouds_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clouds_layer.setup_clouds(BASE_SIZE)
	_play_layer.add_child(_clouds_layer)


func _build_sky_grid() -> void:
	var row_letters := ["A", "B", "C", "D", "E"]
	var cell_w := (GRID_RECT.size.x - CELL_GAP * float(GRID_COLS - 1)) / float(GRID_COLS)
	var cell_h := (GRID_RECT.size.y - CELL_GAP * float(GRID_ROWS - 1)) / float(GRID_ROWS)

	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			var idx := r * GRID_COLS + c
			var pos := Vector2(
				GRID_RECT.position.x + float(c) * (cell_w + CELL_GAP),
				GRID_RECT.position.y + float(r) * (cell_h + CELL_GAP)
			)
			var cell_size := Vector2(cell_w, cell_h)

			var cell := SkyCell.new()
			cell.position = pos
			cell.size = cell_size
			cell.coord_label = "%s%d" % [row_letters[r], c + 1]
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_play_layer.add_child(cell)
			_cells.append(cell)

			var btn := _make_transparent_button(Rect2(pos, cell_size))
			btn.tooltip_text = "Setor celeste %s" % cell.coord_label
			btn.mouse_entered.connect(func() -> void:
				cell.is_hovered = true
				cell.queue_redraw()
			)
			btn.mouse_exited.connect(func() -> void:
				cell.is_hovered = false
				cell.queue_redraw()
			)
			btn.pressed.connect(func() -> void:
				_on_cell_clicked(idx)
			)
			_play_layer.add_child(btn)
			_cell_buttons.append(btn)


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 14
	_top_bar.offset_right = -14
	_top_bar.offset_top = 8
	_top_bar.offset_bottom = 90
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.18, 0.92), COLOR_GOLD))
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
	title.text = "TRAVESSIA — NAVEGAÇÃO NOTURNA NO ATLÂNTICO SUL"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Memorize os espaços da matriz 5×5 onde a Ursa Maior aparecer durante os 7 segundos de voo."
	_feedback_label.add_theme_font_size_override("font_size", 13)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	var timer_box := VBoxContainer.new()
	timer_box.custom_minimum_size = Vector2(215, 0)
	timer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_box.add_theme_constant_override("separation", 4)
	hbox.add_child(timer_box)

	_timer_label = Label.new()
	_timer_label.text = "Voo Noturno: 0.0s / 7.0s"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_label.add_theme_font_size_override("font_size", 17)
	_timer_label.add_theme_color_override("font_color", COLOR_GOLD)
	timer_box.add_child(_timer_label)

	_timer_bar = ProgressBar.new()
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = FLIGHT_DURATION
	_timer_bar.value = 0.0
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(205, 14)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.07, 0.14, 0.95)
	bar_bg.border_color = Color("#7a5c38")
	bar_bg.set_border_width_all(1)
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_left = 4
	bar_bg.corner_radius_bottom_right = 4
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#ffe066")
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
	_briefing_overlay.color = Color(0.03, 0.05, 0.10, 0.84)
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
	h.text = "TRAVESSIA — NAVEGAÇÃO NOTURNA"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "No meio do Atlântico Sul, entre Santiago e Fernando de Noronha, a noite cai sobre o oceano e não há onde pousar. O Jahu segue voando em meio às nuvens espessas, e a tripulação depende da navegação astronômica — acompanhando a constelação da Ursa Maior nas brechas do céu — para manter o rumo até o Brasil."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR:\n1) O céu noturno acima do Jahu está dividido em uma matriz 5×5.\n2) Durante 7 segundos de voo, a constelação da Ursa Maior aparecerá e desaparecerá em 5 posições diferentes dessa matriz.\n3) Memorize cada local e, ao final dos 7 segundos, clique nos espaços na sequência exata das aparições para acertar o rumo até Fernando de Noronha!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("INICIAR NAVEGAÇÃO NOTURNA >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(310, 52)
	start_btn.pressed.connect(func() -> void:
		_briefing_overlay.visible = false
		_start_observation_round()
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
	title.text = "✓ NAVEGAÇÃO NOTURNA CONCLUÍDA!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("SEGUIR PARA FERNANDO DE NORONHA >>", true, 46)
	next_btn.custom_minimum_size = Vector2(330, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(5)
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _update_timer_ui() -> void:
	_timer_label.text = "Voo Noturno: %.1fs / %.1fs" % [_flight_elapsed, FLIGHT_DURATION]
	_timer_bar.max_value = FLIGHT_DURATION
	_timer_bar.value = _flight_elapsed


func _make_transparent_button(r: Rect2) -> Button:
	var btn := Button.new()
	btn.position = r.position
	btn.size = r.size
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("focus", empty)
	return btn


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
