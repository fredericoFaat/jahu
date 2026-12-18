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
var _labels_layer: Control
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _clues_overlay and _clues_overlay.visible:
		_clues_overlay.visible = false
		get_viewport().set_input_as_handled()


func _update_play_layer_transform() -> void:
	if _play_layer == null:
		return
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var s := maxf(vp.x / BASE_SIZE.x, vp.y / BASE_SIZE.y)
	_play_layer.size = BASE_SIZE
	_play_layer.scale = Vector2(s, s)
	_play_layer.position = (vp - BASE_SIZE * s) * 0.5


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
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := _load_texture_safe("res://assets/art/oficina_bg.jpg")
	if tex:
		bg.texture = tex
	add_child(bg)

	_play_layer = Control.new()
	_play_layer.size = BASE_SIZE
	add_child(_play_layer)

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

		var btn := _make_hotspot_button(r)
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
	var top_bar := PanelContainer.new()
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 16
	top_bar.offset_right = -16
	top_bar.offset_top = 12
	top_bar.offset_bottom = 86
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	top_bar.add_child(hbox)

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
	reveal_btn.tooltip_text = "Mantenha pressionado para exibir os nomes de todos os objetos clicáveis"
	reveal_btn.button_down.connect(func() -> void: _set_object_labels_visible(true))
	reveal_btn.button_up.connect(func() -> void: _set_object_labels_visible(false))
	hbox.add_child(reveal_btn)

	var clues_btn := _make_button("PISTAS EM DOCUMENTOS", true, 44)
	clues_btn.custom_minimum_size = Vector2(210, 44)
	clues_btn.pressed.connect(func() -> void: _clues_overlay.visible = true)
	hbox.add_child(clues_btn)


func _build_checklist_bar() -> void:
	var bar := PanelContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = 16
	bar.offset_right = -16
	bar.offset_top = -62
	bar.offset_bottom = -12
	bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.92), COLOR_GOLD))
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	bar.add_child(hbox)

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

	for ev in EVIDENCES:
		var lbl := Label.new()
		lbl.text = "• %s: %s" % [ev["title"], ev["hint"]]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		vbox.add_child(lbl)

	var close_btn := _make_button("FECHAR PISTAS", true, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(200, 44)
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
