extends Control

## Desenha a moldura Art Déco dourada, as asas do título JAHU e a rota tracejada no mapa do Atlântico.

const GOLD := Color("#d4ae6a")
const GOLD_DARK := Color("#7a5c2e")
const ROUTE_RED := Color("#b52b23")
const CREAM := Color("#f4e7cb")
const INK_DARK := Color("#2b1b10")

# Coordenadas normalizadas (base 1280x720) das etapas históricas da travessia de 1927.
const ROUTE_STOPS: Array[Dictionary] = [
	{"name": "GÊNOVA", "pos": Vector2(932, 126), "desc": "Partida original na Itália (outubro de 1926)."},
	{"name": "ALICANTE", "pos": Vector2(898, 166), "desc": "Escala na costa espanhola do Mediterrâneo."},
	{"name": "GIBRALTAR", "pos": Vector2(872, 200), "desc": "Saída do Mediterrâneo rumo ao Atlântico."},
	{"name": "LAS PALMAS", "pos": Vector2(842, 236), "desc": "Ilhas Canárias — preparação para o oceano aberto."},
	{"name": "CABO VERDE", "pos": Vector2(786, 304), "desc": "Praia / Porto Grande — última escala antes da travessia."},
	{"name": "SÃO PAULO", "pos": Vector2(820, 446), "desc": "Chegada triunfal ao Brasil em 1927."}
]

var highlighted_stop: int = 0


func _draw() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	_draw_frame(s)
	_draw_title_wings(s)
	_draw_route(s)


func _draw_frame(s: Vector2) -> void:
	var m := 10.0
	var rect := Rect2(m, m, s.x - m * 2.0, s.y - m * 2.0)
	draw_rect(rect, GOLD, false, 2.0)

	# Cantos Art Déco
	var c := 26.0
	var inner := 16.0
	var corners := [
		[Vector2(inner, inner), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(s.x - inner, inner), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(inner, s.y - inner), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(s.x - inner, s.y - inner), Vector2(-1, 0), Vector2(0, -1)]
	]
	for corner in corners:
		var p: Vector2 = corner[0]
		var dx: Vector2 = corner[1]
		var dy: Vector2 = corner[2]
		draw_line(p, p + dx * c, GOLD, 2.5)
		draw_line(p, p + dy * c, GOLD, 2.5)
		draw_line(p + (dx + dy) * 6.0, p + (dx + dy) * 6.0 + dx * (c * 0.55), GOLD_DARK, 1.5)
		draw_line(p + (dx + dy) * 6.0, p + (dx + dy) * 6.0 + dy * (c * 0.55), GOLD_DARK, 1.5)


func _draw_title_wings(s: Vector2) -> void:
	var cx := s.x * 0.5
	var y_mid := 60.0
	var spread := 148.0

	for side_val in [-1.0, 1.0]:
		var side: float = side_val
		for i in range(3):
			var y := y_mid - 14.0 + i * 13.0
			var len_x := 86.0 - i * 16.0
			var x0 := cx + side * spread
			var x1 := x0 + side * len_x
			draw_line(Vector2(x0, y), Vector2(x1, y - 4.0 + i * 2.0), GOLD, 5.0 - i * 0.8)


func _draw_route(s: Vector2) -> void:
	var scale_v := Vector2(s.x / 1280.0, s.y / 720.0)
	var pts: Array[Vector2] = []
	for stop in ROUTE_STOPS:
		pts.append(stop["pos"] * scale_v)

	# Linha tracejada conectando as paradas
	for i in range(pts.size() - 1):
		_draw_dashed_line(pts[i], pts[i + 1], ROUTE_RED, 2.5, 8.0, 6.0)

	var font := ThemeDB.fallback_font
	for i in range(pts.size()):
		var p := pts[i]
		var is_hl := (i == highlighted_stop)
		var r := 7.0 if is_hl else 5.5
		draw_circle(p, r + 2.5, CREAM)
		draw_circle(p, r, ROUTE_RED)
		draw_circle(p, 2.2, CREAM)

		var label_text: String = ROUTE_STOPS[i]["name"]
		var text_pos := p + Vector2(12.0, 4.0)
		draw_string(font, text_pos + Vector2(1.0, 1.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM)
		draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK_DARK)


func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var diff := to - from
	var length := diff.length()
	if length <= 0.01:
		return
	var dir := diff / length
	var dist := 0.0
	while dist < length:
		var end_dist := minf(dist + dash, length)
		draw_line(from + dir * dist, from + dir * end_dist, color, width, true)
		dist += dash + gap
