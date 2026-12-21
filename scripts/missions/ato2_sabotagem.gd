extends Control

## ATO 2 — Investigação de sabotagem.
## Minijogo de objetos escondidos na oficina + pistas em documentos + priorização de exame.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_MISSION_SCENE := "res://scenes/game/flight_2d.tscn"
const BASE_SIZE := Vector2(1280.0, 720.0)

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

const FUEL_CAN_PATH := "res://assets/art/oficina_tanque_combustivel.png"
const FILTER_SPRITE_PATH := "res://assets/art/oficina_filtro_combustivel.png"
const PIPES_SPRITE_PATH := "res://assets/art/oficina_tubulacoes_penduradas.png"
const CONNECTIONS_SPRITE_PATH := "res://assets/art/oficina_pontos_conexao.png"

# Coordenadas na resolução base 1280x720 alinhadas com assets/art/oficina_bg.jpg
const EVIDENCES: Array[Dictionary] = [
	{
		"id": "recipiente",
		"title": "Recipiente de combustível",
		"rect": Rect2(74, 430, 58, 82),
		"highlight_rect": Rect2(76, 434, 54, 74),
		"shadow_rect": Rect2(74, 496, 58, 16),
		"sprite_tex": FUEL_CAN_PATH,
		"sprite_tint": Color(0.78, 0.84, 0.90, 1.0),
		"highlight_tex": "",
		"hint": "O galão de combustível suspeito do último abastecimento está apoiado no chão à esquerda, bem próximo ao tambor de óleo."
	},
	{
		"id": "tubulacoes",
		"title": "Tubulações",
		"rect": Rect2(1184, 416, 64, 114),
		"highlight_rect": Rect2(1186, 418, 60, 110),
		"shadow_rect": Rect2(),
		"sprite_tex": PIPES_SPRITE_PATH,
		"sprite_tint": Color(0.88, 0.85, 0.80, 1.0),
		"highlight_tex": "",
		"hint": "As tubulações de cobre removidas do sistema de combustível estão penduradas na lateral direita da bancada, próximas ao latão de água."
	},
	{
		"id": "filtros",
		"title": "Filtros",
		"rect": Rect2(1084, 364, 56, 60),
		"highlight_rect": Rect2(1086, 366, 52, 56),
		"shadow_rect": Rect2(1086, 410, 50, 14),
		"sprite_tex": FILTER_SPRITE_PATH,
		"sprite_tint": Color(0.90, 0.87, 0.80, 1.0),
		"highlight_tex": "",
		"hint": "O filtro cilíndrico de latão com sinais de violação foi deixado sobre a bancada direita, bem próximo ao funil."
	},
	{
		"id": "conexoes",
		"title": "Pontos de conexão",
		"rect": Rect2(464, 374, 64, 50),
		"highlight_rect": Rect2(465, 376, 62, 46),
		"shadow_rect": Rect2(469, 412, 54, 12),
		"sprite_tex": CONNECTIONS_SPRITE_PATH,
		"sprite_tint": Color(0.88, 0.84, 0.76, 1.0),
		"highlight_tex": "",
		"hint": "Os pontos de conexão de latão removidos da linha de combustível estão sobre a bancada esquerda, bem ao lado do funil."
	},
	{
		"id": "ferramentas",
		"title": "Ferramentas de manutenção",
		"rect": Rect2(920, 482, 102, 46),
		"highlight_rect": Rect2(920, 482, 102, 46),
		"shadow_rect": Rect2(),
		"sprite_tex": "",
		"sprite_tint": Color.WHITE,
		"highlight_tex": "res://assets/art/ato2_highlight_ferramentas.png",
		"hint": "As ferramentas realmente usadas na manutenção ficaram apoiadas no lado direito da bandeja de madeira do cavalete do motor."
	}
]

const DISTRACTORS: Array[Dictionary] = [
	{"title": "Tambor de óleo", "rect": Rect2(0, 380, 56, 108), "msg": "Este é apenas um tambor de óleo antigo na baía ao lado. Consulte as Pistas em Documentos!"},
	{"title": "Latão de água", "rect": Rect2(1222, 498, 58, 108), "msg": "Latão de água da oficina — visualmente parecido, mas não faz parte do sistema de voo."},
	{"title": "Recipiente vazio", "rect": Rect2(630, 442, 54, 68), "msg": "Recipiente vazio sob a bancada — o galão suspeito do abastecimento está próximo ao tambor de óleo à esquerda."},
	{"title": "Mangueiras reservas", "rect": Rect2(972, 188, 66, 120), "msg": "Mangueiras de borracha reservas na prateleira; não são as tubulações de cobre do sistema de combustível."},
	{"title": "Mangueira reserva", "rect": Rect2(1168, 154, 72, 134), "msg": "Mangueira reserva pendurada na parede direita; procure as tubulações de cobre mais abaixo, próximas ao latão de água."},
	{"title": "Tubulação da parede", "rect": Rect2(930, 68, 305, 82), "msg": "Essa tubulação fixa na parede é da rede hidráulica da oficina, não do motor do Jahu."},
	{"title": "Válvula e manômetro", "rect": Rect2(855, 132, 95, 146), "msg": "Válvula e manômetro da parede da oficina — verifique os componentes do sistema de combustível."},
	{"title": "Funil", "rect": Rect2(1026, 372, 58, 56), "msg": "É apenas um funil comum sobre a bancada direita — observe o filtro de latão ao lado dele."},
	{"title": "Funil", "rect": Rect2(398, 372, 66, 52), "msg": "Apenas um funil comum sobre a bancada esquerda — observe os pontos de conexão de latão ao lado dele."},
	{"title": "Registro hidráulico", "rect": Rect2(538, 62, 68, 74), "msg": "Registro hidráulico da parede esquerda — não é o ponto de conexão do motor."},
	{"title": "Painel de chaves", "rect": Rect2(524, 244, 212, 128), "msg": "Essas chaves no painel da parede estão limpas e sem uso recente."},
	{"title": "Caixa de ferramentas", "rect": Rect2(252, 344, 96, 76), "msg": "Caixa de ferramentas fechada na bancada esquerda — sem sinais de uso recente."},
	{"title": "Caixa de ferramentas", "rect": Rect2(1152, 344, 106, 76), "msg": "Caixa de ferramentas na bancada direita — procure as ferramentas usadas junto ao motor."}
]

var _found_ids: Dictionary = {}
var _wrong_clicked: Dictionary = {}
var _checklist_labels: Dictionary = {}
var _hotspot_markers: Dictionary = {}
var _prop_sprites: Dictionary = {}
var _object_label_entries: Array[Dictionary] = []
var _evidence_label_entries: Dictionary = {}
var _distractor_label_entries: Dictionary = {}
var _mistakes: int = 0

var _play_layer: Control
var _atmosphere_layer: Control
var _labels_layer: Control
var _top_bar: PanelContainer
var _checklist_bar: PanelContainer
var _feedback_label: Label
var _count_label: Label

var _briefing_overlay: ColorRect
var _clues_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


class RedXMarker extends Control:
	func _draw() -> void:
		var side := clampf(minf(size.x, size.y) * 0.62, 26.0, 62.0)
		var half := side * 0.5
		var c := size * 0.5
		var p1 := c + Vector2(-half, -half)
		var p2 := c + Vector2(half, half)
		var p3 := c + Vector2(half, -half)
		var p4 := c + Vector2(-half, half)

		var outline := Color(0.2, 0.02, 0.02, 0.9)
		var red := Color("#ef2626")

		draw_line(p1, p2, outline, 10.0, true)
		draw_line(p3, p4, outline, 10.0, true)
		for p in [p1, p2, p3, p4]:
			draw_circle(p, 5.0, outline)

		draw_line(p1, p2, red, 5.5, true)
		draw_line(p3, p4, red, 5.5, true)
		for p in [p1, p2, p3, p4]:
			draw_circle(p, 2.75, red)


class GroundShadow extends Control:
	func _draw() -> void:
		var rx := size.x * 0.5
		var ry := size.y * 0.5
		var center := Vector2(rx, ry)
		var pts := PackedVector2Array()
		for i in range(28):
			var a := TAU * float(i) / 28.0
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, Color(0.04, 0.03, 0.02, 0.48))


class WorkshopAtmosphere extends Control:
	## Efeitos ambientais contínuos em loop na oficina: fumaça, vapor, óleo pingando,
	## brisa entrando pelas janelas, luzes piscando, faíscas elétricas e poeira iluminada.
	const LAMPS: Array[Dictionary] = [
		{"pos": Vector2(149.0, 219.0), "cone_w": 170.0, "cone_h": 270.0, "radius": 34.0, "phase": 0.4, "flicker_rate": 1.0},
		{"pos": Vector2(374.0, 108.0), "cone_w": 290.0, "cone_h": 410.0, "radius": 52.0, "phase": 2.1, "flicker_rate": 1.35},
		{"pos": Vector2(948.0, 92.0), "cone_w": 330.0, "cone_h": 440.0, "radius": 56.0, "phase": 4.3, "flicker_rate": 1.65}
	]

	const SMOKE_EMITTERS: Array[Dictionary] = [
		{"pos": Vector2(855.0, 326.0), "rate": 0.34, "kind": "smoke"}, # Motor radial (topo)
		{"pos": Vector2(812.0, 392.0), "rate": 0.46, "kind": "smoke"}, # Motor radial (cilindros)
		{"pos": Vector2(562.0, 106.0), "rate": 0.65, "kind": "steam"}, # Válvula da tubulação esquerda
		{"pos": Vector2(905.0, 250.0), "rate": 0.72, "kind": "steam"}  # Registro da tubulação direita
	]

	const OIL_DRIPS: Array[Dictionary] = [
		{"start": Vector2(812.0, 488.0), "end_y": 648.0, "interval": 1.85, "offset": 0.2, "puddle": true},
		{"start": Vector2(886.0, 466.0), "end_y": 534.0, "interval": 2.40, "offset": 1.1, "puddle": false},
		{"start": Vector2(928.0, 282.0), "end_y": 402.0, "interval": 3.10, "offset": 0.6, "puddle": false},
		{"start": Vector2(436.0, 434.0), "end_y": 566.0, "interval": 2.75, "offset": 1.7, "puddle": true}
	]

	var _time: float = 0.0
	var _smoke_timers: Array[float] = []
	var _smoke_particles: Array[Dictionary] = []
	var _drip_states: Array[Dictionary] = []
	var _ripples: Array[Dictionary] = []
	var _dust_motes: Array[Dictionary] = []
	var _wind_streaks: Array[Dictionary] = []
	var _sparks: Array[Dictionary] = []
	var _lamp_intensities: Array[float] = [1.0, 1.0, 1.0]
	var _flicker_cooldowns: Array[float] = [3.2, 1.8, 2.5]
	var _flicker_bursts: Array[float] = [0.0, 0.0, 0.0]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for e in SMOKE_EMITTERS:
			_smoke_timers.append(randf_range(0.0, float(e["rate"])))

		for d in OIL_DRIPS:
			_drip_states.append({
				"phase": "wait",
				"timer": float(d["offset"]),
				"y": float(d["start"].y),
				"vy": 0.0,
				"stretch": 1.0
			})

		for i in range(42):
			_dust_motes.append({
				"pos": Vector2(randf_range(35.0, 1245.0), randf_range(95.0, 620.0)),
				"vx": randf_range(6.0, 22.0),
				"vy": randf_range(-5.0, 5.0),
				"r": randf_range(1.1, 2.4),
				"phase": randf_range(0.0, TAU)
			})

		for i in range(6):
			_wind_streaks.append({
				"pos": Vector2(randf_range(20.0, 1180.0), randf_range(210.0, 650.0)),
				"len": randf_range(75.0, 145.0),
				"speed": randf_range(75.0, 130.0),
				"phase": randf_range(0.0, TAU),
				"alpha": randf_range(0.045, 0.095)
			})

	func _process(delta: float) -> void:
		_time += delta
		_update_lamps(delta)
		_update_smoke(delta)
		_update_oil_drips(delta)
		_update_ripples(delta)
		_update_dust_and_wind(delta)
		_update_sparks(delta)
		queue_redraw()

	func _update_lamps(delta: float) -> void:
		for i in range(LAMPS.size()):
			var lamp: Dictionary = LAMPS[i]
			var base_hum := 0.94 + 0.06 * sin(_time * 4.5 + float(lamp["phase"]))
			_flicker_cooldowns[i] -= delta
			if _flicker_cooldowns[i] <= 0.0:
				_flicker_bursts[i] = randf_range(0.22, 0.55)
				_flicker_cooldowns[i] = randf_range(2.4, 5.6) / float(lamp["flicker_rate"])
				# Pequenas faíscas elétricas ocasionais nas lâmpadas principais
				if i >= 1 and randf() < 0.65:
					_spawn_lamp_sparks(lamp["pos"])

			if _flicker_bursts[i] > 0.0:
				_flicker_bursts[i] = maxf(_flicker_bursts[i] - delta, 0.0)
				var jitter := sin(_time * 58.0 + float(i) * 9.0) * cos(_time * 37.0 + float(i) * 3.0)
				_lamp_intensities[i] = clampf(0.32 + 0.55 * absf(jitter), 0.18, 1.05)
			else:
				_lamp_intensities[i] = base_hum

	func _spawn_lamp_sparks(origin: Vector2) -> void:
		for _k in range(randi_range(3, 6)):
			_sparks.append({
				"pos": origin + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0)),
				"vx": randf_range(-55.0, 65.0),
				"vy": randf_range(15.0, 90.0),
				"age": 0.0,
				"life": randf_range(0.22, 0.45)
			})

	func _update_sparks(delta: float) -> void:
		for i in range(_sparks.size() - 1, -1, -1):
			var sp: Dictionary = _sparks[i]
			sp["age"] = float(sp["age"]) + delta
			if float(sp["age"]) >= float(sp["life"]):
				_sparks.remove_at(i)
				continue
			sp["vy"] = float(sp["vy"]) + 240.0 * delta
			sp["pos"] = (sp["pos"] as Vector2) + Vector2(float(sp["vx"]), float(sp["vy"])) * delta

	func _update_smoke(delta: float) -> void:
		for i in range(SMOKE_EMITTERS.size()):
			var em: Dictionary = SMOKE_EMITTERS[i]
			_smoke_timers[i] -= delta
			if _smoke_timers[i] <= 0.0:
				_smoke_timers[i] = float(em["rate"]) * randf_range(0.75, 1.35)
				var is_steam := String(em["kind"]) == "steam"
				_smoke_particles.append({
					"pos": (em["pos"] as Vector2) + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0)),
					"vx": randf_range(14.0, 32.0) if not is_steam else randf_range(20.0, 45.0),
					"vy": randf_range(-34.0, -18.0) if not is_steam else randf_range(-24.0, -10.0),
					"age": 0.0,
					"life": randf_range(2.2, 3.6) if not is_steam else randf_range(1.3, 2.2),
					"r0": randf_range(7.0, 12.0) if not is_steam else randf_range(5.0, 9.0),
					"r1": randf_range(34.0, 52.0) if not is_steam else randf_range(22.0, 34.0),
					"steam": is_steam,
					"wobble": randf_range(0.0, TAU)
				})

		for i in range(_smoke_particles.size() - 1, -1, -1):
			var p: Dictionary = _smoke_particles[i]
			p["age"] = float(p["age"]) + delta
			if float(p["age"]) >= float(p["life"]):
				_smoke_particles.remove_at(i)
				continue
			var pos: Vector2 = p["pos"]
			pos.x += (float(p["vx"]) + sin(_time * 2.1 + float(p["wobble"])) * 9.0) * delta
			pos.y += float(p["vy"]) * delta
			p["pos"] = pos

	func _update_oil_drips(delta: float) -> void:
		for i in range(OIL_DRIPS.size()):
			var cfg: Dictionary = OIL_DRIPS[i]
			var st: Dictionary = _drip_states[i]
			var start_p: Vector2 = cfg["start"]
			var end_y: float = float(cfg["end_y"])

			match String(st["phase"]):
				"wait":
					st["timer"] = float(st["timer"]) - delta
					if float(st["timer"]) <= 0.0:
						st["phase"] = "form"
						st["timer"] = 0.42
						st["y"] = start_p.y
						st["vy"] = 0.0
				"form":
					st["timer"] = float(st["timer"]) - delta
					if float(st["timer"]) <= 0.0:
						st["phase"] = "fall"
						st["vy"] = 35.0
				"fall":
					st["vy"] = float(st["vy"]) + 540.0 * delta
					st["y"] = float(st["y"]) + float(st["vy"]) * delta
					if float(st["y"]) >= end_y:
						_ripples.append({
							"pos": Vector2(start_p.x, end_y),
							"age": 0.0,
							"life": 0.65 if bool(cfg["puddle"]) else 0.38,
							"max_r": 18.0 if bool(cfg["puddle"]) else 9.0
						})
						st["phase"] = "wait"
						st["timer"] = float(cfg["interval"]) * randf_range(0.8, 1.25)

	func _update_ripples(delta: float) -> void:
		for i in range(_ripples.size() - 1, -1, -1):
			var rp: Dictionary = _ripples[i]
			rp["age"] = float(rp["age"]) + delta
			if float(rp["age"]) >= float(rp["life"]):
				_ripples.remove_at(i)

	func _update_dust_and_wind(delta: float) -> void:
		var gust := 1.0 + 0.45 * sin(_time * 1.15)
		for m in _dust_motes:
			var p: Vector2 = m["pos"]
			p.x += float(m["vx"]) * gust * delta
			p.y += (float(m["vy"]) + sin(_time * 1.8 + float(m["phase"])) * 7.0) * delta
			if p.x > 1270.0:
				p.x = 12.0
				p.y = randf_range(100.0, 620.0)
			if p.y < 92.0:
				p.y = 615.0
			elif p.y > 630.0:
				p.y = 98.0
			m["pos"] = p

		for w in _wind_streaks:
			var p: Vector2 = w["pos"]
			p.x += float(w["speed"]) * gust * delta
			p.y += sin(_time * 2.4 + float(w["phase"])) * 10.0 * delta
			if p.x > 1340.0:
				p.x = -float(w["len"]) - randf_range(10.0, 90.0)
				p.y = randf_range(210.0, 650.0)
			w["pos"] = p

	func _draw() -> void:
		# 1) Escurecimento sutil global quando as lâmpadas principais piscam
		var avg_lamp := (_lamp_intensities[1] + _lamp_intensities[2]) * 0.5
		if avg_lamp < 0.92:
			var dark_a := clampf((0.92 - avg_lamp) * 0.30, 0.0, 0.22)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04, dark_a), true)

		# 2) Cones de luz quente e halos pulsantes/piscantes nas 3 luminárias
		for i in range(LAMPS.size()):
			var lamp: Dictionary = LAMPS[i]
			var lp: Vector2 = lamp["pos"]
			var inten: float = _lamp_intensities[i]
			var cw: float = float(lamp["cone_w"])
			var ch: float = float(lamp["cone_h"])
			var rad: float = float(lamp["radius"])

			var cone := PackedVector2Array([
				lp + Vector2(-rad * 0.45, 4.0),
				lp + Vector2(rad * 0.45, 4.0),
				lp + Vector2(cw * 0.55, ch),
				lp + Vector2(-cw * 0.55, ch)
			])
			draw_colored_polygon(cone, Color(1.0, 0.86, 0.52, 0.075 * inten))
			draw_circle(lp, rad * 1.45, Color(1.0, 0.84, 0.46, 0.14 * inten))
			draw_circle(lp, rad * 0.65, Color(1.0, 0.93, 0.70, 0.26 * inten))
			draw_circle(lp, rad * 0.24, Color(1.0, 0.98, 0.88, 0.55 * inten))

		# 3) Correntes sutis de vento entrando pelas janelas do hangar à esquerda
		for w in _wind_streaks:
			var p: Vector2 = w["pos"]
			var seg_len: float = float(w["len"])
			var ph: float = float(w["phase"])
			var a: float = float(w["alpha"]) * (0.65 + 0.35 * sin(_time * 2.0 + ph))
			var pts := PackedVector2Array()
			for s in range(7):
				var t := float(s) / 6.0
				pts.append(Vector2(p.x + t * seg_len, p.y + sin(_time * 3.2 + ph + t * 4.0) * 5.0))
			draw_polyline(pts, Color(0.76, 0.88, 0.98, a), 1.6, true)

		# 4) Fumaça do motor e vapor das tubulações
		for p in _smoke_particles:
			var t := clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
			var r := lerpf(float(p["r0"]), float(p["r1"]), t)
			var fade := sin(t * PI)
			var is_steam := bool(p["steam"])
			var col := Color(0.84, 0.88, 0.92, 0.22 * fade) if is_steam else Color(0.55, 0.54, 0.52, 0.24 * fade)
			var pos: Vector2 = p["pos"]
			draw_circle(pos, r, col)
			draw_circle(pos + Vector2(r * 0.28, -r * 0.18), r * 0.72, Color(col.r, col.g, col.b, col.a * 0.65))

		# 5) Gotas de óleo escorrendo/pingando e ondulações na poça
		for i in range(OIL_DRIPS.size()):
			var cfg: Dictionary = OIL_DRIPS[i]
			var st: Dictionary = _drip_states[i]
			var sp: Vector2 = cfg["start"]
			var phase := String(st["phase"])
			if phase == "form":
				var grow := clampf(1.0 - float(st["timer"]) / 0.42, 0.15, 1.0)
				draw_circle(sp + Vector2(0.0, grow * 3.5), 2.8 * grow, Color(0.07, 0.05, 0.04, 0.92))
				draw_circle(sp + Vector2(-0.8, grow * 2.8), 0.9 * grow, Color(0.72, 0.66, 0.54, 0.65))
			elif phase == "fall":
				var dp := Vector2(sp.x, float(st["y"]))
				var stretch := clampf(float(st["vy"]) / 160.0, 1.0, 2.8)
				var drop_pts := PackedVector2Array([
					dp + Vector2(0.0, -5.5 * stretch),
					dp + Vector2(2.6, 0.5),
					dp + Vector2(0.0, 3.8),
					dp + Vector2(-2.6, 0.5)
				])
				draw_colored_polygon(drop_pts, Color(0.06, 0.05, 0.04, 0.94))
				draw_circle(dp + Vector2(-0.8, 0.6), 1.0, Color(0.82, 0.76, 0.62, 0.75))

		for rp in _ripples:
			var t := clampf(float(rp["age"]) / float(rp["life"]), 0.0, 1.0)
			var rx := lerpf(3.0, float(rp["max_r"]), t)
			var ry := rx * 0.34
			var a := (1.0 - t) * 0.55
			var center: Vector2 = rp["pos"]
			var pts := PackedVector2Array()
			for k in range(21):
				var ang := TAU * float(k) / 20.0
				pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			draw_polyline(pts, Color(0.72, 0.64, 0.48, a), 1.4, true)

		# 6) Partículas de poeira flutuando sob a luz
		for m in _dust_motes:
			var p: Vector2 = m["pos"]
			var tw := 0.45 + 0.55 * sin(_time * 2.6 + float(m["phase"]))
			draw_circle(p, float(m["r"]), Color(1.0, 0.93, 0.74, 0.28 * tw))

		# 7) Faíscas elétricas das lâmpadas piscando
		for sp in _sparks:
			var t := clampf(float(sp["age"]) / float(sp["life"]), 0.0, 1.0)
			var a := 1.0 - t
			var p: Vector2 = sp["pos"]
			var tail := p - Vector2(float(sp["vx"]), float(sp["vy"])) * 0.03
			draw_line(tail, p, Color(1.0, 0.92, 0.58, a), 1.8, true)
			draw_circle(p, 1.8, Color(1.0, 0.98, 0.85, a))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_workshop_background()
	_build_hotspots()
	_build_object_labels()
	_build_hud()
	_build_checklist_bar()
	_build_briefing_overlay()
	_build_clues_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")
	call_deferred("_layout_object_labels")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_object_labels_visible(false)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _clues_overlay and _clues_overlay.visible:
			_clues_overlay.visible = false
		else:
			get_tree().change_scene_to_file(MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _clues_overlay and _clues_overlay.visible:
		_clues_overlay.visible = false
		get_viewport().set_input_as_handled()


func _update_play_layer_transform() -> void:
	RouteState.fit_layer_to_viewport(_play_layer, size, BASE_SIZE)
	var safe := RouteState.get_safe_margins(get_viewport())
	var ml := float(safe["left"])
	var mr := float(safe["right"])
	var mt := float(safe["top"])
	var mb := float(safe["bottom"])
	if is_instance_valid(_top_bar):
		_top_bar.offset_left = 16.0 + ml
		_top_bar.offset_right = -16.0 - mr
		_top_bar.offset_top = 12.0 + mt
		_top_bar.offset_bottom = 86.0 + mt
	if is_instance_valid(_checklist_bar):
		_checklist_bar.offset_left = 16.0 + ml
		_checklist_bar.offset_right = -16.0 - mr
		_checklist_bar.offset_top = -62.0 - mb
		_checklist_bar.offset_bottom = -12.0 - mb
	if is_instance_valid(_result_banner):
		_result_banner.offset_left = 16.0 + ml
		_result_banner.offset_right = -16.0 - mr
		_result_banner.offset_top = -124.0 - mb
		_result_banner.offset_bottom = -12.0 - mb


func _load_texture_safe(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	return tex


func _build_workshop_background() -> void:
	var tex := _load_texture_safe("res://assets/art/oficina_bg.jpg")
	_play_layer = RouteState.build_fitted_backdrop(self, tex, BASE_SIZE, "PlayLayer", _make_cloth_wind_material())

	# Sprites posicionáveis na oficina (galão de combustível, filtro, pontos de conexão e tubulações penduradas)
	for ev in EVIDENCES:
		var sprite_path: String = ev["sprite_tex"]
		if sprite_path.is_empty():
			continue
		var ev_id: String = ev["id"]
		var hr: Rect2 = ev["highlight_rect"]
		var sr: Rect2 = ev["shadow_rect"]
		if sr.size.x > 0.0 and sr.size.y > 0.0:
			var shadow := GroundShadow.new()
			shadow.position = sr.position
			shadow.size = sr.size
			shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_play_layer.add_child(shadow)

		var spr := TextureRect.new()
		spr.position = hr.position
		spr.size = hr.size
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.modulate = ev["sprite_tint"]
		var spr_tex := _load_texture_safe(sprite_path)
		if spr_tex:
			spr.texture = spr_tex
		_play_layer.add_child(spr)
		_prop_sprites[ev_id] = spr

	_atmosphere_layer = WorkshopAtmosphere.new()
	_atmosphere_layer.size = BASE_SIZE
	_atmosphere_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_layer.add_child(_atmosphere_layer)


func _make_cloth_wind_material() -> ShaderMaterial:
	# Shader de ondulação localizada que anima o vento nos panos e mangueiras penduradas da oficina
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;

float cloth_mask(vec2 uv, vec2 center, vec2 half_sz) {
	vec2 d = (uv - center) / half_sz;
	float dist = length(d);
	float radial = 1.0 - smoothstep(0.45, 1.0, dist);
	// Mais movimento na ponta inferior pendurada, fixo na borda superior
	float hang = smoothstep(-0.75, 0.85, d.y);
	return radial * hang;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float gust = 0.65 + 0.35 * sin(t * 1.15);

	// 5 panos pendurados na oficina + 2 mangueiras penduradas na parede direita
	float m1 = cloth_mask(uv, vec2(0.066, 0.905), vec2(0.042, 0.055)); // Pano no caixote esquerdo
	float m2 = cloth_mask(uv, vec2(0.373, 0.618), vec2(0.032, 0.048)); // Pano na bancada esquerda
	float m3 = cloth_mask(uv, vec2(0.528, 0.320), vec2(0.034, 0.036)); // Pano na prateleira superior
	float m4 = cloth_mask(uv, vec2(0.722, 0.772), vec2(0.030, 0.038)); // Pano na bandeja do motor
	float m5 = cloth_mask(uv, vec2(0.886, 0.625), vec2(0.034, 0.048)); // Pano na bancada direita
	float m6 = cloth_mask(uv, vec2(0.785, 0.345), vec2(0.032, 0.080)) * 0.55; // Mangueira esquerda
	float m7 = cloth_mask(uv, vec2(0.940, 0.315), vec2(0.032, 0.085)) * 0.55; // Mangueira direita

	float mask = clamp(m1 + m2 + m3 + m4 + m5 + m6 + m7, 0.0, 1.0);
	if (mask > 0.001) {
		float wave_x = sin(t * 3.1 + uv.y * 38.0 + uv.x * 11.0) * 0.0038 * gust;
		float wave_y = cos(t * 2.4 + uv.x * 26.0) * 0.0014 * gust;
		uv += vec2(wave_x, wave_y) * mask;
	}

	COLOR = texture(TEXTURE, uv);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _build_hotspots() -> void:
	# Distratores visualmente semelhantes (marcam com 'X' vermelho ao clicar)
	for i in range(DISTRACTORS.size()):
		var d: Dictionary = DISTRACTORS[i]
		var r: Rect2 = d["rect"]
		var msg: String = d["msg"]

		var x_marker := RedXMarker.new()
		x_marker.position = r.position
		x_marker.size = r.size
		x_marker.pivot_offset = r.size * 0.5
		x_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		x_marker.visible = false
		_play_layer.add_child(x_marker)

		var btn := _make_hotspot_button(r)
		var idx := i
		btn.pressed.connect(func() -> void:
			_on_distractor_clicked(idx, x_marker, msg)
		)
		_play_layer.add_child(btn)

	# 5 Evidências reais (colorem o próprio objeto de verde ao clicar, sem quadrado)
	for ev in EVIDENCES:
		var ev_id: String = ev["id"]
		var ev_title: String = ev["title"]
		var r: Rect2 = ev["rect"]
		var hr: Rect2 = ev["highlight_rect"]
		var htex_path: String = ev["highlight_tex"]
		var has_prop_sprite: bool = _prop_sprites.has(ev_id)

		var marker := TextureRect.new()
		marker.position = hr.position
		marker.size = hr.size
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.visible = false
		if has_prop_sprite:
			var prop_spr: TextureRect = _prop_sprites[ev_id]
			marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			marker.texture = prop_spr.texture
			marker.modulate = Color(0.18, 1.0, 0.28, 0.72)
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			marker.material = mat
		else:
			marker.stretch_mode = TextureRect.STRETCH_SCALE
			var htex := _load_texture_safe(htex_path)
			if htex:
				marker.texture = htex
			marker.modulate = Color(1.0, 1.0, 1.0, 0.92)
		_play_layer.add_child(marker)
		_hotspot_markers[ev_id] = marker

		# Área de toque levemente ampliada para facilitar o toque em telas mobile
		var touch_r := r.grow(10.0)
		touch_r.position.x = clampf(touch_r.position.x, 0.0, BASE_SIZE.x - touch_r.size.x)
		touch_r.position.y = clampf(touch_r.position.y, 0.0, BASE_SIZE.y - touch_r.size.y)
		var btn := _make_hotspot_button(touch_r)
		btn.pressed.connect(func() -> void:
			_on_evidence_clicked(ev_id, ev_title)
		)
		_play_layer.add_child(btn)


func _build_object_labels() -> void:
	_labels_layer = Control.new()
	_labels_layer.size = BASE_SIZE
	_labels_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels_layer.visible = false
	_play_layer.add_child(_labels_layer)

	for i in range(DISTRACTORS.size()):
		var d: Dictionary = DISTRACTORS[i]
		var entry := _create_object_label_badge(d["title"], d["rect"])
		_object_label_entries.append(entry)
		_distractor_label_entries[i] = entry

	for ev in EVIDENCES:
		var entry := _create_object_label_badge(ev["title"], ev["rect"])
		_object_label_entries.append(entry)
		_evidence_label_entries[ev["id"]] = entry


func _create_object_label_badge(title_text: String, rect: Rect2) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_badge_style(Color(0.11, 0.07, 0.04, 0.92), COLOR_GOLD))

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", COLOR_CREAM)
	panel.add_child(lbl)

	_labels_layer.add_child(panel)
	return {"panel": panel, "label": lbl, "rect": rect, "title": title_text}


func _layout_object_labels() -> void:
	for entry in _object_label_entries:
		_position_object_label(entry)


func _position_object_label(entry: Dictionary) -> void:
	var panel: PanelContainer = entry["panel"]
	var r: Rect2 = entry["rect"]
	var min_sz := panel.get_combined_minimum_size()
	panel.size = min_sz
	var center := r.position + r.size * 0.5
	var pos := center - min_sz * 0.5
	pos.x = clampf(pos.x, 8.0, BASE_SIZE.x - min_sz.x - 8.0)
	pos.y = clampf(pos.y, 92.0, BASE_SIZE.y - min_sz.y - 68.0)
	panel.position = pos


func _set_object_labels_visible(show_labels: bool) -> void:
	if _labels_layer == null:
		return
	if show_labels:
		_layout_object_labels()
	_labels_layer.visible = show_labels


func _make_badge_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


func _on_distractor_clicked(idx: int, x_marker: Control, msg: String) -> void:
	if not _wrong_clicked.has(idx):
		_wrong_clicked[idx] = true
		_mistakes += 1
		x_marker.visible = true
		x_marker.scale = Vector2(0.4, 0.4)
		var tw := create_tween()
		tw.tween_property(x_marker, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _distractor_label_entries.has(idx):
			var entry: Dictionary = _distractor_label_entries[idx]
			var lbl: Label = entry["label"]
			var panel: PanelContainer = entry["panel"]
			lbl.text = "✗ " + entry["title"]
			lbl.add_theme_color_override("font_color", Color("#ffb3ad"))
			panel.add_theme_stylebox_override("panel", _make_badge_style(Color(0.22, 0.06, 0.05, 0.92), Color("#ef5350")))
			call_deferred("_position_object_label", entry)
	_feedback_label.text = "✗ %s" % msg
	_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))


func _make_hotspot_button(r: Rect2) -> Button:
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


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 16
	_top_bar.offset_right = -16
	_top_bar.offset_top = 12
	_top_bar.offset_bottom = 86
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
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
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 2 — INVESTIGAÇÃO DE SABOTAGEM (ENCONTRE AS EVIDÊNCIAS)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque nos 5 componentes do sistema de combustível na oficina."
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_count_label = Label.new()
	_count_label.text = "0 / 5"
	_count_label.add_theme_font_size_override("font_size", 22)
	_count_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_count_label)

	var reveal_btn := _make_button("MOSTRAR NOMES", false, 44)
	reveal_btn.custom_minimum_size = Vector2(175, 44)
	reveal_btn.toggle_mode = true
	reveal_btn.tooltip_text = "Toque para exibir ou ocultar os nomes dos objetos na oficina"
	reveal_btn.toggled.connect(func(pressed: bool) -> void:
		_set_object_labels_visible(pressed)
		reveal_btn.text = "OCULTAR NOMES" if pressed else "MOSTRAR NOMES"
	)
	hbox.add_child(reveal_btn)

	var clues_btn := _make_button("PISTAS EM DOCUMENTOS", true, 44)
	clues_btn.custom_minimum_size = Vector2(210, 44)
	clues_btn.pressed.connect(func() -> void: _clues_overlay.visible = true)
	hbox.add_child(clues_btn)


func _build_checklist_bar() -> void:
	_checklist_bar = PanelContainer.new()
	_checklist_bar.anchor_top = 1.0
	_checklist_bar.anchor_bottom = 1.0
	_checklist_bar.anchor_right = 1.0
	_checklist_bar.offset_left = 16
	_checklist_bar.offset_right = -16
	_checklist_bar.offset_top = -62
	_checklist_bar.offset_bottom = -12
	_checklist_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
	add_child(_checklist_bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	_checklist_bar.add_child(hbox)

	for ev in EVIDENCES:
		var lbl := Label.new()
		lbl.text = "○ " + ev["title"]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COLOR_CREAM)
		hbox.add_child(lbl)
		_checklist_labels[ev["id"]] = lbl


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
	h.text = "MISSÃO 2 — INVESTIGAÇÃO DE SABOTAGEM"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 28)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Durante a preparação do Jahu, surgiram suspeitas de sabotagem no sistema de combustível. Antes da decolagem, o mecânico Vasco Cinquini e João Ribeiro de Barros precisam inspecionar a oficina e identificar quais peças foram comprometidas."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR:\n1) Encontre na oficina os 5 componentes: Recipiente de combustível, Tubulações, Filtros, Pontos de conexão e Ferramentas de manutenção.\n2) Cuidado com objetos visualmente semelhantes! Use o botão 'PISTAS EM DOCUMENTOS' para confirmar cada peça."
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("INICIAR INVESTIGAÇÃO >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(300, 52)
	start_btn.pressed.connect(func() -> void: _briefing_overlay.visible = false)
	vbox.add_child(start_btn)


func _build_clues_overlay() -> void:
	_clues_overlay = ColorRect.new()
	_clues_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clues_overlay.color = Color(0.05, 0.04, 0.03, 0.82)
	_clues_overlay.visible = false
	add_child(_clues_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clues_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 480)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "DOCUMENTOS E PISTAS DA OFICINA"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 24)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var clues_box := VBoxContainer.new()
	clues_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clues_box.add_theme_constant_override("separation", 10)
	scroll.add_child(clues_box)

	for ev in EVIDENCES:
		var lbl := Label.new()
		lbl.text = "• %s: %s" % [ev["title"], ev["hint"]]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		clues_box.add_child(lbl)

	var close_btn := _make_button("FECHAR PISTAS", true, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(210, 48)
	close_btn.pressed.connect(func() -> void: _clues_overlay.visible = false)
	vbox.add_child(close_btn)


func _build_result_overlay() -> void:
	_result_banner = PanelContainer.new()
	_result_banner.anchor_left = 0.0
	_result_banner.anchor_right = 1.0
	_result_banner.anchor_top = 1.0
	_result_banner.anchor_bottom = 1.0
	_result_banner.offset_left = 16
	_result_banner.offset_right = -16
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
	title.text = "✓ SABOTAGEM CONTIDA!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("SEGUIR: PROCESSO DE LIBERAÇÃO >>", true, 46)
	next_btn.custom_minimum_size = Vector2(290, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/missions/mission3_alicante.tscn")
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _on_evidence_clicked(ev_id: String, ev_title: String) -> void:
	if _found_ids.has(ev_id):
		return

	_found_ids[ev_id] = true
	var marker: TextureRect = _hotspot_markers[ev_id]
	marker.visible = true
	if _prop_sprites.has(ev_id):
		var prop_spr: TextureRect = _prop_sprites[ev_id]
		prop_spr.modulate = Color(0.45, 1.25, 0.48, 1.0)

	var lbl: Label = _checklist_labels[ev_id]
	lbl.text = "✓ " + ev_title
	lbl.add_theme_color_override("font_color", Color("#74e379"))

	if _evidence_label_entries.has(ev_id):
		var entry: Dictionary = _evidence_label_entries[ev_id]
		var badge_lbl: Label = entry["label"]
		var panel: PanelContainer = entry["panel"]
		badge_lbl.text = "✓ " + entry["title"]
		badge_lbl.add_theme_color_override("font_color", Color("#74e379"))
		panel.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.20, 0.09, 0.92), Color("#74e379")))
		call_deferred("_position_object_label", entry)

	_count_label.text = "%d / %d" % [_found_ids.size(), EVIDENCES.size()]
	_feedback_label.text = "✓ Evidência encontrada: %s!" % ev_title
	_feedback_label.add_theme_color_override("font_color", Color("#74e379"))

	if _found_ids.size() >= EVIDENCES.size():
		_result_desc.text = "Excelente investigação! Você localizou todas as 5 evidências do sistema de combustível na oficina e evitou danos aos motores do Jahu. (Equívocos na busca: %d)" % _mistakes
		_result_banner.visible = true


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
