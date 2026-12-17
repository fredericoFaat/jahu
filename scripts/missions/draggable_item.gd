extends PanelContainer
class_name DraggableItem

## Card de objeto arrastável (compatível com mouse e toque mobile) para o minijogo do Ato 1.

signal drag_started(item: DraggableItem)
signal drag_ended(item: DraggableItem, global_drop_pos: Vector2)

var item_id: String = ""
var item_title: String = ""
var is_required: bool = false
var is_placed: bool = false
var can_drag: bool = false
var home_position: Vector2 = Vector2.ZERO

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _icon_rect: TextureRect
var _title_label: Label
var _badge_label: Label


func setup(data: Dictionary) -> void:
	item_id = data["id"]
	item_title = data["title"]
	is_required = data["required"]

	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_apply_style(Color("#efe0c1"), Color("#7a5c38"))

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2(104, 104)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = data.get("texture_res", null) as Texture2D
	if tex == null and data.has("texture"):
		tex = load(data["texture"]) as Texture2D
	if tex:
		_icon_rect.texture = tex
	vbox.add_child(_icon_rect)

	_title_label = Label.new()
	_title_label.text = item_title
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.add_theme_color_override("font_color", Color("#2c1d11"))
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_label)

	_badge_label = Label.new()
	_badge_label.text = ""
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override("font_size", 12)
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_badge_label)


func _gui_input(event: InputEvent) -> void:
	if not can_drag or is_placed:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_offset = global_position - mb.global_position
				z_index = 50
				scale = Vector2(1.06, 1.06)
				drag_started.emit(self)
				accept_event()
			elif _dragging:
				_finish_drag(mb.global_position)
				accept_event()

	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		global_position = mm.global_position + _drag_offset
		accept_event()


func _finish_drag(drop_pos: Vector2) -> void:
	_dragging = false
	z_index = 0
	scale = Vector2.ONE
	drag_ended.emit(self, drop_pos)


func mark_placed() -> void:
	is_placed = true
	can_drag = false
	_dragging = false
	z_index = 0
	scale = Vector2.ONE
	_apply_style(Color("#d9ecc7"), Color("#2f6f2e"))
	_badge_label.text = "✓ NO PLANEJAMENTO"
	_badge_label.add_theme_color_override("font_color", Color("#1f571e"))


func flash_rejected() -> void:
	_apply_style(Color("#f4c7c3"), Color("#9b2822"))
	_badge_label.text = "DESNECESSÁRIO!"
	_badge_label.add_theme_color_override("font_color", Color("#7e1f1a"))
	return_home()
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		if not is_placed:
			_apply_style(Color("#efe0c1"), Color("#7a5c38"))
			_badge_label.text = ""
	)


func return_home() -> void:
	var tw := create_tween()
	tw.tween_property(self, "position", home_position, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_style(bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)
