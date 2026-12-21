extends Control

## ATO 2 (Sequência) — Alicante: a detenção.
## Minijogo: Monte o processo de liberação tocando nos documentos sobre a mesa (detidosJahu.png) na ordem correta.
## Conforme os documentos corretos são selecionados, eles saem da mesa e são anexados ao processo.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://detidosJahu.png"
const CLEAN_DESK_TEXTURE_PATH := "res://mesaSemDocumentos.png"
const BASE_SIZE := Vector2(1280.0, 720.0)

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# 7 documentos na mesa (coordenadas na resolução base 1280x720 alinhadas com detidosJahu.png)
# step = 1..4 indica a etapa oficial; step = 0 indica documento irrelevante (distrator).
const DESK_DOCUMENTS: Array[Dictionary] = [
	{
		"id": "diplomatica",
		"step": 4,
		"title": "Telegrama Oficial",
		"rect": Rect2(134, 356, 236, 142),
		"cover_rect": Rect2(124, 348, 252, 152)
	},
	{
		"id": "pessoais",
		"step": 1,
		"title": "Passaportes e Brevês da Tripulação",
		"rect": Rect2(382, 326, 214, 174),
		"cover_rect": Rect2(376, 318, 224, 184)
	},
	{
		"id": "jornal",
		"step": 0,
		"title": "Recorte de Jornais",
		"rect": Rect2(600, 336, 268, 164)
	},
	{
		"id": "diario",
		"step": 3,
		"title": "Diário de Bordo",
		"rect": Rect2(882, 336, 212, 164),
		"cover_rect": Rect2(874, 326, 228, 176)
	},
	{
		"id": "plano_voo",
		"step": 3,
		"title": "Plano de Vôo e Autorizações de Escalas",
		"rect": Rect2(110, 498, 402, 174),
		"cover_rect": Rect2(102, 494, 418, 186)
	},
	{
		"id": "hospedagem",
		"step": 0,
		"title": "Fatura de Hospedagem",
		"rect": Rect2(524, 498, 274, 174)
	},
	{
		"id": "aeronave",
		"step": 2,
		"title": "Certificado de Matrícula da Aeronave",
		"rect": Rect2(798, 494, 338, 178),
		"cover_rect": Rect2(796, 488, 346, 192)
	}
]

const TOTAL_REQUIRED := 5


class CellAtmosphere extends Control:
	## Animação contínua em loop da cela de detenção em Alicante (detidosJahu.png):
	## - Piscar natural dos olhos e expressões faciais dos 5 tripulantes (com reação a acertos/erros)
	## - Piscar vintage da luminária de mesa (esquerda) e do lampião de parede (direita)
	## - Gotas d'água pingando continuamente do teto/grades da cela com respingos e poeira iluminada
	const CREW: Array[Dictionary] = [
		{
			"eye_l": Vector2(365.0, 136.0), "eye_r": Vector2(391.0, 136.0), "eye_sz": Vector2(14.0, 8.5),
			"brow_l": Vector2(364.0, 126.0), "brow_r": Vector2(391.0, 126.0),
			"mouth": Vector2(380.0, 165.0), "mouth_w": 18.0,
			"skin": Color("#c48857"), "lid_dark": Color("#5c351c")
		},
		{
			"eye_l": Vector2(490.0, 140.0), "eye_r": Vector2(514.0, 138.0), "eye_sz": Vector2(14.0, 8.5),
			"brow_l": Vector2(489.0, 130.0), "brow_r": Vector2(515.0, 128.0),
			"mouth": Vector2(502.0, 168.0), "mouth_w": 18.0,
			"skin": Color("#7c4f2d"), "lid_dark": Color("#351d0d")
		},
		{
			"eye_l": Vector2(643.0, 131.0), "eye_r": Vector2(673.0, 131.0), "eye_sz": Vector2(14.5, 8.5),
			"brow_l": Vector2(642.0, 120.0), "brow_r": Vector2(674.0, 120.0),
			"mouth": Vector2(657.0, 163.0), "mouth_w": 20.0,
			"skin": Color("#cb9161"), "lid_dark": Color("#633b20")
		},
		{
			"eye_l": Vector2(800.0, 133.0), "eye_r": Vector2(826.0, 129.0), "eye_sz": Vector2(14.0, 8.5),
			"brow_l": Vector2(799.0, 122.0), "brow_r": Vector2(826.0, 118.0),
			"mouth": Vector2(816.0, 161.0), "mouth_w": 19.0,
			"skin": Color("#ce9363"), "lid_dark": Color("#663d21")
		},
		{
			"eye_l": Vector2(940.0, 121.0), "eye_r": Vector2(965.0, 115.0), "eye_sz": Vector2(13.5, 8.0),
			"brow_l": Vector2(939.0, 110.0), "brow_r": Vector2(965.0, 105.0),
			"mouth": Vector2(956.0, 149.0), "mouth_w": 18.0,
			"skin": Color("#ca8f60"), "lid_dark": Color("#60391f")
		}
	]

	const WATER_DRIPS: Array[Dictionary] = [
		{"start": Vector2(186.0, 66.0), "end_y": 286.0, "interval": 1.9, "offset": 0.3},
		{"start": Vector2(438.0, 66.0), "end_y": 292.0, "interval": 2.6, "offset": 1.1},
		{"start": Vector2(748.0, 66.0), "end_y": 292.0, "interval": 2.2, "offset": 0.7},
		{"start": Vector2(1062.0, 66.0), "end_y": 290.0, "interval": 3.0, "offset": 1.8}
	]

	var _time: float = 0.0
	var _crew_states: Array[Dictionary] = []
	var _drip_states: Array[Dictionary] = []
	var _splashes: Array[Dictionary] = []
	var _dust_motes: Array[Dictionary] = []

	var _desk_lamp_intensity: float = 1.0
	var _desk_flicker_cd: float = 2.1
	var _desk_flicker_burst: float = 0.0

	var _lantern_intensity: float = 1.0
	var _lantern_flicker_cd: float = 1.4
	var _lantern_flicker_burst: float = 0.0

	var _mood_boost: float = 0.0 # >0 = alívio/esperança ao acertar; <0 = apreensão ao errar

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in CREW:
			_crew_states.append({
				"blink_cd": randf_range(1.2, 4.2),
				"blink_t": 0.0,
				"blink_dur": 0.16,
				"double_blink": false,
				"expr_cd": randf_range(1.8, 4.5),
				"expr_target": randf_range(-0.6, 0.6),
				"expr_val": 0.0,
				"sigh_t": 0.0
			})

		for d in WATER_DRIPS:
			_drip_states.append({
				"phase": "wait",
				"timer": float(d["offset"]),
				"y": float(d["start"].y),
				"vy": 0.0
			})

		for i in range(30):
			_dust_motes.append({
				"pos": Vector2(randf_range(30.0, 1250.0), randf_range(40.0, 390.0)),
				"vx": randf_range(-8.0, 12.0),
				"vy": randf_range(-4.0, 6.0),
				"r": randf_range(1.0, 2.2),
				"phase": randf_range(0.0, TAU)
			})

	func trigger_reaction(positive: bool) -> void:
		_mood_boost = 1.0 if positive else -1.0
		for st in _crew_states:
			st["expr_target"] = 0.9 if positive else -0.95
			st["sigh_t"] = 0.65
			if not positive:
				st["blink_cd"] = minf(float(st["blink_cd"]), randf_range(0.05, 0.22))

	func _process(delta: float) -> void:
		_time += delta
		_mood_boost = move_toward(_mood_boost, 0.0, delta * 0.85)
		_update_crew(delta)
		_update_lights(delta)
		_update_water_drips(delta)
		_update_dust(delta)
		queue_redraw()

	func _update_crew(delta: float) -> void:
		for i in range(_crew_states.size()):
			var st: Dictionary = _crew_states[i]
			# Piscar dos olhos
			if float(st["blink_t"]) > 0.0:
				st["blink_t"] = maxf(0.0, float(st["blink_t"]) - delta)
				if float(st["blink_t"]) <= 0.0 and bool(st["double_blink"]):
					st["double_blink"] = false
					st["blink_cd"] = 0.12
			else:
				st["blink_cd"] = float(st["blink_cd"]) - delta
				if float(st["blink_cd"]) <= 0.0:
					st["blink_dur"] = randf_range(0.14, 0.21)
					st["blink_t"] = float(st["blink_dur"])
					st["double_blink"] = randf() < 0.22
					st["blink_cd"] = randf_range(2.2, 5.2)

			# Expressões faciais (sobrancelhas / boca / suspiro)
			st["expr_cd"] = float(st["expr_cd"]) - delta
			if float(st["expr_cd"]) <= 0.0:
				st["expr_cd"] = randf_range(2.2, 4.8)
				st["expr_target"] = randf_range(-0.75, 0.75)
				if randf() < 0.45:
					st["sigh_t"] = randf_range(0.45, 0.85)
			st["expr_val"] = lerpf(float(st["expr_val"]), clampf(float(st["expr_target"]) + _mood_boost * 0.5, -1.0, 1.0), delta * 3.2)
			if float(st["sigh_t"]) > 0.0:
				st["sigh_t"] = maxf(0.0, float(st["sigh_t"]) - delta)

	func _update_lights(delta: float) -> void:
		# Luminária de mesa (esquerda)
		var desk_hum := 0.94 + 0.06 * sin(_time * 5.2)
		_desk_flicker_cd -= delta
		if _desk_flicker_cd <= 0.0:
			_desk_flicker_burst = randf_range(0.18, 0.52)
			_desk_flicker_cd = randf_range(2.2, 5.0)
		if _desk_flicker_burst > 0.0:
			_desk_flicker_burst = maxf(0.0, _desk_flicker_burst - delta)
			var j := absf(sin(_time * 56.0) * cos(_time * 33.0))
			_desk_lamp_intensity = clampf(0.28 + 0.72 * j, 0.22, 1.06)
		else:
			_desk_lamp_intensity = desk_hum

		# Lampião da parede (direita)
		var lant_hum := 0.90 + 0.10 * sin(_time * 7.4 + 1.3)
		_lantern_flicker_cd -= delta
		if _lantern_flicker_cd <= 0.0:
			_lantern_flicker_burst = randf_range(0.24, 0.60)
			_lantern_flicker_cd = randf_range(1.8, 4.4)
		if _lantern_flicker_burst > 0.0:
			_lantern_flicker_burst = maxf(0.0, _lantern_flicker_burst - delta)
			var j2 := absf(sin(_time * 47.0 + 2.0) * cos(_time * 29.0))
			_lantern_intensity = clampf(0.35 + 0.65 * j2, 0.28, 1.08)
		else:
			_lantern_intensity = lant_hum

	func _update_water_drips(delta: float) -> void:
		for i in range(WATER_DRIPS.size()):
			var cfg: Dictionary = WATER_DRIPS[i]
			var st: Dictionary = _drip_states[i]
			var sp: Vector2 = cfg["start"]
			var end_y := float(cfg["end_y"])

			match String(st["phase"]):
				"wait":
					st["timer"] = float(st["timer"]) - delta
					if float(st["timer"]) <= 0.0:
						st["phase"] = "form"
						st["timer"] = 0.45
						st["y"] = sp.y
						st["vy"] = 0.0
				"form":
					st["timer"] = float(st["timer"]) - delta
					if float(st["timer"]) <= 0.0:
						st["phase"] = "fall"
						st["vy"] = 45.0
				"fall":
					st["vy"] = float(st["vy"]) + 560.0 * delta
					st["y"] = float(st["y"]) + float(st["vy"]) * delta
					if float(st["y"]) >= end_y:
						_splashes.append({
							"pos": Vector2(sp.x, end_y),
							"age": 0.0,
							"life": 0.48,
							"max_r": 14.0
						})
						st["phase"] = "wait"
						st["timer"] = float(cfg["interval"]) * randf_range(0.75, 1.3)

		for i in range(_splashes.size() - 1, -1, -1):
			var sp_item: Dictionary = _splashes[i]
			sp_item["age"] = float(sp_item["age"]) + delta
			if float(sp_item["age"]) >= float(sp_item["life"]):
				_splashes.remove_at(i)

	func _update_dust(delta: float) -> void:
		for m in _dust_motes:
			var p: Vector2 = m["pos"]
			p.x += (float(m["vx"]) + sin(_time * 1.3 + float(m["phase"])) * 5.0) * delta
			p.y += (float(m["vy"]) + cos(_time * 1.7 + float(m["phase"])) * 4.0) * delta
			if p.x < 15.0:
				p.x = 1265.0
			elif p.x > 1265.0:
				p.x = 15.0
			if p.y < 30.0:
				p.y = 385.0
			elif p.y > 395.0:
				p.y = 35.0
			m["pos"] = p

	func _draw() -> void:
		# 1) Piscar dos olhos e expressões faciais dos 5 tripulantes
		for i in range(CREW.size()):
			var c: Dictionary = CREW[i]
			var st: Dictionary = _crew_states[i]
			var skin: Color = c["skin"]
			var lid_dark: Color = c["lid_dark"]
			var expr: float = float(st["expr_val"])

			# Piscar das pálpebras
			var blink_t := float(st["blink_t"])
			if blink_t > 0.0:
				var dur := maxf(float(st["blink_dur"]), 0.01)
				var u := 1.0 - (blink_t / dur) # 0..1
				var close_amt := sin(u * PI) # 0 -> 1 -> 0
				if close_amt > 0.06:
					var esz: Vector2 = c["eye_sz"]
					for eye_pos in [c["eye_l"], c["eye_r"]]:
						var ep: Vector2 = eye_pos
						var h := esz.y * close_amt
						var lid_rect := Rect2(ep.x - esz.x * 0.5, ep.y - esz.y * 0.52, esz.x, h)
						draw_rect(lid_rect, Color(skin.r, skin.g, skin.b, 0.94 * close_amt), true)
						# Linha dos cílios acompanhando a pálpebra
						var lash_y := ep.y - esz.y * 0.52 + h
						draw_line(
							Vector2(ep.x - esz.x * 0.48, lash_y),
							Vector2(ep.x + esz.x * 0.48, lash_y),
							Color(lid_dark.r, lid_dark.g, lid_dark.b, 0.90 * close_amt),
							1.8,
							true
						)

			# Expressão nas sobrancelhas (erguidas de esperança ou franzidas de apreensão)
			var brow_shift := -expr * 2.4
			var brow_tilt := expr * 1.4
			var bl: Vector2 = c["brow_l"] + Vector2(0.0, brow_shift)
			var br: Vector2 = c["brow_r"] + Vector2(0.0, brow_shift)
			var brow_alpha := clampf(absf(expr) * 0.55, 0.0, 0.52)
			if brow_alpha > 0.05:
				draw_line(bl + Vector2(-7.0, brow_tilt), bl + Vector2(7.0, -brow_tilt), Color(lid_dark.r, lid_dark.g, lid_dark.b, brow_alpha), 2.1, true)
				draw_line(br + Vector2(-7.0, -brow_tilt), br + Vector2(7.0, brow_tilt), Color(lid_dark.r, lid_dark.g, lid_dark.b, brow_alpha), 2.1, true)

			# Expressão na boca / suspiro sutil
			var mouth_p: Vector2 = c["mouth"]
			var mw: float = float(c["mouth_w"]) * 0.5
			var sigh := clampf(sin((float(st["sigh_t"]) / 0.7) * PI), 0.0, 1.0) if float(st["sigh_t"]) > 0.0 else 0.0
			if sigh > 0.08:
				var open_h := 2.6 * sigh
				draw_rect(Rect2(mouth_p.x - mw * 0.65, mouth_p.y - open_h * 0.5, mw * 1.3, open_h), Color(0.18, 0.09, 0.06, 0.62 * sigh), true)
			elif absf(expr) > 0.25:
				var curve := -expr * 1.8
				var m_pts := PackedVector2Array([
					mouth_p + Vector2(-mw * 0.85, curve),
					mouth_p + Vector2(0.0, -curve * 0.6),
					mouth_p + Vector2(mw * 0.85, curve)
				])
				draw_polyline(m_pts, Color(lid_dark.r, lid_dark.g, lid_dark.b, 0.42 * absf(expr)), 1.6, true)

		# 2) Gotas d'água pingando na cela e respingos
		for i in range(WATER_DRIPS.size()):
			var cfg: Dictionary = WATER_DRIPS[i]
			var st: Dictionary = _drip_states[i]
			var sp: Vector2 = cfg["start"]
			var phase_str := String(st["phase"])
			if phase_str == "form":
				var grow := clampf(1.0 - float(st["timer"]) / 0.45, 0.18, 1.0)
				draw_circle(sp + Vector2(0.0, grow * 4.0), 2.8 * grow, Color(0.72, 0.88, 0.98, 0.78))
				draw_circle(sp + Vector2(-0.7, grow * 3.2), 1.0 * grow, Color(0.96, 0.99, 1.0, 0.90))
			elif phase_str == "fall":
				var dp := Vector2(sp.x, float(st["y"]))
				var stretch := clampf(float(st["vy"]) / 150.0, 1.0, 3.2)
				var drop_pts := PackedVector2Array([
					dp + Vector2(0.0, -6.0 * stretch),
					dp + Vector2(2.4, 0.8),
					dp + Vector2(0.0, 4.0),
					dp + Vector2(-2.4, 0.8)
				])
				draw_colored_polygon(drop_pts, Color(0.74, 0.90, 1.0, 0.78))
				draw_circle(dp + Vector2(-0.6, 0.6), 1.0, Color(1.0, 1.0, 1.0, 0.92))

		for rp in _splashes:
			var t := clampf(float(rp["age"]) / float(rp["life"]), 0.0, 1.0)
			var rx := lerpf(2.5, float(rp["max_r"]), t)
			var ry := rx * 0.35
			var a := (1.0 - t) * 0.65
			var center: Vector2 = rp["pos"]
			var pts := PackedVector2Array()
			for k in range(17):
				var ang := TAU * float(k) / 16.0
				pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			draw_polyline(pts, Color(0.80, 0.93, 1.0, a), 1.4, true)
			# Mini respingos subindo
			for sdir in [-1.0, 1.0]:
				var sp_pos := center + Vector2(sdir * rx * 0.65, -sin(t * PI) * 8.0)
				draw_circle(sp_pos, 1.3 * (1.0 - t), Color(0.88, 0.96, 1.0, a))

		# 3) Poeira flutuando sob a luz da janela e dos lampiões
		for m in _dust_motes:
			var p: Vector2 = m["pos"]
			var tw := 0.45 + 0.55 * sin(_time * 2.5 + float(m["phase"]))
			draw_circle(p, float(m["r"]), Color(1.0, 0.92, 0.72, 0.24 * tw))

		# 4) Piscar das luzes: luminária de mesa (esquerda) + lampião de parede (direita)
		var avg_light := (_desk_lamp_intensity + _lantern_intensity) * 0.5
		if avg_light < 0.90:
			var dark_a := clampf((0.90 - avg_light) * 0.34, 0.0, 0.24)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04, dark_a), true)

		# Luminária de mesa à esquerda
		var desk_bulb := Vector2(66.0, 336.0)
		var desk_cone := PackedVector2Array([
			desk_bulb + Vector2(-28.0, 4.0),
			desk_bulb + Vector2(46.0, 0.0),
			desk_bulb + Vector2(215.0, 200.0),
			desk_bulb + Vector2(-60.0, 200.0)
		])
		draw_colored_polygon(desk_cone, Color(1.0, 0.85, 0.48, 0.09 * _desk_lamp_intensity))
		draw_circle(desk_bulb, 44.0, Color(1.0, 0.86, 0.50, 0.16 * _desk_lamp_intensity))
		draw_circle(desk_bulb, 18.0, Color(1.0, 0.95, 0.74, 0.34 * _desk_lamp_intensity))

		# Lampião da parede à direita
		var lantern := Vector2(1246.0, 108.0)
		draw_circle(lantern, 105.0, Color(1.0, 0.78, 0.36, 0.11 * _lantern_intensity))
		draw_circle(lantern, 52.0, Color(1.0, 0.86, 0.48, 0.20 * _lantern_intensity))
		draw_circle(lantern, 20.0, Color(1.0, 0.96, 0.78, 0.42 * _lantern_intensity))

var _current_step: int = 1
var _attached_count: int = 0
var _attached_ids: Dictionary = {}
var _errors: int = 0

var _bg_tex: Texture2D
var _clean_desk_tex: Texture2D
var _patch_feather_material: ShaderMaterial
var _play_layer: Control
var _covers_layer: Control
var _clean_desk_full_overlay: TextureRect
var _atmosphere_layer: CellAtmosphere
var _top_bar: PanelContainer
var _feedback_label: Label
var _progress_label: Label

var _briefing_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_and_desk()
	_build_document_hotspots()
	_build_hud()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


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
		_top_bar.offset_left = 4.0 + ml
		_top_bar.offset_right = -4.0 - mr
		_top_bar.offset_top = 2.0 + mt
		_top_bar.offset_bottom = 74.0 + mt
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


func _build_background_and_desk() -> void:
	_bg_tex = _load_texture_safe(BG_TEXTURE_PATH)
	_clean_desk_tex = _load_texture_safe(CLEAN_DESK_TEXTURE_PATH)
	_patch_feather_material = _make_patch_feather_material()
	_play_layer = RouteState.build_fitted_backdrop(self, _bg_tex, BASE_SIZE, "PlayLayer")

	# Camada onde os recortes de mesaSemDocumentos.png revelam a mesa limpa abaixo da atmosfera
	_covers_layer = Control.new()
	_covers_layer.size = BASE_SIZE
	_covers_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_layer.add_child(_covers_layer)

	if _clean_desk_tex:
		var desk_rect := Rect2(0.0, 310.0, BASE_SIZE.x, BASE_SIZE.y - 310.0)
		var desk_atlas := AtlasTexture.new()
		desk_atlas.atlas = _clean_desk_tex
		desk_atlas.region = _base_rect_to_tex_rect(desk_rect, _clean_desk_tex)
		_clean_desk_full_overlay = TextureRect.new()
		_clean_desk_full_overlay.position = desk_rect.position
		_clean_desk_full_overlay.size = desk_rect.size
		_clean_desk_full_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_clean_desk_full_overlay.stretch_mode = TextureRect.STRETCH_SCALE
		_clean_desk_full_overlay.texture = desk_atlas
		_clean_desk_full_overlay.material = _make_top_fade_material()
		_clean_desk_full_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clean_desk_full_overlay.visible = false
		_clean_desk_full_overlay.modulate.a = 0.0
		_covers_layer.add_child(_clean_desk_full_overlay)

	_atmosphere_layer = CellAtmosphere.new()
	_atmosphere_layer.size = BASE_SIZE
	_atmosphere_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_layer.add_child(_atmosphere_layer)


func _make_patch_feather_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float fx = smoothstep(0.0, 0.04, UV.x) * smoothstep(0.0, 0.04, 1.0 - UV.x);
	float fy = smoothstep(0.0, 0.04, UV.y) * smoothstep(0.0, 0.04, 1.0 - UV.y);
	col.a *= fx * fy;
	COLOR = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _make_top_fade_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	col.a *= smoothstep(0.0, 0.04, UV.y);
	COLOR = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _base_rect_to_tex_rect(r: Rect2, tex: Texture2D = null) -> Rect2:
	var ref_tex := tex if tex != null else _bg_tex
	if ref_tex == null:
		return r
	var tex_size := ref_tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return r
	var s := maxf(BASE_SIZE.x / tex_size.x, BASE_SIZE.y / tex_size.y)
	var draw_size := tex_size * s
	var offset := (BASE_SIZE - draw_size) * 0.5
	var pos := (r.position - offset) / s
	var sz := r.size / s
	pos.x = clampf(pos.x, 0.0, maxf(0.0, tex_size.x - 1.0))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, tex_size.y - 1.0))
	sz.x = clampf(sz.x, 1.0, tex_size.x - pos.x)
	sz.y = clampf(sz.y, 1.0, tex_size.y - pos.y)
	return Rect2(pos, sz)


func _build_document_hotspots() -> void:
	for doc in DESK_DOCUMENTS:
		var r: Rect2 = doc["rect"]
		var cover_rect: Rect2 = doc.get("cover_rect", r)
		var doc_id: String = doc["id"]
		var doc_step: int = doc["step"]
		var doc_title: String = doc["title"]

		# Recorte exato da mesa limpa (mesaSemDocumentos.png) revelado quando o documento sai da mesa
		var cover := TextureRect.new()
		cover.position = cover_rect.position
		cover.size = cover_rect.size
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode = TextureRect.STRETCH_SCALE
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.visible = false
		cover.modulate.a = 0.0
		if _clean_desk_tex:
			var cover_atlas := AtlasTexture.new()
			cover_atlas.atlas = _clean_desk_tex
			cover_atlas.region = _base_rect_to_tex_rect(cover_rect, _clean_desk_tex)
			cover.texture = cover_atlas
			cover.material = _patch_feather_material
		_covers_layer.add_child(cover)

		var overlay := Panel.new()
		overlay.position = r.position
		overlay.size = r.size
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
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
		badge_lbl.add_theme_font_size_override("font_size", 16)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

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

		btn.mouse_entered.connect(func() -> void:
			if not _attached_ids.has(doc_id):
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(1.0, 0.92, 0.68, 0.12), Color(0.92, 0.78, 0.45, 0.88), 3))
		)
		btn.mouse_exited.connect(func() -> void:
			if not _attached_ids.has(doc_id) and not badge.visible:
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)
		btn.pressed.connect(func() -> void:
			_on_document_clicked(doc_id, doc_step, doc_title, r, cover, overlay, badge, badge_lbl, btn)
		)
		_play_layer.add_child(btn)


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 4
	_top_bar.offset_right = -4
	_top_bar.offset_top = 2
	_top_bar.offset_bottom = 74
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.08, 0.05, 1.0), COLOR_GOLD))
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	_top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 42)
	back_btn.custom_minimum_size = Vector2(115, 42)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 2 (SEQUÊNCIA) — MONTE O PROCESSO DE LIBERAÇÃO"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque nos documentos espalhados sobre a mesa na ordem correta do processo."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Anexados: 0 / %d" % TOTAL_REQUIRED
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
	h.text = "MISSÃO 2 (PARTE 2) — PROCESSO DE LIBERAÇÃO"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Com a sabotagem contida, a tripulação do Jahu foi detida em Alicante pela burocracia portuária. Para liberar os aviadores e a aeronave, toque nos documentos sobre a mesa na sequência oficial correta para recolhê-los no processo."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "ORDEM DO PROCESSO:\n1. Identificar os documentos pessoais dos integrantes da tripulação.\n2. Localizar os documentos da aeronave.\n3. Encontrar os registros da viagem (Diário de Bordo e Plano de Vôo).\n4. Selecionar os documentos para a comunicação diplomática.\n\nA cada acerto, o documento sai da mesa. Toques fora da ordem ou em papéis irrelevantes serão rejeitados!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("ORGANIZAR DOCUMENTOS >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(300, 52)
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
	title.text = "✓ PROCESSO PROTOCOLADO!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("DECOLAR PARA GIBRALTAR >>", true, 46)
	next_btn.custom_minimum_size = Vector2(260, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(1, "res://scenes/missions/mission4_gibraltar.tscn", "INICIAR MISSÃO 4: GIBRALTAR >>")
		get_tree().change_scene_to_file(NEXT_MISSION_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _is_step_complete(step_num: int) -> bool:
	for doc in DESK_DOCUMENTS:
		if doc["step"] == step_num and not _attached_ids.has(doc["id"]):
			return false
	return true


func _on_document_clicked(
	doc_id: String,
	doc_step: int,
	doc_title: String,
	doc_rect: Rect2,
	cover: TextureRect,
	overlay: Panel,
	badge: PanelContainer,
	badge_lbl: Label,
	btn: Button
) -> void:
	if _attached_count >= TOTAL_REQUIRED:
		return
	if _attached_ids.has(doc_id):
		return

	if doc_step == _current_step:
		_attached_ids[doc_id] = true
		_attached_count += 1
		btn.disabled = true
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		badge.visible = false

		_animate_document_leaving_desk(doc_rect, cover)
		if is_instance_valid(_atmosphere_layer):
			_atmosphere_layer.trigger_reaction(true)

		_progress_label.text = "Anexados: %d / %d" % [_attached_count, TOTAL_REQUIRED]
		_feedback_label.text = "✓ %s recolhido da mesa e anexado ao processo!" % doc_title
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

		if _is_step_complete(_current_step):
			_current_step += 1

		if _attached_count >= TOTAL_REQUIRED:
			if is_instance_valid(_clean_desk_full_overlay):
				_clean_desk_full_overlay.visible = true
				_clean_desk_full_overlay.move_to_front()
				var desk_tw := create_tween()
				desk_tw.tween_property(_clean_desk_full_overlay, "modulate:a", 1.0, 0.35)
			_result_desc.text = "Você recolheu todos os documentos do processo de liberação na ordem correta! A tripulação e o Jahu estão liberados para seguir rumo a Gibraltar. (Rejeições: %d)" % _errors
			var done_tw := create_tween()
			done_tw.tween_interval(0.45)
			done_tw.tween_callback(func() -> void:
				if is_instance_valid(_result_banner):
					_result_banner.visible = true
			)
	else:
		_errors += 1
		if is_instance_valid(_atmosphere_layer):
			_atmosphere_layer.trigger_reaction(false)
		if doc_step == 0:
			_feedback_label.text = "✗ REJEITADO! %s não faz parte do processo oficial de liberação." % doc_title
		else:
			_feedback_label.text = "✗ REJEITADO! %s está fora da ordem correta do processo." % doc_title
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))

		overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.86, 0.16, 0.14, 0.26), Color("#ef5350"), 4))
		badge.add_theme_stylebox_override("panel", _make_panel_style(Color(0.28, 0.06, 0.05, 0.94), Color("#ef5350")))
		badge_lbl.text = "✗ REJEITADO!"
		badge_lbl.add_theme_color_override("font_color", Color("#ffb3ad"))
		badge.visible = true

		var tw := create_tween()
		tw.tween_interval(0.65)
		tw.tween_callback(func() -> void:
			if is_instance_valid(overlay) and not _attached_ids.has(doc_id):
				badge.visible = false
				overlay.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)


func _animate_document_leaving_desk(doc_rect: Rect2, cover: TextureRect) -> void:
	# 1) Revela o trecho correspondente da mesa limpa (mesaSemDocumentos.png) no local do documento
	cover.visible = true
	cover.modulate.a = 1.0

	# 2) Recorta o documento exato de detidosJahu.png e anima saindo da mesa rumo ao topo direito
	if _bg_tex == null:
		return
	var flying_doc := TextureRect.new()
	flying_doc.position = doc_rect.position
	flying_doc.size = doc_rect.size
	flying_doc.pivot_offset = doc_rect.size * 0.5
	flying_doc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flying_doc.stretch_mode = TextureRect.STRETCH_SCALE
	flying_doc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flying_doc.z_index = 25

	var doc_atlas := AtlasTexture.new()
	doc_atlas.atlas = _bg_tex
	doc_atlas.region = _base_rect_to_tex_rect(doc_rect)
	flying_doc.texture = doc_atlas
	_play_layer.add_child(flying_doc)

	# Borda verde rápida destacando o recolhimento
	var glow := Panel.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.20, 0.85, 0.35, 0.18), Color("#74e379"), 4))
	flying_doc.add_child(glow)

	var target_pos := Vector2(BASE_SIZE.x - doc_rect.size.x * 0.65 - 24.0, 20.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(flying_doc, "position", doc_rect.position + Vector2(0.0, -26.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(flying_doc, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain()
	tw.set_parallel(true)
	tw.tween_property(flying_doc, "position", target_pos, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(flying_doc, "scale", Vector2(0.28, 0.28), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(flying_doc, "rotation", -0.18, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(flying_doc, "modulate:a", 0.0, 0.38).set_delay(0.08)
	tw.chain()
	tw.tween_callback(func() -> void:
		if is_instance_valid(flying_doc):
			flying_doc.queue_free()
	)


func _make_highlight_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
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
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
