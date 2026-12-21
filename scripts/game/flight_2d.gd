extends Node2D

## Sistema de voo 2D em visão lateral do Jahu entre os 11 pontos da rota.
## O avião voa para frente automaticamente; o jogador usa as setas (ou toque) para subir/descer,
## desvia de nuvens, animais, balões e outras aeronaves, e aterrissa automaticamente ao chegar.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const TRAVESSIA_MISSION_SCENE := "res://scenes/missions/mission7_travessia.tscn"
const LEG0_INTRO_VIDEO := "res://video001.ogv"

const FORWARD_SPEED := 280.0
const VERTICAL_SPEED := 270.0
const LEG_DISTANCE := 5200.0
const PLANE_X := 240.0
const MIN_ALT_Y := 148.0
const MAX_ALT_Y := 555.0
const WATER_Y := 604.0
const MAX_INTEGRITY := 3

const OBSTACLE_TYPES := ["cloud", "bird", "balloon", "plane"]

const STORM_DELAY := 2.0
const STORM_RAMP_DURATION := 10.0
const DAY_SKY_COLOR := Color("#1e5263")
const DAY_HORIZON_COLOR := Color("#3a7580")
const DAY_OCEAN_COLOR := Color("#0f3342")
const DAY_WAVE_COLOR := Color("#4d8fa0")
const STORM_SKY_COLOR := Color("#0a1420")
const STORM_HORIZON_COLOR := Color("#162636")
const STORM_OCEAN_COLOR := Color("#06131f")
const STORM_WAVE_COLOR := Color("#233d52")

var _plane: Node2D
var _propeller_front: Polygon2D
var _propeller_rear: Polygon2D
var _route_map: SideRouteMap
var _sky_rect: ColorRect
var _horizon_rect: ColorRect
var _ocean_rect: ColorRect
var _ground_rect: ColorRect
var _waves_layer: Node2D
var _coast_layer: Node2D
var _ground_layer: Node2D
var _storm_clouds_layer: Node2D
var _obstacles_layer: Node2D
var _smoke_layer: Node2D
var _lightning_layer: Node2D
var _rain_layer: Node2D
var _storm_dark_overlay: ColorRect
var _lightning_flash_overlay: ColorRect
var _port_marker: Node2D

var _view_size: Vector2 = Vector2(1280.0, 720.0)
var _top_panel: PanelContainer
var _touch_box: VBoxContainer

var _distance: float = 0.0
var _flight_time: float = 0.0
var _vel_y: float = 0.0
var _integrity: int = MAX_INTEGRITY
var _invuln_timer: float = 0.0
var _spawn_timer: float = 1.1
var _smoke_timer: float = 0.0
var _smoke_started: bool = false
var _smoke_particles: Array[Dictionary] = []

var _storm_intensity: float = 0.0
var _storm_stage: int = 0
var _lightning_timer: float = 1.2
var _flash_alpha: float = 0.0
var _active_bolts: Array[Dictionary] = []
var _rain_drops: Array[Dictionary] = []

var _touch_up: bool = false
var _touch_down: bool = false
var _touch_drag_active: bool = false
var _touch_drag_index: int = -1
var _touch_target_y: float = 340.0

var _flying: bool = true
var _landing: bool = false
var _finished: bool = false
var _playing_intro_video: bool = false

var _intro_video_layer: CanvasLayer
var _intro_video_player: VideoStreamPlayer

var _obstacles: Array[Dictionary] = []

var _status_label: Label
var _integrity_label: Label
var _result_overlay: ColorRect
var _result_title: Label
var _result_desc: Label
var _action_btn: Button
var _retry_btn: Button

var _arrival_banner: PanelContainer
var _arrival_title: Label
var _arrival_desc: Label
var _arrival_action_btn: Button


func _ready() -> void:
	randomize()
	_view_size = get_viewport_rect().size
	if _view_size.x < 1280.0:
		_view_size.x = 1280.0
	if _view_size.y < 720.0:
		_view_size.y = 720.0
	_build_sky_and_ocean()
	if _is_storm_leg():
		_build_storm_background()
	_build_port_marker()
	_obstacles_layer = Node2D.new()
	add_child(_obstacles_layer)
	_smoke_layer = Node2D.new()
	add_child(_smoke_layer)
	_build_jahu_plane()
	if _is_storm_leg():
		_build_storm_foreground()
	_build_hud()
	_build_result_overlay()
	_update_hud()
	get_viewport().size_changed.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")
	if RouteState.current_leg == 0 and not RouteState.has_played_leg_video(0):
		_start_intro_video(LEG0_INTRO_VIDEO)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _playing_intro_video:
			_finish_intro_video()
		else:
			get_tree().change_scene_to_file(MENU_SCENE)


func _on_viewport_resized() -> void:
	var vp := get_viewport_rect().size
	_view_size = Vector2(maxf(vp.x, 1280.0), maxf(vp.y, 720.0))
	if is_instance_valid(_sky_rect):
		_sky_rect.size = Vector2(_view_size.x, WATER_Y)
	if is_instance_valid(_horizon_rect):
		_horizon_rect.size = Vector2(_view_size.x, 70.0)
	if is_instance_valid(_ocean_rect):
		_ocean_rect.size = Vector2(_view_size.x, _view_size.y - WATER_Y)
	if is_instance_valid(_ground_rect):
		_ground_rect.size = Vector2(_view_size.x, _view_size.y - WATER_Y)
	if is_instance_valid(_storm_dark_overlay):
		_storm_dark_overlay.size = _view_size
	if is_instance_valid(_lightning_flash_overlay):
		_lightning_flash_overlay.size = _view_size

	var safe := RouteState.get_safe_margins(get_viewport())
	if is_instance_valid(_top_panel):
		_top_panel.offset_left = 14.0 + float(safe["left"])
		_top_panel.offset_right = -14.0 - float(safe["right"])
		_top_panel.offset_top = 10.0 + float(safe["top"])
		_top_panel.offset_bottom = 122.0 + float(safe["top"])
	if is_instance_valid(_touch_box):
		_touch_box.offset_left = 18.0 + float(safe["left"])
		_touch_box.offset_bottom = -18.0 - float(safe["bottom"])
		_touch_box.offset_top = -170.0 - float(safe["bottom"])
	if is_instance_valid(_arrival_banner):
		_arrival_banner.offset_left = 18.0 + float(safe["left"])
		_arrival_banner.offset_right = -18.0 - float(safe["right"])
		_arrival_banner.offset_bottom = -14.0 - float(safe["bottom"])
		_arrival_banner.offset_top = -124.0 - float(safe["bottom"])


func _unhandled_input(event: InputEvent) -> void:
	if _playing_intro_video:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_finish_intro_video()
			get_viewport().set_input_as_handled()
		return

	if not _flying or _finished or _landing:
		return

	# Controle direto por toque/arraste vertical na tela (mobile)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if st.position.y > 125.0:
				_touch_drag_active = true
				_touch_drag_index = st.index
				_touch_target_y = clampf(st.position.y, MIN_ALT_Y, MAX_ALT_Y)
		elif st.index == _touch_drag_index:
			_touch_drag_active = false
			_touch_drag_index = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _touch_drag_active and sd.index == _touch_drag_index:
			_touch_target_y = clampf(sd.position.y, MIN_ALT_Y, MAX_ALT_Y)


func _process(delta: float) -> void:
	if _finished or _playing_intro_video:
		return

	# Hélices (dianteira e traseira) girando sempre durante o voo/pouso
	var prop_scale := sin(Time.get_ticks_msec() * 0.045)
	if is_instance_valid(_propeller_front):
		_propeller_front.scale.y = prop_scale
	if is_instance_valid(_propeller_rear):
		_propeller_rear.scale.y = -prop_scale

	# Cenário rolando para trás (sensação de voo para frente)
	_scroll_scenery(delta)
	_update_smoke(delta)
	if _is_storm_leg():
		_update_storm(delta)

	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		_plane.modulate.a = 0.45 if int(_invuln_timer * 14.0) % 2 == 0 else 1.0
	else:
		_plane.modulate.a = 1.0

	if _landing:
		if _smoke_started:
			_emit_black_smoke(delta)
		_process_auto_landing(delta)
		return

	if not _flying:
		return

	# Avanço automático para frente
	_flight_time += delta
	_distance += FORWARD_SPEED * delta
	var progress := clampf(_distance / LEG_DISTANCE, 0.0, 1.0)
	_route_map.set_flight_progress(RouteState.current_leg, progress)

	# Entre Gênova e Alicante (leg 0), na metade do percurso o motor começa a soltar fumaça preta
	if RouteState.current_leg == 0 and progress >= 0.5:
		if not _smoke_started:
			_smoke_started = true
			_status_label.text = "⚠ MOTOR SOLTANDO FUMAÇA PRETA! Mantenha o controle até Alicante!"
			_status_label.add_theme_color_override("font_color", Color("#ffd180"))
		_emit_black_smoke(delta)

	# Controle vertical com as setas (Cima / Baixo), botões touch ou arraste direto na tela
	var input_y := Input.get_axis("ui_up", "ui_down")
	if _touch_up:
		input_y = -1.0
	elif _touch_down:
		input_y = 1.0
	elif _touch_drag_active:
		var dy := _touch_target_y - _plane.position.y
		input_y = clampf(dy / 42.0, -1.0, 1.0)

	_vel_y = lerpf(_vel_y, input_y * VERTICAL_SPEED, 8.0 * delta)
	var storm_turbulence := 0.0
	if _is_storm_leg() and _storm_intensity > 0.05:
		storm_turbulence = sin(_flight_time * 3.8) * 16.0 * _storm_intensity
	_plane.position.y = clampf(_plane.position.y + (_vel_y + storm_turbulence) * delta, MIN_ALT_Y, MAX_ALT_Y)
	_plane.rotation = lerp_angle(_plane.rotation, (_vel_y / VERTICAL_SPEED) * 0.24, 10.0 * delta)

	# Spawn e movimento de obstáculos
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and progress < 0.9:
		_spawn_obstacle()
		var min_gap := 0.85 if RouteState.current_leg >= 4 else 1.15
		_spawn_timer = randf_range(min_gap, min_gap + 0.65)

	_update_obstacles(delta)

	# Aproxima o porto/pista de destino nos últimos 15% do trajeto (exceto em pontos em alto-mar como a Travessia)
	if progress >= 0.85 and not _is_travessia_leg():
		var t_port := (progress - 0.85) / 0.15
		_port_marker.visible = true
		_port_marker.position.x = lerpf(_view_size.x + 60.0, PLANE_X + 180.0, t_port)

	if _distance >= LEG_DISTANCE:
		if _is_travessia_leg():
			_enter_travessia_challenge()
		else:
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


func _start_intro_video(video_path: String) -> void:
	var stream: VideoStream = null
	if ResourceLoader.exists(video_path):
		stream = load(video_path) as VideoStream
	if stream == null:
		var theora := VideoStreamTheora.new()
		theora.file = video_path
		stream = theora
	if stream == null:
		return

	RouteState.mark_leg_video_played(RouteState.current_leg)
	_playing_intro_video = true
	_flying = false

	_intro_video_layer = CanvasLayer.new()
	_intro_video_layer.layer = 20
	add_child(_intro_video_layer)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color.BLACK
	_intro_video_layer.add_child(bg)

	var aspect := AspectRatioContainer.new()
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.ratio = 16.0 / 9.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	bg.add_child(aspect)

	_intro_video_player = VideoStreamPlayer.new()
	_intro_video_player.stream = stream
	_intro_video_player.expand = true
	_intro_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intro_video_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_intro_video_player.finished.connect(_finish_intro_video)
	aspect.add_child(_intro_video_player)

	var skip_btn := _make_button("PULAR VÍDEO >>", true, 52)
	var safe := RouteState.get_safe_margins(get_viewport())
	skip_btn.anchor_left = 1.0
	skip_btn.anchor_top = 1.0
	skip_btn.anchor_right = 1.0
	skip_btn.anchor_bottom = 1.0
	skip_btn.offset_left = -230.0 - float(safe["right"])
	skip_btn.offset_top = -72.0 - float(safe["bottom"])
	skip_btn.offset_right = -20.0 - float(safe["right"])
	skip_btn.offset_bottom = -20.0 - float(safe["bottom"])
	skip_btn.pressed.connect(_finish_intro_video)
	_intro_video_layer.add_child(skip_btn)

	_intro_video_player.play()


func _finish_intro_video() -> void:
	if not _playing_intro_video:
		return
	_playing_intro_video = false
	if is_instance_valid(_intro_video_player):
		_intro_video_player.stop()
	if is_instance_valid(_intro_video_layer):
		_intro_video_layer.queue_free()
	_intro_video_player = null
	_intro_video_layer = null
	_flying = true


func _is_travessia_leg() -> bool:
	return RouteState.get_destination() == "Travessia"


func _enter_travessia_challenge() -> void:
	# Na Travessia (meio do Atlântico), o Jahu não pousa: segue automaticamente para o desafio de navegação noturna.
	_flying = false
	_landing = false
	_finished = true
	_route_map.set_flight_progress(RouteState.current_leg, 1.0)
	_clear_obstacles()
	_status_label.text = "✦ TRAVESSIA DO ATLÂNTICO — INICIANDO NAVEGAÇÃO NOTURNA..."
	_status_label.add_theme_color_override("font_color", Color("#ffe066"))

	var target := RouteState.next_mission_scene if RouteState.next_mission_scene != "" else TRAVESSIA_MISSION_SCENE
	RouteState.next_mission_scene = ""
	RouteState.next_mission_label = ""

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 10
	add_child(fade_layer)
	var fade := ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.02, 0.04, 0.10, 0.0)
	fade_layer.add_child(fade)

	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(target))


func _get_scenery_mode(leg: int) -> String:
	# 0: Gênova->Alicante, 7..9: Natal->Recife->Salvador->Santos => oceano + continente na lateral
	if leg == 0 or (leg >= 7 and leg <= 9):
		return "ocean_with_coast"
	# 1: Alicante->Gibraltar, 10: Santos->São Paulo => continente embaixo no lugar do oceano
	if leg == 1 or leg == 10:
		return "continent_below"
	# 2..6: Gibraltar->Las Palmas->Santiago->Travessia->Fernando de Noronha->Natal => oceano aberto
	return "open_ocean"


func _is_night_leg() -> bool:
	# Trecho 2: Gibraltar -> Las Palmas ocorre à noite
	return RouteState.current_leg == 2


func _is_storm_leg() -> bool:
	# Trecho 3: Las Palmas -> Santiago enfrenta tempestade progressiva após 2s de voo
	return RouteState.current_leg == 3


func _build_sky_and_ocean() -> void:
	var mode := _get_scenery_mode(RouteState.current_leg)
	var is_night := _is_night_leg()

	_sky_rect = ColorRect.new()
	_sky_rect.color = Color("#071124") if is_night else DAY_SKY_COLOR
	_sky_rect.size = Vector2(1280, WATER_Y)
	add_child(_sky_rect)

	_horizon_rect = ColorRect.new()
	_horizon_rect.color = Color("#11223d") if is_night else DAY_HORIZON_COLOR
	_horizon_rect.position = Vector2(0, WATER_Y - 70)
	_horizon_rect.size = Vector2(1280, 70)
	add_child(_horizon_rect)

	if is_night:
		# Céu estrelado e lua cheia para a travessia noturna Gibraltar -> Las Palmas
		for i in range(65):
			var star := Polygon2D.new()
			var r := 1.2 + float(i % 3) * 0.65
			star.color = Color(0.95, 0.96, 1.0, 0.55 + float((i * 17) % 45) * 0.01)
			star.polygon = _circle_poly(r, 6)
			star.position = Vector2(float((i * 197 + 43) % 1250) + 15.0, float((i * 89 + 25) % 390) + 128.0)
			add_child(star)

		var moon_halo := Polygon2D.new()
		moon_halo.color = Color(0.88, 0.92, 1.0, 0.14)
		moon_halo.polygon = _circle_poly(56.0, 24)
		moon_halo.position = Vector2(1070, 210)
		add_child(moon_halo)

		var moon := Polygon2D.new()
		moon.color = Color("#f4efd6")
		moon.polygon = _circle_poly(30.0, 24)
		moon.position = Vector2(1070, 210)
		add_child(moon)

	# Continente na lateral (horizonte) para Gênova->Alicante e Natal->Santos
	_coast_layer = Node2D.new()
	_coast_layer.visible = (mode == "ocean_with_coast")
	add_child(_coast_layer)
	for i in range(12):
		var hill := Polygon2D.new()
		var h := 46.0 + float((i * 19) % 44)
		hill.color = Color("#5b5e3f") if i % 2 == 0 else Color("#6f6845")
		hill.polygon = PackedVector2Array([
			Vector2(-110, 0), Vector2(-45, -h), Vector2(35, -h * 0.78), Vector2(115, 0)
		])
		hill.position = Vector2(i * 170.0, WATER_Y)
		_coast_layer.add_child(hill)

	# Base inferior: continente (solo) OU oceano
	if mode == "continent_below":
		_ground_rect = ColorRect.new()
		_ground_rect.color = Color("#4a5d32")
		_ground_rect.position = Vector2(0, WATER_Y)
		_ground_rect.size = Vector2(_view_size.x, _view_size.y - WATER_Y)
		add_child(_ground_rect)

		_ground_layer = Node2D.new()
		add_child(_ground_layer)
		for i in range(18):
			var ridge := Polygon2D.new()
			var rh := 24.0 + float((i * 13) % 28)
			ridge.color = Color("#3b4d27") if i % 2 == 0 else Color("#5e6d3d")
			ridge.polygon = PackedVector2Array([
				Vector2(-75, 0), Vector2(-10, -rh), Vector2(75, 0)
			])
			ridge.position = Vector2(i * 115.0, WATER_Y + 6.0)
			_ground_layer.add_child(ridge)
	else:
		_ocean_rect = ColorRect.new()
		_ocean_rect.color = Color("#040e1a") if is_night else DAY_OCEAN_COLOR
		_ocean_rect.position = Vector2(0, WATER_Y)
		_ocean_rect.size = Vector2(_view_size.x, _view_size.y - WATER_Y)
		add_child(_ocean_rect)

		if is_night:
			# Reflexo sutil da lua no mar noturno
			var moon_ref := Polygon2D.new()
			moon_ref.color = Color(0.85, 0.90, 1.0, 0.12)
			moon_ref.polygon = PackedVector2Array([
				Vector2(1025, WATER_Y + 4), Vector2(1115, WATER_Y + 4),
				Vector2(1155, 720), Vector2(985, 720)
			])
			add_child(moon_ref)

		_waves_layer = Node2D.new()
		add_child(_waves_layer)
		for i in range(24):
			var wave := Polygon2D.new()
			wave.color = Color("#244563") if is_night else Color("#4d8fa0")
			wave.polygon = PackedVector2Array([
				Vector2(-32, 0), Vector2(0, -6), Vector2(32, 0), Vector2(0, 3)
			])
			wave.position = Vector2(i * 80.0, WATER_Y + 12.0 + float(i % 3) * 18.0)
			_waves_layer.add_child(wave)


func _scroll_scenery(delta: float) -> void:
	var speed := FORWARD_SPEED * (0.45 if _landing else 1.0)
	if is_instance_valid(_coast_layer) and _coast_layer.visible:
		for child in _coast_layer.get_children():
			var h := child as Node2D
			h.position.x -= speed * 0.35 * delta
			if h.position.x < -140.0:
				h.position.x += 12.0 * 170.0
	if is_instance_valid(_ground_layer):
		for child in _ground_layer.get_children():
			var r := child as Node2D
			r.position.x -= speed * delta
			if r.position.x < -90.0:
				r.position.x += 18.0 * 115.0
	if is_instance_valid(_waves_layer):
		var wave_speed := speed * (1.0 + 0.35 * _storm_intensity)
		for child in _waves_layer.get_children():
			var w := child as Node2D
			w.position.x -= wave_speed * delta
			if w.position.x < -50.0:
				w.position.x += 24.0 * 80.0


func _build_storm_background() -> void:
	_storm_clouds_layer = Node2D.new()
	_storm_clouds_layer.modulate.a = 0.0
	add_child(_storm_clouds_layer)

	for i in range(10):
		var cloud := Node2D.new()
		cloud.position = Vector2(i * 155.0, 126.0 + float((i * 17) % 28))
		for puff_data in [
			[Vector2(-48, 8), 36.0],
			[Vector2(-12, -4), 46.0],
			[Vector2(28, 4), 40.0],
			[Vector2(58, 12), 30.0]
		]:
			var puff := Polygon2D.new()
			puff.color = Color("#4a5c6e")
			puff.polygon = _circle_poly(float(puff_data[1]), 12)
			puff.position = puff_data[0]
			cloud.add_child(puff)
		_storm_clouds_layer.add_child(cloud)


func _build_storm_foreground() -> void:
	_lightning_layer = Node2D.new()
	add_child(_lightning_layer)

	_rain_layer = Node2D.new()
	add_child(_rain_layer)

	for i in range(90):
		var drop := Line2D.new()
		drop.width = randf_range(1.2, 2.2)
		drop.default_color = Color(0.76, 0.87, 0.96, 0.45)
		var drop_len := randf_range(18.0, 32.0)
		drop.points = PackedVector2Array([Vector2.ZERO, Vector2(-drop_len * 0.35, drop_len)])
		drop.position = Vector2(randf_range(0.0, _view_size.x + 60.0), randf_range(115.0, WATER_Y + 30.0))
		drop.visible = false
		_rain_layer.add_child(drop)
		_rain_drops.append({
			"node": drop,
			"speed_mult": randf_range(0.85, 1.25)
		})

	_storm_dark_overlay = ColorRect.new()
	_storm_dark_overlay.position = Vector2.ZERO
	_storm_dark_overlay.size = Vector2(1280, 720)
	_storm_dark_overlay.color = Color(0.02, 0.05, 0.10, 0.0)
	_storm_dark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_storm_dark_overlay)

	_lightning_flash_overlay = ColorRect.new()
	_lightning_flash_overlay.position = Vector2.ZERO
	_lightning_flash_overlay.size = Vector2(1280, 720)
	_lightning_flash_overlay.color = Color(0.84, 0.93, 1.0, 0.0)
	_lightning_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lightning_flash_overlay)


func _update_storm(delta: float) -> void:
	if _flying:
		if _flight_time >= STORM_DELAY:
			_storm_intensity = clampf((_flight_time - STORM_DELAY) / STORM_RAMP_DURATION, 0.0, 1.0)
			if _storm_stage == 0 and _storm_intensity > 0.0:
				_storm_stage = 1
				_update_hud()
			elif _storm_stage == 1 and _storm_intensity >= 0.55:
				_storm_stage = 2
				_update_hud()
	elif _landing:
		_storm_intensity = move_toward(_storm_intensity, 0.35, 0.25 * delta)

	# Escurecimento progressivo do céu, horizonte, mar e ondas
	if is_instance_valid(_sky_rect):
		_sky_rect.color = DAY_SKY_COLOR.lerp(STORM_SKY_COLOR, _storm_intensity)
	if is_instance_valid(_horizon_rect):
		_horizon_rect.color = DAY_HORIZON_COLOR.lerp(STORM_HORIZON_COLOR, _storm_intensity)
	if is_instance_valid(_ocean_rect):
		_ocean_rect.color = DAY_OCEAN_COLOR.lerp(STORM_OCEAN_COLOR, _storm_intensity)
	if is_instance_valid(_waves_layer):
		var wave_col := DAY_WAVE_COLOR.lerp(STORM_WAVE_COLOR, _storm_intensity)
		for child in _waves_layer.get_children():
			(child as Polygon2D).color = wave_col
	if is_instance_valid(_storm_dark_overlay):
		_storm_dark_overlay.color.a = _storm_intensity * 0.32

	# Nuvens carregadas de tempestade entrando e escurecendo no topo
	if is_instance_valid(_storm_clouds_layer):
		_storm_clouds_layer.modulate.a = clampf(_storm_intensity * 1.15, 0.0, 0.94)
		var cloud_col := Color("#55687a").lerp(Color("#15202d"), _storm_intensity)
		var cloud_speed := FORWARD_SPEED * (0.28 + 0.28 * _storm_intensity)
		for child in _storm_clouds_layer.get_children():
			var c := child as Node2D
			c.position.x -= cloud_speed * delta
			if c.position.x < -120.0:
				c.position.x += 10.0 * 155.0
			for puff in c.get_children():
				(puff as Polygon2D).color = cloud_col

	# Chuva inclinada intensificando gradualmente
	_update_rain(delta)

	# Relâmpagos (clarões) e raios (descargas elétricas)
	_flash_alpha = move_toward(_flash_alpha, 0.0, delta * 2.8)
	if is_instance_valid(_lightning_flash_overlay):
		_lightning_flash_overlay.color.a = _flash_alpha

	_update_lightning_bolts(delta)

	if _flying and _storm_intensity > 0.04:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			if _storm_intensity < 0.25:
				# Início da tempestade: relâmpagos distantes e raios esporádicos
				_flash_alpha = maxf(_flash_alpha, randf_range(0.14, 0.28))
				if randf() < 0.45:
					_spawn_lightning_bolt(_storm_intensity)
			else:
				# Tempestade evoluindo: clarões mais fortes e raios visíveis
				_flash_alpha = maxf(_flash_alpha, clampf(randf_range(0.24, 0.48) * (0.55 + 0.55 * _storm_intensity), 0.18, 0.58))
				_spawn_lightning_bolt(_storm_intensity)
				if _storm_intensity >= 0.7 and randf() < 0.32:
					_spawn_lightning_bolt(_storm_intensity)
			var min_cd := lerpf(2.6, 0.55, _storm_intensity)
			var max_cd := lerpf(4.2, 1.35, _storm_intensity)
			_lightning_timer = randf_range(min_cd, max_cd)


func _update_rain(delta: float) -> void:
	if _rain_drops.is_empty():
		return
	var active_count := int(round(_storm_intensity * float(_rain_drops.size())))
	var base_vx := -(240.0 + 280.0 * _storm_intensity)
	var base_vy := 500.0 + 380.0 * _storm_intensity
	var drop_alpha := 0.18 + 0.44 * _storm_intensity

	for i in range(_rain_drops.size()):
		var entry: Dictionary = _rain_drops[i]
		var drop: Line2D = entry["node"]
		if not is_instance_valid(drop):
			continue
		var is_active := i < active_count
		drop.visible = is_active
		if not is_active:
			continue
		var mult := float(entry["speed_mult"])
		drop.position.x += base_vx * mult * delta
		drop.position.y += base_vy * mult * delta
		drop.default_color.a = drop_alpha
		if drop.position.x < -40.0:
			drop.position.x += _view_size.x + 80.0
		if drop.position.y > WATER_Y + 35.0:
			drop.position.y -= (WATER_Y - 80.0)
			drop.position.x = randf_range(0.0, _view_size.x + 60.0)


func _spawn_lightning_bolt(intensity: float) -> void:
	if not is_instance_valid(_lightning_layer):
		return
	var bolt_root := Node2D.new()
	_lightning_layer.add_child(bolt_root)

	var start_x := randf_range(140.0, 1180.0)
	var start_y := randf_range(118.0, 146.0)
	var end_y := lerpf(360.0, WATER_Y + 8.0, clampf(intensity * randf_range(0.8, 1.15), 0.25, 1.0))
	var segments := randi_range(8, 12)

	var pts := PackedVector2Array()
	var cur := Vector2(start_x, start_y)
	pts.append(cur)
	for s in range(1, segments + 1):
		var t := float(s) / float(segments)
		var jitter := randf_range(-28.0, 28.0) * (0.65 + 0.5 * intensity)
		cur = Vector2(clampf(cur.x + jitter, 40.0, 1240.0), lerpf(start_y, end_y, t))
		pts.append(cur)

	var glow := Line2D.new()
	glow.width = lerpf(5.0, 10.5, intensity)
	glow.default_color = Color(0.55, 0.80, 1.0, 0.45)
	glow.points = pts
	bolt_root.add_child(glow)

	var core := Line2D.new()
	core.width = lerpf(1.8, 3.6, intensity)
	core.default_color = Color(0.96, 0.99, 1.0, 0.96)
	core.points = pts
	bolt_root.add_child(core)

	# Ramificações do raio
	var branch_count := 1 if intensity < 0.55 else 2
	for b in range(branch_count):
		var idx := randi_range(2, maxi(2, pts.size() - 3))
		var b_cur: Vector2 = pts[idx]
		var b_pts := PackedVector2Array([b_cur])
		var dir_x := -1.0 if randf() < 0.5 else 1.0
		var b_steps := randi_range(2, 4)
		for k in range(b_steps):
			b_cur += Vector2(dir_x * randf_range(16.0, 34.0), randf_range(22.0, 42.0))
			b_pts.append(b_cur)

		var b_glow := Line2D.new()
		b_glow.width = glow.width * 0.55
		b_glow.default_color = Color(0.55, 0.80, 1.0, 0.36)
		b_glow.points = b_pts
		bolt_root.add_child(b_glow)

		var b_core := Line2D.new()
		b_core.width = core.width * 0.55
		b_core.default_color = Color(0.94, 0.98, 1.0, 0.88)
		b_core.points = b_pts
		bolt_root.add_child(b_core)

	_active_bolts.append({
		"node": bolt_root,
		"age": 0.0,
		"lifetime": randf_range(0.18, 0.34),
		"flicker_phase": randf_range(0.0, TAU)
	})


func _update_lightning_bolts(delta: float) -> void:
	var to_remove: Array[int] = []
	for i in range(_active_bolts.size()):
		var b: Dictionary = _active_bolts[i]
		b["age"] = float(b["age"]) + delta
		var age := float(b["age"])
		var life := float(b["lifetime"])
		var n: Node2D = b["node"]
		if age >= life or not is_instance_valid(n):
			to_remove.append(i)
			continue
		var fade := 1.0 - (age / life)
		var flicker := 0.65 + 0.35 * sin(age * 68.0 + float(b["flicker_phase"]))
		n.modulate.a = clampf(fade * flicker, 0.0, 1.0)

	for idx in range(to_remove.size() - 1, -1, -1):
		var rem_idx := to_remove[idx]
		if rem_idx < _active_bolts.size():
			var rem_node: Node2D = _active_bolts[rem_idx]["node"]
			if is_instance_valid(rem_node):
				rem_node.queue_free()
			_active_bolts.remove_at(rem_idx)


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

	const JAHU_RED := Color("#c92b1d")
	const JAHU_RED_DARK := Color("#991e14")
	const HULL_NAVY := Color("#1b2632")
	const STRUT_SILVER := Color("#b8c0c8")

	# Longarinas traseiras (twin-boom) ligando a asa à cauda
	var boom_top := Polygon2D.new()
	boom_top.color = JAHU_RED
	boom_top.polygon = PackedVector2Array([
		Vector2(-10, -10), Vector2(-78, -22), Vector2(-78, -19), Vector2(-10, -6)
	])
	_plane.add_child(boom_top)

	var boom_bot := Polygon2D.new()
	boom_bot.color = JAHU_RED_DARK
	boom_bot.polygon = PackedVector2Array([
		Vector2(-14, 2), Vector2(-78, -18), Vector2(-78, -15), Vector2(-14, 6)
	])
	_plane.add_child(boom_bot)

	# Estabilizador horizontal e lemes verticais característicos do S.55
	var tail_h := Polygon2D.new()
	tail_h.color = JAHU_RED_DARK
	tail_h.polygon = PackedVector2Array([
		Vector2(-88, -18), Vector2(-66, -18), Vector2(-68, -14), Vector2(-90, -14)
	])
	_plane.add_child(tail_h)

	var tail_fin := Polygon2D.new()
	tail_fin.color = JAHU_RED
	tail_fin.polygon = PackedVector2Array([
		Vector2(-86, -18), Vector2(-68, -18), Vector2(-70, -40), Vector2(-80, -42), Vector2(-86, -30)
	])
	_plane.add_child(tail_fin)

	# Casco duplo vermelho com fundo azul-marinho e faixa branca (jahu1.png)
	var hull := Polygon2D.new()
	hull.color = JAHU_RED
	hull.polygon = PackedVector2Array([
		Vector2(-32, 8), Vector2(46, 8), Vector2(56, 0),
		Vector2(48, -10), Vector2(18, -12), Vector2(-26, -6)
	])
	_plane.add_child(hull)

	var hull_bottom := Polygon2D.new()
	hull_bottom.color = HULL_NAVY
	hull_bottom.polygon = PackedVector2Array([
		Vector2(-30, 8), Vector2(46, 8), Vector2(40, 15), Vector2(-24, 15)
	])
	_plane.add_child(hull_bottom)

	var trim := Polygon2D.new()
	trim.color = Color("#f2eae0")
	trim.polygon = PackedVector2Array([
		Vector2(-28, 6), Vector2(47, 6), Vector2(46, 8), Vector2(-30, 8)
	])
	_plane.add_child(trim)

	# Asa central espessa vermelha
	var wing := Polygon2D.new()
	wing.color = JAHU_RED
	wing.polygon = PackedVector2Array([
		Vector2(-18, -8), Vector2(28, -8), Vector2(24, -17), Vector2(-14, -16)
	])
	_plane.add_child(wing)

	# Cabine aberta com os dois pilotos
	for px in [10.0, 18.0]:
		var helmet := Polygon2D.new()
		helmet.color = Color("#5a3e28")
		helmet.polygon = _circle_poly(3.5, 8)
		helmet.position = Vector2(px, -17)
		_plane.add_child(helmet)

	# Montantes em V sustentando o motor superior
	for x_pair in [[2.0, 6.0], [18.0, 14.0]]:
		var strut := Polygon2D.new()
		strut.color = STRUT_SILVER
		strut.polygon = PackedVector2Array([
			Vector2(x_pair[0] - 1.5, -16), Vector2(x_pair[0] + 1.5, -16),
			Vector2(x_pair[1] + 1.5, -34), Vector2(x_pair[1] - 1.5, -34)
		])
		_plane.add_child(strut)

	# Motor duplo em tandem acima da asa (prata com frente dourada)
	var engine := Polygon2D.new()
	engine.color = Color("#aeb6bf")
	engine.polygon = PackedVector2Array([
		Vector2(-12, -43), Vector2(26, -43), Vector2(26, -33), Vector2(-12, -33)
	])
	_plane.add_child(engine)

	var radiator := Polygon2D.new()
	radiator.color = Color("#d4ae6a")
	radiator.polygon = PackedVector2Array([
		Vector2(24, -43), Vector2(30, -41), Vector2(30, -35), Vector2(24, -33)
	])
	_plane.add_child(radiator)

	# Hélices dianteira e traseira
	_propeller_front = Polygon2D.new()
	_propeller_front.color = Color("#e8dcc2")
	_propeller_front.position = Vector2(31, -38)
	_propeller_front.polygon = PackedVector2Array([
		Vector2(-2, -16), Vector2(2, -16), Vector2(2, 16), Vector2(-2, 16)
	])
	_plane.add_child(_propeller_front)

	_propeller_rear = Polygon2D.new()
	_propeller_rear.color = Color("#e8dcc2")
	_propeller_rear.position = Vector2(-14, -38)
	_propeller_rear.polygon = PackedVector2Array([
		Vector2(-2, -15), Vector2(2, -15), Vector2(2, 15), Vector2(-2, 15)
	])
	_plane.add_child(_propeller_rear)

	if _is_night_leg():
		# Farol de navegação frontal aceso durante o voo noturno
		var headlight := Polygon2D.new()
		headlight.color = Color(1.0, 0.95, 0.70, 0.18)
		headlight.polygon = PackedVector2Array([
			Vector2(54, -2), Vector2(210, -46), Vector2(210, 36)
		])
		_plane.add_child(headlight)


func _emit_black_smoke(delta: float) -> void:
	_smoke_timer -= delta
	if _smoke_timer > 0.0:
		return
	_smoke_timer = 0.045

	var exhaust_local := Vector2(-14.0, -39.0)
	var exhaust_pos := _plane.position + exhaust_local.rotated(_plane.rotation)
	var puff := Polygon2D.new()
	var base_r := randf_range(7.0, 11.5)
	var shade := randf_range(0.05, 0.14)
	puff.color = Color(shade, shade, shade + 0.01, 0.88)
	puff.polygon = _circle_poly(base_r, 10)
	puff.position = exhaust_pos + Vector2(randf_range(-4.0, 2.0), randf_range(-3.0, 3.0))
	_smoke_layer.add_child(puff)

	_smoke_particles.append({
		"node": puff,
		"age": 0.0,
		"lifetime": randf_range(0.85, 1.25),
		"vx": -FORWARD_SPEED * randf_range(0.68, 0.88),
		"vy": randf_range(-28.0, -8.0)
	})


func _update_smoke(delta: float) -> void:
	var to_remove: Array[int] = []
	for i in range(_smoke_particles.size()):
		var p: Dictionary = _smoke_particles[i]
		p["age"] = float(p["age"]) + delta
		var age: float = p["age"]
		var life: float = p["lifetime"]
		var n: Polygon2D = p["node"]
		if age >= life or not is_instance_valid(n):
			to_remove.append(i)
			continue
		var t := age / life
		n.position.x += float(p["vx"]) * delta
		n.position.y += float(p["vy"]) * delta
		var s := lerpf(1.0, 2.7, t)
		n.scale = Vector2(s, s)
		n.modulate.a = 1.0 - t

	for idx in range(to_remove.size() - 1, -1, -1):
		var rem_idx := to_remove[idx]
		if rem_idx < _smoke_particles.size():
			var rem_node: Node2D = _smoke_particles[rem_idx]["node"]
			if is_instance_valid(rem_node):
				rem_node.queue_free()
			_smoke_particles.remove_at(rem_idx)


func _spawn_obstacle() -> void:
	var kind: String = OBSTACLE_TYPES[randi() % OBSTACLE_TYPES.size()]
	var node := Node2D.new()
	var y_pos := randf_range(MIN_ALT_Y + 12.0, MAX_ALT_Y - 12.0)
	node.position = Vector2(_view_size.x + 60.0, y_pos)

	var radius := 28.0
	var speed := FORWARD_SPEED

	match kind:
		"cloud":
			radius = 36.0
			speed = FORWARD_SPEED * 0.9
			for offset in [Vector2(-18, 4), Vector2(0, -10), Vector2(20, 4)]:
				var puff := Polygon2D.new()
				if _is_night_leg():
					puff.color = Color("#4a5c70")
				elif _is_storm_leg():
					puff.color = Color("#cad6dc").lerp(Color("#2e3c4c"), _storm_intensity)
				else:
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

	_top_panel = PanelContainer.new()
	_top_panel.anchor_right = 1.0
	_top_panel.offset_left = 14
	_top_panel.offset_right = -14
	_top_panel.offset_top = 10
	_top_panel.offset_bottom = 122
	_top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.08, 0.05, 0.88), Color("#d4ae6a")))
	ui.add_child(_top_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_top_panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vbox.add_child(row)

	var menu_btn := _make_button("← MENU", false, 36)
	menu_btn.custom_minimum_size = Vector2(104, 36)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu_btn)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color("#f7ebd2"))
	row.add_child(_status_label)

	_integrity_label = Label.new()
	_integrity_label.add_theme_font_size_override("font_size", 16)
	_integrity_label.add_theme_color_override("font_color", Color("#d4ae6a"))
	row.add_child(_integrity_label)

	_route_map = SideRouteMap.new()
	_route_map.custom_minimum_size = Vector2(0, 74)
	_route_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_route_map)
	_route_map.set_flight_progress(RouteState.current_leg, 0.0)

	# Controles touch (ancorados no canto inferior esquerdo com área de toque confortável para mobile)
	_touch_box = VBoxContainer.new()
	_touch_box.anchor_left = 0.0
	_touch_box.anchor_right = 0.0
	_touch_box.anchor_top = 1.0
	_touch_box.anchor_bottom = 1.0
	_touch_box.offset_left = 18
	_touch_box.offset_right = 166
	_touch_box.offset_top = -170
	_touch_box.offset_bottom = -18
	_touch_box.modulate.a = 0.88
	_touch_box.add_theme_constant_override("separation", 12)
	ui.add_child(_touch_box)

	var btn_up := _make_button("▲ SUBIR", false, 68)
	btn_up.custom_minimum_size = Vector2(144, 68)
	btn_up.button_down.connect(func() -> void: _touch_up = true)
	btn_up.button_up.connect(func() -> void: _touch_up = false)
	btn_up.mouse_exited.connect(func() -> void: _touch_up = false)
	_touch_box.add_child(btn_up)

	var btn_down := _make_button("▼ DESCER", false, 68)
	btn_down.custom_minimum_size = Vector2(144, 68)
	btn_down.button_down.connect(func() -> void: _touch_down = true)
	btn_down.button_up.connect(func() -> void: _touch_down = false)
	btn_down.mouse_exited.connect(func() -> void: _touch_down = false)
	_touch_box.add_child(btn_down)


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

	# Faixa inferior de pouso/conclusão com sucesso (sem sombreamento, mantendo o voo e mapa visíveis)
	_arrival_banner = PanelContainer.new()
	_arrival_banner.anchor_left = 0.0
	_arrival_banner.anchor_right = 1.0
	_arrival_banner.anchor_top = 1.0
	_arrival_banner.anchor_bottom = 1.0
	_arrival_banner.offset_left = 18
	_arrival_banner.offset_right = -18
	_arrival_banner.offset_top = -124
	_arrival_banner.offset_bottom = -14
	_arrival_banner.visible = false
	_arrival_banner.add_theme_stylebox_override("panel", _make_panel_style(Color("#efe0c1"), Color("#d4ae6a")))
	ui.add_child(_arrival_banner)

	var banner_hbox := HBoxContainer.new()
	banner_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_hbox.add_theme_constant_override("separation", 18)
	_arrival_banner.add_child(banner_hbox)

	var banner_text := VBoxContainer.new()
	banner_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_text.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_text.add_theme_constant_override("separation", 4)
	banner_hbox.add_child(banner_text)

	_arrival_title = Label.new()
	_arrival_title.add_theme_font_size_override("font_size", 20)
	_arrival_title.add_theme_color_override("font_color", Color("#1f571e"))
	banner_text.add_child(_arrival_title)

	_arrival_desc = Label.new()
	_arrival_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arrival_desc.add_theme_font_size_override("font_size", 14)
	_arrival_desc.add_theme_color_override("font_color", Color("#2c1d11"))
	banner_text.add_child(_arrival_desc)

	_arrival_action_btn = _make_button("CONTINUAR >>", true, 46)
	_arrival_action_btn.custom_minimum_size = Vector2(260, 46)
	_arrival_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrival_action_btn.pressed.connect(_on_continue_pressed)
	banner_hbox.add_child(_arrival_action_btn)

	var banner_menu := _make_button("MENU", false, 46)
	banner_menu.custom_minimum_size = Vector2(120, 46)
	banner_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	banner_hbox.add_child(banner_menu)


func _show_arrival_panel() -> void:
	_result_overlay.visible = false
	_arrival_banner.visible = true
	var dest := RouteState.get_destination()
	_arrival_title.text = "✓ POUSO EM %s!" % dest.to_upper()

	if RouteState.next_mission_scene != "":
		_arrival_desc.text = "O Jahu pousou com segurança em %s. Prepare-se para a próxima etapa da expedição!" % dest
		_arrival_action_btn.text = RouteState.next_mission_label if RouteState.next_mission_label != "" else "PRÓXIMA MISSÃO >>"
		_arrival_action_btn.visible = true
	elif RouteState.has_more_legs():
		var next_dest := RouteState.STOPS[RouteState.current_leg + 2]
		_arrival_desc.text = "Escala concluída em %s! Decole novamente rumo a %s." % [dest, next_dest]
		_arrival_action_btn.text = "DECOLAR PARA %s >>" % next_dest.to_upper()
		_arrival_action_btn.visible = true
	else:
		_arrival_title.text = "✓ CHEGADA TRIUNFAL EM SÃO PAULO!"
		_arrival_desc.text = "Parabéns! Você completou toda a travessia do Atlântico Sul a bordo do Jahu, de Gênova até São Paulo!"
		_arrival_action_btn.visible = false


func _show_crash_panel() -> void:
	_arrival_banner.visible = false
	_result_overlay.visible = true
	_result_title.text = "AERONAVE AVARIADA!"
	_result_title.add_theme_color_override("font_color", Color("#7e1f1a"))
	_result_desc.text = "O Jahu sofreu muitas colisões entre %s e %s.\nDesvie das nuvens, animais, balões e outras aeronaves tocando/arrastando na tela ou usando ▲/▼!" % [RouteState.get_origin(), RouteState.get_destination()]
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
	if _smoke_started:
		_status_label.text = "⚠ MOTOR SOLTANDO FUMAÇA PRETA! Mantenha o controle até Alicante!"
		_status_label.add_theme_color_override("font_color", Color("#ffd180"))
	elif _storm_stage >= 2:
		_status_label.text = "⚡ TEMPESTADE INTENSA! Enfrente os raios e relâmpagos até Santiago!"
		_status_label.add_theme_color_override("font_color", Color("#ffd180"))
	elif _storm_stage == 1:
		_status_label.text = "⛈ TEMPESTADE SE APROXIMANDO! Mantenha o controle até Santiago!"
		_status_label.add_theme_color_override("font_color", Color("#b3e5fc"))
	else:
		var ctrl_hint := "Arraste na tela ou use ▲/▼ para desviar" if RouteState.is_mobile() else "Use ↑/↓ ou arraste na tela para desviar"
		_status_label.text = "TRECHO: %s → %s  (%s)" % [RouteState.get_origin(), RouteState.get_destination(), ctrl_hint]
		_status_label.add_theme_color_override("font_color", Color("#f7ebd2"))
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
