extends Control
class_name SideRouteMap

## Mapa 2D em visão lateral exibindo os 12 pontos da rota do Jahu e o progresso do voo atual.

const COLOR_GOLD := Color("#d4ae6a")
const COLOR_CREAM := Color("#f7ebd2")
const COLOR_RED := Color("#c9342b")
const COLOR_OCEAN := Color("#164152")
const COLOR_LAND := Color("#6a5638")

var current_leg: int = 0
var leg_progress: float = 0.0


func set_flight_progress(leg: int, progress: float) -> void:
	current_leg = leg
	leg_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x <= 20.0 or s.y <= 20.0:
		return

	var stops := RouteState.STOPS
	var count := stops.size()
	var margin_x := 46.0
	var span_x := s.x - margin_x * 2.0
	var line_y := 34.0

	# Linha do oceano em visão lateral
	draw_rect(Rect2(0.0, line_y + 6.0, s.x, s.y - (line_y + 6.0)), Color(0.08, 0.22, 0.29, 0.65))

	# Pontos de cada localidade
	var pts: Array[Vector2] = []
	for i in range(count):
		var t := float(i) / float(count - 1)
		var x := margin_x + t * span_x
		pts.append(Vector2(x, line_y))
		# Pequena silhueta de terra/porto sob cada parada (exceto na Travessia em alto-mar)
		if stops[i] != "Travessia":
			draw_circle(Vector2(x, line_y + 9.0), 8.0, COLOR_LAND)

	# Segmentos da rota
	for i in range(count - 1):
		var col := COLOR_GOLD if i < current_leg else (COLOR_RED if i == current_leg else Color(0.7, 0.65, 0.55, 0.45))
		var w := 3.0 if i <= current_leg else 1.8
		draw_line(pts[i], pts[i + 1], col, w, true)

	# Marcadores e nomes das 12 localidades
	var font := ThemeDB.fallback_font
	for i in range(count):
		var p := pts[i]
		var is_done := i <= current_leg
		var is_target := i == current_leg + 1
		var r := 6.0 if is_target else 4.5
		var fill := COLOR_RED if is_target else (COLOR_GOLD if is_done else Color("#7d7362"))
		draw_circle(p, r + 1.5, COLOR_CREAM)
		draw_circle(p, r, fill)

		var lbl_col := COLOR_GOLD if is_target else (COLOR_CREAM if is_done else Color(0.85, 0.8, 0.72, 0.75))
		var text_w := font.get_string_size(stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var text_y := 58.0 if (i % 2 == 0) else 71.0
		draw_string(font, Vector2(p.x - text_w * 0.5, text_y), stops[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lbl_col)

	# Posição atual do Jahu ao longo do trecho
	if current_leg < count - 1:
		var plane_pos := pts[current_leg].lerp(pts[current_leg + 1], leg_progress)
		plane_pos.y -= 10.0
		var tri := PackedVector2Array([
			plane_pos + Vector2(9, 0),
			plane_pos + Vector2(-6, -5),
			plane_pos + Vector2(-4, 0),
			plane_pos + Vector2(-6, 5)
		])
		draw_colored_polygon(tri, COLOR_CREAM)
