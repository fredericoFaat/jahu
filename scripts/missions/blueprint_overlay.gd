extends Control
class_name BlueprintOverlay

## Desenha as conexões e tubulações do esquema simplificado do conjunto mecânico em Gibraltar.

const LINE_COLOR := Color("#3b556e")
const FLOW_COLOR := Color("#d4ae6a")

# Centros relativos ao painel do esquema (x: 470..1256, y: 108..696 -> largura 786, altura 588)
const CONNECTIONS: Array = [
	[Vector2(150, 175), Vector2(390, 175)],
	[Vector2(390, 175), Vector2(630, 175)],
	[Vector2(630, 175), Vector2(630, 385)],
	[Vector2(630, 385), Vector2(390, 385)],
	[Vector2(390, 385), Vector2(150, 385)]
]


func _draw() -> void:
	var s := size
	if s.x <= 20.0 or s.y <= 20.0:
		return

	# Grade sutil de planta técnica
	var grid_col := Color(0.23, 0.33, 0.43, 0.14)
	var step := 36.0
	var x := step
	while x < s.x:
		draw_line(Vector2(x, 0), Vector2(x, s.y), grid_col, 1.0)
		x += step
	var y := step
	while y < s.y:
		draw_line(Vector2(0, y), Vector2(s.x, y), grid_col, 1.0)
		y += step

	# Tubulações conectando os encaixes do conjunto mecânico
	for conn in CONNECTIONS:
		var a: Vector2 = conn[0]
		var b: Vector2 = conn[1]
		draw_line(a, b, LINE_COLOR, 10.0, true)
		draw_line(a, b, FLOW_COLOR, 3.0, true)
