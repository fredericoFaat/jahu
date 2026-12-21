extends Control

const PROXIMA_CENA := "res://scenes/menu/main_menu.tscn"

@onready var video_player: VideoStreamPlayer = $AspectRatioContainer/VideoStreamPlayer
@onready var fade_rect: ColorRect = $FadeRect

var _transicionando: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	video_player.finished.connect(_ir_para_menu)

	# Fade-in suave a partir do preto
	fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, 0.4)

	if not video_player.is_playing():
		video_player.play()


func _input(event: InputEvent) -> void:
	if _transicionando:
		return

	var pular := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			pular = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pular = true
	elif event is InputEventScreenTouch and event.pressed:
		pular = true

	if pular:
		get_viewport().set_input_as_handled()
		_ir_para_menu()


func _ir_para_menu() -> void:
	if _transicionando:
		return
	_transicionando = true

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 0.4)
	await tween.finished

	video_player.stop()
	get_tree().change_scene_to_file(PROXIMA_CENA)
