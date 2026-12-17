extends Control
class_name BlueprintOverlay

## Desenha os contornos pontilhados amarelos e setas de fluxo do esquema mecânico (sistemaMecanico.png).

const DASH_YELLOW := Color("#f4c842")

var slot_rects: Array[Rect2] = []


func _draw() -> void:
	for r in slot_rects:
		_draw_dashed_rect(r, DASH_YELLOW, 3.0, 10.0, 6.0)

	# Setas amarelas conectando os encaixes em sequência
	for i in range(slot_rects.size() - 1):
		var a := slot_rects[i].get_center()
		var b := slot_rects[i + 1].get_center()
		var dir := (b - a).normalized()
		var p0 := a + dir * 72.0
		var p1 := b - dir * 72.0
		if p0.distance_to(p1) > 12.0:
			draw_line(p0, p1, DASH_YELLOW, 3.0, true)
			var perp := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([
				p1, p1 - dir * 12.0 + perp * 6.0, p1 - dir * 12.0 - perp * 6.0
			]), DASH_YELLOW)


func _draw_dashed_rect(r: Rect2, col: Color, w: float, dash: float, gap: float) -> void:
	var corners := [
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y)
	]
	for i in range(4):
		var p0: Vector2 = corners[i]
		var p1: Vector2 = corners[(i + 1) % 4]
		var diff := p1 - p0
		var length := diff.length()
		var dir := diff / length
		var dist := 0.0
		while dist < length:
			var end_d := minf(dist + dash, length)
			draw_line(p0 + dir * dist, p0 + dir * end_d, col, w, true)
			dist += dash + gap
