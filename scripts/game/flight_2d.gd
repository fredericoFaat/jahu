extends Node2D

## Cena 2D inicial da travessia do Jahu (placeholder jogável com retorno ao menu).

@onready var _plane: Node2D = $Plane
var _velocity := Vector2.ZERO
const SPEED := 260.0


func _ready() -> void:
	_build_visuals()


func _process(delta: float) -> void:
	var dir := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	).normalized()
	_velocity = _velocity.lerp(dir * SPEED, 6.0 * delta)
	if is_instance_valid(_plane):
		_plane.position += _velocity * delta
		_plane.position.x = clampf(_plane.position.x, 80.0, 1200.0)
		_plane.position.y = clampf(_plane.position.y, 80.0, 560.0)
		_plane.rotation = lerp_angle(_plane.rotation, dir.y * 0.18, 8.0 * delta)


func _build_visuals() -> void:
	# Fundo 2D: céu e oceano atlântico
	var sky := ColorRect.new()
	sky.color = Color("#1b4d5c")
	sky.size = Vector2(1280, 560)
	add_child(sky)

	var ocean := ColorRect.new()
	ocean.color = Color("#0f3140")
	ocean.position = Vector2(0, 560)
	ocean.size = Vector2(1280, 160)
	add_child(ocean)

	# Avião 2D simples (será substituído por sprite do Jahu)
	var plane := Node2D.new()
	plane.name = "Plane"
	plane.position = Vector2(260, 320)
	add_child(plane)
	_plane = plane

	var hull := Polygon2D.new()
	hull.color = Color("#e8dcc2")
	hull.polygon = PackedVector2Array([
		Vector2(-46, 6), Vector2(44, 6), Vector2(56, -2),
		Vector2(20, -10), Vector2(-38, -8)
	])
	plane.add_child(hull)

	var wing := Polygon2D.new()
	wing.color = Color("#c8b48a")
	wing.polygon = PackedVector2Array([
		Vector2(-18, -14), Vector2(22, -14), Vector2(14, -22), Vector2(-12, -22)
	])
	plane.add_child(wing)

	# HUD simples
	var ui := CanvasLayer.new()
	add_child(ui)

	var title := Label.new()
	title.text = "JAHU — TRAVESSIA 2D (Use as setas para voar)"
	title.position = Vector2(28, 22)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f2e4c8"))
	ui.add_child(title)

	var back_btn := Button.new()
	back_btn.text = "VOLTAR AO MENU"
	back_btn.position = Vector2(28, 60)
	back_btn.custom_minimum_size = Vector2(180, 40)
	back_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")
	)
	ui.add_child(back_btn)
