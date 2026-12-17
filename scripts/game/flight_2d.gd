extends Node2D

## Sistema de voo 2D em visão lateral do Jahu entre os 11 pontos da rota.
## O avião voa para frente automaticamente; o jogador usa as setas (ou toque) para subir/descer,
## desvia de nuvens, animais, balões e outras aeronaves, e aterrissa automaticamente ao chegar.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"

const FORWARD_SPEED := 280.0
const VERTICAL_SPEED := 270.0
const LEG_DISTANCE := 5200.0
const PLANE_X := 240.0
const MIN_ALT_Y := 148.0
const MAX_ALT_Y := 555.0
const WATER_Y := 604.0
const MAX_INTEGRITY := 3

const OBSTACLE_TYPES := ["cloud", "bird", "balloon", "plane"]

var _plane: Node2D
var _propeller: Polygon2D
var _route_map: SideRouteMap
var _waves_layer: Node2D
var _obstacles_layer: Node2D
var _port_marker: Node2D

var _distance: float = 0.0
var _vel_y: float = 0.0
var _integrity: int = MAX_INTEGRITY
var _invuln_timer: float = 0.0
var _spawn_timer: float = 1.1

var _touch_up: bool = false
var _touch_down: bool = false

var _flying: bool = true
var _landing: bool = false
var _finished: bool = false

var _obstacles: Array[Dictionary] = []

var _status_label: Label
var _integrity_label: Label
var _result_overlay: ColorRect
var _result_title: Label
var _result_desc: Label
var _action_btn: Button
var _retry_btn: Button


func _ready() -> void:
	randomize()
	_build_sky_and_ocean()
	_build_port_marker()
	_obstacles_layer = Node2D.new()
	add_child(_obstacles_layer)
	_build_jahu_plane()
	_build_hud()
	_build_result_overlay()
	_update_hud()


func _process(delta: float) -> void:
	if _finished:
		return

	# Hélice girando sempre durante o voo/pouso
	if is_instance_valid(_propeller):
		_propeller.scale.y = sin(Time.get_ticks_msec() * 0.04)

	# Ondas rolando para trás (sensação de voo para frente)
	_scroll_waves(delta)

	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		_plane.modulate.a = 0.45 if int(_invuln_timer * 14.0) % 2 == 0 else 1.0
	else:
		_plane.modulate.a = 1.0

	if _landing:
		_process_auto_landing(delta)
		return

	if not _flying:
		return

	# Avanço automático para frente
	_distance += FORWARD_SPEED * delta
	var progress := clampf(_distance / LEG_DISTANCE, 0.0, 1.0)
	_route_map.set_flight_progress(RouteState.current_leg, progress)

	# Controle vertical com as setas (Cima / Baixo) ou botões touch
	var input_y := Input.get_axis("ui_up", "ui_down")
	if _touch_up:
		input_y = -1.0
	elif _touch_down:
		input_y = 1.0

	_vel_y = lerpf(_vel_y, input_y * VERTICAL_SPEED, 8.0 * delta)
	_plane.position.y = clampf(_plane.position.y + _vel_y * delta, MIN_ALT_Y, MAX_ALT_Y)
	_plane.rotation = lerp_angle(_plane.rotation, (_vel_y / VERTICAL_SPEED) * 0.24, 10.0 * delta)

	# Spawn e movimento de obstáculos
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and progress < 0.9:
		_spawn_obstacle()
		var min_gap := 0.85 if RouteState.current_leg >= 4 else 1.15
		_spawn_timer = randf_range(min_gap, min_gap + 0.65)

	_update_obstacles(delta)

	# Aproxima o porto/pista de destino nos últimos 15% do trajeto
	if progress >= 0.85:
		var t_port := (progress - 0.85) / 0.15
		_port_marker.visible = true
		_port_marker.position.x = lerpf(1340.0, PLANE_X + 180.0, t_port)

	if _distance >= LEG_DISTANCE:
		_start_auto_landing()


func _process_auto_landing(delta: float) -> void:
	# Pouso automático: desce suavemente até a linha da água
	var target_y := WATER_Y - 12.0
	_plane.position.y = move_toward(_plane.position.y, target_y, 130.0 * delta)
	_plane.rotation = lerp_angle(_plane.rotation, 0.0, 5.0 * delta)
	_status_label.text = "POUSO AUTOMÁTICO EM %s..." % RouteState.get_destination().to_upper()

	if absf(_plane.position.y - target_y) <= 1.5:
		_landing = false
		_finished = true
		_show_arrival_panel()


func _start_auto_landing() -> void:
	_flying = false
	_landing = true
	_route_map.set_flight_progress(RouteState.current_leg, 1.0)
	_clear_obstacles()


func _build_sky_and_ocean() -> void:
	var sky := ColorRect.new()
	sky.color = Color("#1e5263")
	sky.size = Vector2(1280, WATER_Y)
	add_child(sky)

	var horizon := ColorRect.new()
	horizon.color = Color("#3a7580")
	horizon.position = Vector2(0, WATER_Y - 70)
	horizon.size = Vector2(1280, 70)
	add_child(horizon)

	var ocean := ColorRect.new()
	ocean.color = Color("#0f3342")
	ocean.position = Vector2(0, WATER_Y)
	ocean.size = Vector2(1280, 720.0 - WATER_Y)
	add_child(ocean)

	_waves_layer = Node2D.new()
	add_child(_waves_layer)
	for i in range(18):
		var wave := Polygon2D.new()
		wave.color = Color("#4d8fa0")
		wave.polygon = PackedVector2Array([
			Vector2(-32, 0), Vector2(0, -6), Vector2(32, 0), Vector2(0, 3)
		])
		wave.position = Vector2(i * 80.0, WATER_Y + 12.0 + float(i % 3) * 18.0)
		_waves_layer.add_child(wave)


func _scroll_waves(delta: float) -> void:
	var speed := FORWARD_SPEED * (0.45 if _landing else 1.0)
	for child in _waves_layer.get_children():
		var w := child as Node2D
		w.position.x -= speed * delta
		if w.position.x < -50.0:
			w.position.x += 18.0 * 80.0


func _build_port_marker() -> void:
	_port_marker = Node2D.new()
	_port_marker.position = Vector2(1360, WATER_Y)
	_port_marker.visible = false
	add_child(_port_marker)

	var dock := Polygon2D.new()
	dock.color = Color("#6e4c2b")
	dock.polygon = PackedVector2Array([
		Vector2(-120, 0), Vector2(120, 0), Vector2(130, 18), Vector2(-130, 18)
	])
	_port_marker.add_child(dock)

	var pole := Polygon2D.new()
	pole.color = Color("#d4ae6a")
	pole.polygon = PackedVector2Array([
		Vector2(60, 0), Vector2(66, 0), Vector2(66, -78), Vector2(60, -78)
	])
	_port_marker.add_child(pole)

	var sign_lbl := Label.new()
	sign_lbl.text = RouteState.get_destination().to_upper()
	sign_lbl.position = Vector2(-10, -106)
	sign_lbl.add_theme_font_size_override("font_size", 18)
	sign_lbl.add_theme_color_override("font_color", Color("#f7ebd2"))
	_port_marker.add_child(sign_lbl)


func _build_jahu_plane() -> void:
	_plane = Node2D.new()
	_plane.name = "JahuPlane"
	_plane.position = Vector2(PLANE_X, 340.0)
	add_child(_plane)

	# Casco duplo estilo Savoia-Marchetti S.55
	var hull := Polygon2D.new()
	hull.color = Color("#efe0c1")
	hull.polygon = PackedVector2Array([
		Vector2(-52, 8), Vector2(46, 8), Vector2(58, -1),
		Vector2(24, -10), Vector2(-42, -8)
	])
	_plane.add_child(hull)

	var bottom := Polygon2D.new()
	bottom.color = Color("#244c63")
	bottom.polygon = PackedVector2Array([
		Vector2(-50, 8), Vector2(46, 8), Vector2(40, 14), Vector2(-44, 14)
	])
	_plane.add_child(bottom)

	var wing := Polygon2D.new()
	wing.color = Color("#cbb386")
	wing.polygon = PackedVector2Array([
		Vector2(-22, -12), Vector2(26, -12), Vector2(18, -20), Vector2(-16, -20)
	])
	_plane.add_child(wing)

	var engine := Polygon2D.new()
	engine.color = Color("#5b4632")
	engine.polygon = PackedVector2Array([
		Vector2(-10, -28), Vector2(16, -28), Vector2(16, -20), Vector2(-10, -20)
	])
	_plane.add_child(engine)

	_propeller = Polygon2D.new()
	_propeller.color = Color("#d4ae6a")
	_propeller.position = Vector2(18, -24)
	_propeller.polygon = PackedVector2Array([
		Vector2(-2, -14), Vector2(2, -14), Vector2(2, 14), Vector2(-2, 14)
	])
	_plane.add_child(_propeller)


func _spawn_obstacle() -> void:
	var kind: String = OBSTACLE_TYPES[randi() % OBSTACLE_TYPES.size()]
	var node := Node2D.new()
	var y_pos := randf_range(MIN_ALT_Y + 12.0, MAX_ALT_Y - 12.0)
	node.position = Vector2(1340.0, y_pos)

	var radius := 28.0
	var speed := FORWARD_SPEED

	match kind:
		"cloud":
			radius = 36.0
			speed = FORWARD_SPEED * 0.9
			for offset in [Vector2(-18, 4), Vector2(0, -10), Vector2(20, 4)]:
				var puff := Polygon2D.new()
				puff.color = Color("#cad6dc")
				puff.polygon = _circle_poly(22.0, 10)
				puff.position = offset
				node.add_child(puff)
		"bird":
			radius = 22.0
			speed = FORWARD_SPEED * 1.25
			var wing_l := Polygon2D.new()
			wing_l.color = Color("#f7ebd2")
			wing_l.polygon = PackedVector2Array([
				Vector2(-18, -8), Vector2(0, 2), Vector2(18, -8), Vector2(0, 7)
			])
			node.add_child(wing_l)
		"balloon":
			radius = 28.0
			speed = FORWARD_SPEED * 0.75
			var bag := Polygon2D.new()
			bag.color = Color("#b52b23")
			bag.polygon = _circle_poly(24.0, 12)
			bag.position = Vector2(0, -8)
			node.add_child(bag)
			var basket := Polygon2D.new()
			basket.color = Color("#6e4c2b")
			basket.polygon = PackedVector2Array([
				Vector2(-8, 18), Vector2(8, 18), Vector2(6, 28), Vector2(-6, 28)
			])
			node.add_child(basket)
		"plane":
			radius = 28.0
			speed = FORWARD_SPEED * 1.45
			var body := Polygon2D.new()
			body.color = Color("#7e1f1a")
			body.polygon = PackedVector2Array([
				Vector2(-32, 0), Vector2(26, -8), Vector2(30, 6), Vector2(-24, 8)
			])
			node.add_child(body)
			var bi_wing := Polygon2D.new()
			bi_wing.color = Color("#d4ae6a")
			bi_wing.polygon = PackedVector2Array([
				Vector2(-8, -14), Vector2(14, -14), Vector2(14, -8), Vector2(-8, -8)
			])
			node.add_child(bi_wing)

	_obstacles_layer.add_child(node)
	_obstacles.append({"node": node, "radius": radius, "speed": speed, "kind": kind})


func _update_obstacles(delta: float) -> void:
	var to_remove: Array[int] = []
	for i in range(_obstacles.size()):
		var ob: Dictionary = _obstacles[i]
		var n: Node2D = ob["node"]
		n.position.x -= float(ob["speed"]) * delta
		if ob["kind"] == "bird":
			n.position.y += sin(Time.get_ticks_msec() * 0.008 + float(i)) * 45.0 * delta

		if _invuln_timer <= 0.0 and n.position.distance_to(_plane.position) < float(ob["radius"]) + 28.0:
			_on_obstacle_hit()
			if _finished or not _flying:
				return
			to_remove.append(i)
		elif n.position.x < -100.0:
			to_remove.append(i)

	for idx in range(to_remove.size() - 1, -1, -1):
		var rem_idx := to_remove[idx]
		if rem_idx < _obstacles.size():
			var rem_node: Node2D = _obstacles[rem_idx]["node"]
			if is_instance_valid(rem_node):
				rem_node.queue_free()
			_obstacles.remove_at(rem_idx)


func _clear_obstacles() -> void:
	for ob in _obstacles:
		if is_instance_valid(ob["node"]):
			ob["node"].queue_free()
	_obstacles.clear()


func _on_obstacle_hit() -> void:
	_integrity -= 1
	_invuln_timer = 1.2
	_update_hud()
	if _integrity <= 0:
		_flying = false
		_finished = true
		_clear_obstacles()
		_show_crash_panel()


func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	var top_panel := PanelContainer.new()
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 10
	top_panel.offset_bottom = 122
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.08, 0.05, 0.88), Color("#d4ae6a")))
	ui.add_child(top_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	top_panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vbox.add_child(row)

	var menu_btn := _make_button("← MENU", false, 32)
	menu_btn.custom_minimum_size = Vector2(96, 32)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color("#f7ebd2"))
	row.add_child(_status_label)

	_integrity_label = Label.new()
	_integrity_label.add_theme_font_size_override("font_size", 16)
	_integrity_label.add_theme_color_override("font_color", Color("#d4ae6a"))
	row.add_child(_integrity_label)

	_route_map = SideRouteMap.new()
	_route_map.custom_minimum_size = Vector2(1200, 74)
	_route_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_route_map)
	_route_map.set_flight_progress(RouteState.current_leg, 0.0)

	# Controles touch opcionais (canto inferior esquerdo) para mobile
	var touch_box := VBoxContainer.new()
	touch_box.position = Vector2(22, 560)
	touch_box.add_theme_constant_override("separation", 10)
	ui.add_child(touch_box)

	var btn_up := _make_button("▲ SUBIR", false, 52)
	btn_up.custom_minimum_size = Vector2(120, 52)
	btn_up.button_down.connect(func() -> void: _touch_up = true)
	btn_up.button_up.connect(func() -> void: _touch_up = false)
	touch_box.add_child(btn_up)

	var btn_down := _make_button("▼ DESCER", false, 52)
	btn_down.custom_minimum_size = Vector2(120, 52)
	btn_down.button_down.connect(func() -> void: _touch_down = true)
	btn_down.button_up.connect(func() -> void: _touch_down = false)
	touch_box.add_child(btn_down)


func _build_result_overlay() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)

	_result_overlay = ColorRect.new()
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.color = Color(0.05, 0.04, 0.03, 0.84)
	_result_overlay.visible = false
	ui.add_child(_result_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 320)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#efe0c1"), Color("#d4ae6a")))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_result_title)

	_result_desc = Label.new()
	_result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 16)
	_result_desc.add_theme_color_override("font_color", Color("#2c1d11"))
	vbox.add_child(_result_desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)

	_retry_btn = _make_button("VOAR NOVAMENTE", true, 48)
	_retry_btn.custom_minimum_size = Vector2(210, 48)
	_retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	row.add_child(_retry_btn)

	_action_btn = _make_button("CONTINUAR >>", true, 48)
	_action_btn.custom_minimum_size = Vector2(260, 48)
	_action_btn.pressed.connect(_on_continue_pressed)
	row.add_child(_action_btn)

	var menu_btn := _make_button("MENU PRINCIPAL", false, 44)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.custom_minimum_size = Vector2(180, 44)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	vbox.add_child(menu_btn)


func _show_arrival_panel() -> void:
	_result_overlay.visible = true
	var dest := RouteState.get_destination()
	_result_title.text = "POUSO EM %s!" % dest.to_upper()
	_result_title.add_theme_color_override("font_color", Color("#1f571e"))
	_retry_btn.visible = false

	if RouteState.next_mission_scene != "":
		_result_desc.text = "O Jahu pousou com segurança em %s.\nPrepare-se para a próxima etapa da expedição!" % dest
		_action_btn.text = RouteState.next_mission_label if RouteState.next_mission_label != "" else "PRÓXIMA MISSÃO >>"
		_action_btn.visible = true
	elif RouteState.has_more_legs():
		var next_dest := RouteState.STOPS[RouteState.current_leg + 2]
		_result_desc.text = "Escala concluída em %s!\nDecole novamente rumo a %s." % [dest, next_dest]
		_action_btn.text = "DECOLAR PARA %s >>" % next_dest.to_upper()
		_action_btn.visible = true
	else:
		_result_title.text = "CHEGADA TRIUNFAL EM SÃO PAULO!"
		_result_desc.text = "Parabéns! Você completou toda a travessia do Atlântico Sul a bordo do Jahu, de Gênova até São Paulo!"
		_action_btn.visible = false


func _show_crash_panel() -> void:
	_result_overlay.visible = true
	_result_title.text = "AERONAVE AVARIADA!"
	_result_title.add_theme_color_override("font_color", Color("#7e1f1a"))
	_result_desc.text = "O Jahu sofreu muitas colisões entre %s e %s.\nDesvie das nuvens, animais, balões e outras aeronaves usando as setas!" % [RouteState.get_origin(), RouteState.get_destination()]
	_retry_btn.visible = true
	_action_btn.visible = false


func _on_continue_pressed() -> void:
	if RouteState.next_mission_scene != "":
		var target := RouteState.next_mission_scene
		RouteState.next_mission_scene = ""
		RouteState.next_mission_label = ""
		get_tree().change_scene_to_file(target)
	elif RouteState.has_more_legs():
		RouteState.current_leg += 1
		get_tree().reload_current_scene()


func _update_hud() -> void:
	_status_label.text = "TRECHO: %s → %s  (Use ↑/↓ para desviar)" % [RouteState.get_origin(), RouteState.get_destination()]
	_integrity_label.text = "INTEGRIDADE: %d / %d" % [maxi(_integrity, 0), MAX_INTEGRITY]


func _circle_poly(radius: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := (float(i) / float(segments)) * TAU
		pts.append(Vector2(cos(a) * radius, sin(a) * radius))
	return pts


func _make_button(label_text: String, primary: bool, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(180, min_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
	var bg := Color("#7e1f1a") if primary else Color("#efe0c1")
	var fg := Color("#f7ebd2") if primary else Color("#2c1d11")
	var bd := Color("#d4ae6a") if primary else Color("#7a5c38")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, bd))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg.lightened(0.12), Color("#d4ae6a")))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.15), bd))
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
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb
