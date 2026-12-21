extends Node

## Gerencia o progresso da rota do Jahu pelos 12 pontos históricos em visão lateral 2D.

const STOPS: Array[String] = [
	"Gênova",
	"Alicante",
	"Gibraltar",
	"Las Palmas",
	"Santiago",
	"Travessia",
	"Fernando de Noronha",
	"Natal",
	"Recife",
	"Salvador",
	"Santos",
	"São Paulo"
]

var current_leg: int = 0
var next_mission_scene: String = ""
var next_mission_label: String = ""
var played_leg_videos: Dictionary = {}


func setup_flight(leg_index: int, mission_after: String = "", mission_label: String = "") -> void:
	current_leg = clampi(leg_index, 0, STOPS.size() - 2)
	next_mission_scene = mission_after
	next_mission_label = mission_label
	played_leg_videos.erase(current_leg)


func has_played_leg_video(leg_index: int) -> bool:
	return bool(played_leg_videos.get(leg_index, false))


func mark_leg_video_played(leg_index: int) -> void:
	played_leg_videos[leg_index] = true


func get_origin() -> String:
	return STOPS[clampi(current_leg, 0, STOPS.size() - 2)]


func get_destination() -> String:
	return STOPS[clampi(current_leg + 1, 1, STOPS.size() - 1)]


func has_more_legs() -> bool:
	return current_leg + 1 < STOPS.size() - 1


func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


func get_safe_margins(viewport: Viewport) -> Dictionary:
	var margins := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if viewport == null or not is_mobile():
		return margins
	var screen_size := Vector2(DisplayServer.screen_get_size())
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return margins
	var screen_pos := Vector2(DisplayServer.screen_get_position())
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return margins
	var vp_size := viewport.get_visible_rect().size
	var scale_x := vp_size.x / screen_size.x
	var scale_y := vp_size.y / screen_size.y
	var rel_left := float(safe.position.x) - screen_pos.x
	var rel_top := float(safe.position.y) - screen_pos.y
	var rel_right := (screen_pos.x + screen_size.x) - float(safe.end.x)
	var rel_bottom := (screen_pos.y + screen_size.y) - float(safe.end.y)
	margins["left"] = clampf(rel_left * scale_x, 0.0, 96.0)
	margins["top"] = clampf(rel_top * scale_y, 0.0, 96.0)
	margins["right"] = clampf(rel_right * scale_x, 0.0, 96.0)
	margins["bottom"] = clampf(rel_bottom * scale_y, 0.0, 96.0)
	return margins


func fit_layer_to_viewport(layer: Control, viewport_size: Vector2, base_size: Vector2) -> void:
	if layer == null or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var s := minf(viewport_size.x / base_size.x, viewport_size.y / base_size.y)
	layer.size = base_size
	layer.scale = Vector2(s, s)
	layer.position = (viewport_size - base_size * s) * 0.5


func build_fitted_backdrop(parent: Control, tex: Texture2D, base_size: Vector2, layer_name: String = "PlayLayer", material_override: Material = null) -> Control:
	# Camada de preenchimento escurecida para eliminar faixas pretas em telas ultrawide/mobile
	var bg_fill := TextureRect.new()
	bg_fill.name = "BackdropFill"
	bg_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_fill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_fill.modulate = Color(0.28, 0.26, 0.24, 1.0)
	bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex:
		bg_fill.texture = tex
	parent.add_child(bg_fill)

	var layer := Control.new()
	layer.name = layer_name
	layer.size = base_size
	layer.clip_contents = true
	parent.add_child(layer)

	var bg_main := TextureRect.new()
	bg_main.name = "Background"
	bg_main.position = Vector2.ZERO
	bg_main.size = base_size
	bg_main.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_main.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex:
		bg_main.texture = tex
	if material_override:
		bg_main.material = material_override
	layer.add_child(bg_main)
	return layer
