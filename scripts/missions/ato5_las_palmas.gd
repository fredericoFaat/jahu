extends Control

## MISSÃO 5 — Las Palmas: organização da equipe.
## Minijogo baseado em res://escolhaTripulação.jpeg:
## Selecione um personagem e associe-o a um dos 4 kits de equipamentos no píer.

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const NEXT_FLIGHT_SCENE := "res://scenes/game/flight_2d.tscn"
const BG_TEXTURE_PATH := "res://escolhaTripulação.jpeg"
const BG_CROP_RECT := Rect2(0, 258, 2496, 1404) # Recorte 16:9 alinhado à base da imagem 2496x1662
const BASE_SIZE := Vector2(1280.0, 720.0)

const COLOR_CRIMSON := Color("#7e1f1a")
const COLOR_CRIMSON_HOVER := Color("#9b2822")
const COLOR_PARCHMENT := Color("#efe0c1")
const COLOR_GOLD := Color("#d4ae6a")
const COLOR_INK := Color("#2c1d11")
const COLOR_CREAM := Color("#f7ebd2")

# 5 personagens no píer (base 1280x720 alinhada ao recorte 16:9 de escolhaTripulação.jpeg)
const CHARACTERS_DATA: Array[Dictionary] = [
	{"id": "cinquini", "name": "Vasco Cinquini", "rect": Rect2(232, 232, 160, 464)},
	{"id": "cunha", "name": "Ten Arthur Cunha", "rect": Rect2(470, 230, 144, 468)},
	{"id": "negrao", "name": "Cap João Negrão", "rect": Rect2(656, 224, 158, 474)},
	{"id": "barros", "name": "Cmt João Ribeiro de Barros", "rect": Rect2(842, 218, 156, 480)},
	{"id": "braga", "name": "Cap Newton Braga", "rect": Rect2(1032, 192, 162, 506)}
]

# 4 kits de equipamentos no píer e suas funções corretas
const KITS_DATA: Array[Dictionary] = [
	{
		"id": "navegador",
		"role": "Navegador",
		"label": "Kit de Navegação",
		"correct_crew": "braga",
		"rect": Rect2(374, 500, 122, 122)
	},
	{
		"id": "piloto",
		"role": "Piloto",
		"label": "Kit de Piloto",
		"correct_crew": "barros",
		"rect": Rect2(586, 504, 108, 124)
	},
	{
		"id": "copiloto",
		"role": "Copiloto",
		"label": "Kit de Copiloto",
		"correct_crew": "negrao",
		"rect": Rect2(786, 514, 96, 118)
	},
	{
		"id": "mecanico",
		"role": "Mecânico",
		"label": "Kit de Mecânico",
		"correct_crew": "cinquini",
		"rect": Rect2(964, 528, 114, 108)
	}
]

var _play_layer: Control
var _top_bar: PanelContainer
var _assoc_panel: PanelContainer
var _selected_char_id: String = ""
var _assignments: Dictionary = {} # kit_id -> char_id
var _char_to_kit: Dictionary = {} # char_id -> kit_id
var _attempts: int = 0
var _locked: bool = false
var _completed: bool = false

var _char_nodes: Dictionary = {}
var _kit_nodes: Dictionary = {}
var _assoc_cards: Dictionary = {} # kit_id -> {panel, role_lbl, name_lbl}

var _feedback_label: Label
var _progress_label: Label
var _briefing_overlay: ColorRect
var _result_banner: PanelContainer
var _result_desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_and_play_layer()
	_build_hotspots()
	_build_hud()
	_build_associations_panel()
	_build_briefing_overlay()
	_build_result_overlay()
	_briefing_overlay.visible = true
	resized.connect(_update_play_layer_transform)
	call_deferred("_update_play_layer_transform")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(MENU_SCENE)


func _update_play_layer_transform() -> void:
	RouteState.fit_layer_to_viewport(_play_layer, size, BASE_SIZE)
	var safe := RouteState.get_safe_margins(get_viewport())
	var ml := float(safe["left"])
	var mr := float(safe["right"])
	var mt := float(safe["top"])
	var mb := float(safe["bottom"])
	if is_instance_valid(_top_bar):
		_top_bar.offset_left = 14.0 + ml
		_top_bar.offset_right = -14.0 - mr
		_top_bar.offset_top = 8.0 + mt
		_top_bar.offset_bottom = 78.0 + mt
	if is_instance_valid(_assoc_panel):
		_assoc_panel.offset_left = 14.0 + ml
		_assoc_panel.offset_right = -14.0 - mr
		_assoc_panel.offset_top = 84.0 + mt
		_assoc_panel.offset_bottom = 160.0 + mt
	if is_instance_valid(_result_banner):
		_result_banner.offset_left = 18.0 + ml
		_result_banner.offset_right = -18.0 - mr
		_result_banner.offset_top = -124.0 - mb
		_result_banner.offset_bottom = -12.0 - mb


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	return tex


func _build_background_and_play_layer() -> void:
	var full_tex := _load_texture_safe(BG_TEXTURE_PATH)
	var cropped_tex: Texture2D = null
	if full_tex:
		var atlas := AtlasTexture.new()
		atlas.atlas = full_tex
		atlas.region = BG_CROP_RECT
		cropped_tex = atlas
	_play_layer = RouteState.build_fitted_backdrop(self, cropped_tex, BASE_SIZE, "PlayLayer")


func _build_hotspots() -> void:
	# 1) Hotspots dos 5 personagens
	for c in CHARACTERS_DATA:
		var cid: String = c["id"]
		var cname: String = c["name"]
		var r: Rect2 = c["rect"]

		var highlight := Panel.new()
		highlight.position = r.position
		highlight.size = r.size
		highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		_play_layer.add_child(highlight)

		var badge := PanelContainer.new()
		badge.position = Vector2(r.position.x + 8.0, r.position.y - 30.0)
		badge.custom_minimum_size = Vector2(r.size.x - 16.0, 26.0)
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_play_layer.add_child(badge)

		var badge_lbl := Label.new()
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 13)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

		var btn := _make_transparent_button(r)
		btn.tooltip_text = cname
		btn.mouse_entered.connect(func() -> void:
			if not _locked and not _completed and _selected_char_id != cid and not _char_to_kit.has(cid):
				highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(1.0, 0.94, 0.72, 0.12), Color(0.95, 0.84, 0.50, 0.85), 3))
		)
		btn.mouse_exited.connect(func() -> void:
			if _selected_char_id != cid and not _char_to_kit.has(cid):
				highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)
		btn.pressed.connect(func() -> void:
			_on_character_clicked(cid, cname)
		)
		_play_layer.add_child(btn)

		_char_nodes[cid] = {
			"name": cname,
			"highlight": highlight,
			"badge": badge,
			"badge_lbl": badge_lbl
		}

	# 2) Hotspots dos 4 kits de equipamentos (adicionados por cima para prioridade de clique)
	for k in KITS_DATA:
		var kid: String = k["id"]
		var role: String = k["role"]
		var klabel: String = k["label"]
		var r: Rect2 = k["rect"]

		var highlight := Panel.new()
		highlight.position = r.position
		highlight.size = r.size
		highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		_play_layer.add_child(highlight)

		var badge := PanelContainer.new()
		badge.position = Vector2(r.position.x - 4.0, r.position.y - 26.0)
		badge.custom_minimum_size = Vector2(r.size.x + 8.0, 24.0)
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_play_layer.add_child(badge)

		var badge_lbl := Label.new()
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 12)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_lbl)

		var btn := _make_transparent_button(r.grow(8.0))
		btn.tooltip_text = "%s (%s)" % [klabel, role]
		btn.mouse_entered.connect(func() -> void:
			if not _locked and not _completed and not _assignments.has(kid):
				highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(1.0, 0.92, 0.65, 0.18), Color("#ffe066"), 3))
		)
		btn.mouse_exited.connect(func() -> void:
			if not _assignments.has(kid):
				highlight.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
		)
		btn.pressed.connect(func() -> void:
			_on_kit_clicked(kid, role)
		)
		_play_layer.add_child(btn)

		_kit_nodes[kid] = {
			"role": role,
			"highlight": highlight,
			"badge": badge,
			"badge_lbl": badge_lbl
		}


func _build_hud() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 14
	_top_bar.offset_right = -14
	_top_bar.offset_top = 8
	_top_bar.offset_bottom = 78
	_top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.09, 0.06, 0.94), COLOR_GOLD))
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	_top_bar.add_child(hbox)

	var back_btn := _make_button("← MENU", false, 40)
	back_btn.custom_minimum_size = Vector2(110, 40)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	var title := Label.new()
	title.text = "MISSÃO 5 — LAS PALMAS: ORGANIZAÇÃO DA EQUIPE"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(title)

	_feedback_label = Label.new()
	_feedback_label.text = "Toque em um personagem no píer e depois toque no kit de equipamentos correspondente."
	_feedback_label.add_theme_font_size_override("font_size", 13)
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	title_box.add_child(_feedback_label)

	_progress_label = Label.new()
	_progress_label.text = "Associações: 0 / 4"
	_progress_label.add_theme_font_size_override("font_size", 18)
	_progress_label.add_theme_color_override("font_color", COLOR_GOLD)
	hbox.add_child(_progress_label)


func _build_associations_panel() -> void:
	# Painel de associações posicionado acima dos personagens
	_assoc_panel = PanelContainer.new()
	_assoc_panel.anchor_right = 1.0
	_assoc_panel.offset_left = 14
	_assoc_panel.offset_right = -14
	_assoc_panel.offset_top = 84
	_assoc_panel.offset_bottom = 160
	_assoc_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.05, 0.86), Color("#b58f52")))
	add_child(_assoc_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_assoc_panel.add_child(row)

	for k in KITS_DATA:
		var kid: String = k["id"]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_badge_style(Color(0.18, 0.13, 0.09, 0.92), Color("#7a5c38")))
		row.add_child(card)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)

		var role_lbl := Label.new()
		role_lbl.text = k["role"].to_upper()
		role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		role_lbl.add_theme_font_size_override("font_size", 12)
		role_lbl.add_theme_color_override("font_color", COLOR_GOLD)
		vbox.add_child(role_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "(aguardando associação)"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.72, 0.78))
		vbox.add_child(name_lbl)

		_assoc_cards[kid] = {
			"panel": card,
			"role_lbl": role_lbl,
			"name_lbl": name_lbl
		}


func _build_briefing_overlay() -> void:
	_briefing_overlay = ColorRect.new()
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.color = Color(0.05, 0.04, 0.03, 0.86)
	add_child(_briefing_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 430)
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PARCHMENT, COLOR_GOLD))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var h := Label.new()
	h.text = "MISSÃO 5 — LAS PALMAS: ORGANIZAÇÃO DA EQUIPE"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(h)

	var story := Label.new()
	story.text = "Em Las Palmas (Ilhas Canárias), antes do grande salto oceânico rumo a Cabo Verde, a tripulação do Jahu se reúne no píer com os 4 kits de equipamentos da travessia. Apenas os 4 tripulantes da etapa atlântica seguirão a bordo — cada um em sua função histórica."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 16)
	story.add_theme_color_override("font_color", COLOR_INK)
	vbox.add_child(story)

	var rules := PanelContainer.new()
	rules.add_theme_stylebox_override("panel", _make_panel_style(Color("#e4cfa6"), Color("#9a7846")))
	vbox.add_child(rules)

	var rules_lbl := Label.new()
	rules_lbl.text = "COMO JOGAR:\n1) Clique em um dos personagens no píer para destacá-lo.\n2) Em seguida, clique em um dos 4 kits de equipamentos no chão para associar a função ao tripulante.\n3) Ao completar as 4 associações, se todas corresponderem aos papéis históricos (Piloto, Copiloto, Navegador e Mecânico), a equipe estará pronta para decolar; caso contrário, o desafio será reiniciado!"
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 15)
	rules_lbl.add_theme_color_override("font_color", COLOR_INK)
	rules.add_child(rules_lbl)

	var start_btn := _make_button("ORGANIZAR EQUIPE >>", true, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.custom_minimum_size = Vector2(280, 52)
	start_btn.pressed.connect(func() -> void: _briefing_overlay.visible = false)
	vbox.add_child(start_btn)


func _build_result_overlay() -> void:
	_result_banner = PanelContainer.new()
	_result_banner.anchor_left = 0.0
	_result_banner.anchor_right = 1.0
	_result_banner.anchor_top = 1.0
	_result_banner.anchor_bottom = 1.0
	_result_banner.offset_left = 18
	_result_banner.offset_right = -18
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
	title.text = "✓ EQUIPE PRONTA PARA DECOLAR!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1f571e"))
	text_box.add_child(title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_size_override("font_size", 14)
	_result_desc.add_theme_color_override("font_color", COLOR_INK)
	text_box.add_child(_result_desc)

	var next_btn := _make_button("DECOLAR PARA SANTIAGO >>", true, 46)
	next_btn.custom_minimum_size = Vector2(260, 46)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func() -> void:
		RouteState.setup_flight(3, "res://scenes/missions/mission6_santiago.tscn", "INICIAR ATO 6: SANTIAGO >>")
		get_tree().change_scene_to_file(NEXT_FLIGHT_SCENE)
	)
	hbox.add_child(next_btn)

	var menu_btn := _make_button("MENU", false, 46)
	menu_btn.custom_minimum_size = Vector2(120, 46)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	hbox.add_child(menu_btn)


func _on_character_clicked(cid: String, cname: String) -> void:
	if _locked or _completed:
		return
	if _char_to_kit.has(cid):
		_feedback_label.text = "%s já está associado a um kit. Escolha outro personagem ou complete os kits restantes." % cname
		_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)
		return

	_selected_char_id = cid
	_refresh_visuals()
	_feedback_label.text = "Selecionado: %s — agora clique em um dos kits de equipamentos no píer." % cname
	_feedback_label.add_theme_color_override("font_color", Color("#ffe066"))


func _on_kit_clicked(kid: String, role: String) -> void:
	if _locked or _completed:
		return
	if _assignments.has(kid):
		_feedback_label.text = "O kit de %s já foi associado. Escolha outro kit disponível." % role
		_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)
		return
	if _selected_char_id.is_empty():
		_feedback_label.text = "Selecione primeiro um personagem no píer antes de clicar no kit de equipamentos!"
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))
		return

	var cid := _selected_char_id
	var cname: String = _char_nodes[cid]["name"]
	_assignments[kid] = cid
	_char_to_kit[cid] = kid
	_selected_char_id = ""

	_refresh_visuals()
	_progress_label.text = "Associações: %d / %d" % [_assignments.size(), KITS_DATA.size()]
	_feedback_label.text = "Associado: %s → %s" % [cname, role]
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)

	if _assignments.size() >= KITS_DATA.size():
		_evaluate_assignments()


func _refresh_visuals() -> void:
	for c in CHARACTERS_DATA:
		var cid: String = c["id"]
		var entry: Dictionary = _char_nodes[cid]
		var hl: Panel = entry["highlight"]
		var badge: PanelContainer = entry["badge"]
		var badge_lbl: Label = entry["badge_lbl"]

		if _char_to_kit.has(cid):
			var kid: String = _char_to_kit[cid]
			var role: String = _kit_nodes[kid]["role"]
			hl.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.18, 0.72, 0.85, 0.14), Color("#66d9ef"), 3))
			badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.22, 0.28, 0.94), Color("#66d9ef")))
			badge_lbl.text = role.to_upper()
			badge_lbl.add_theme_color_override("font_color", Color("#d8f8ff"))
			badge.visible = true
		elif cid == _selected_char_id:
			hl.add_theme_stylebox_override("panel", _make_highlight_style(Color(1.0, 0.90, 0.42, 0.20), Color("#ffe066"), 4))
			badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.24, 0.17, 0.04, 0.95), Color("#ffe066")))
			badge_lbl.text = "SELECIONADO"
			badge_lbl.add_theme_color_override("font_color", Color("#fff3b0"))
			badge.visible = true
		else:
			hl.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
			badge.visible = false

	for k in KITS_DATA:
		var kid: String = k["id"]
		var entry: Dictionary = _kit_nodes[kid]
		var hl: Panel = entry["highlight"]
		var badge: PanelContainer = entry["badge"]
		var badge_lbl: Label = entry["badge_lbl"]
		var card_entry: Dictionary = _assoc_cards[kid]
		var card_panel: PanelContainer = card_entry["panel"]
		var name_lbl: Label = card_entry["name_lbl"]

		if _assignments.has(kid):
			var cid: String = _assignments[kid]
			var cname: String = _char_nodes[cid]["name"]
			hl.add_theme_stylebox_override("panel", _make_highlight_style(Color(0.18, 0.72, 0.85, 0.20), Color("#66d9ef"), 3))
			badge.add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.22, 0.28, 0.94), Color("#66d9ef")))
			badge_lbl.text = k["role"]
			badge_lbl.add_theme_color_override("font_color", Color("#d8f8ff"))
			badge.visible = true

			card_panel.add_theme_stylebox_override("panel", _make_badge_style(Color(0.10, 0.22, 0.28, 0.95), Color("#66d9ef")))
			name_lbl.text = cname
			name_lbl.add_theme_color_override("font_color", Color("#ffffff"))
		else:
			hl.add_theme_stylebox_override("panel", _make_highlight_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
			badge.visible = false

			card_panel.add_theme_stylebox_override("panel", _make_badge_style(Color(0.18, 0.13, 0.09, 0.92), Color("#7a5c38")))
			name_lbl.text = "(aguardando associação)"
			name_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.72, 0.78))


func _evaluate_assignments() -> void:
	_attempts += 1
	var all_correct := true
	for k in KITS_DATA:
		var kid: String = k["id"]
		if _assignments.get(kid, "") != k["correct_crew"]:
			all_correct = false
			break

	if all_correct:
		_completed = true
		for k in KITS_DATA:
			var kid: String = k["id"]
			var cid: String = _assignments[kid]
			var c_entry: Dictionary = _char_nodes[cid]
			var k_entry: Dictionary = _kit_nodes[kid]
			var card_entry: Dictionary = _assoc_cards[kid]
			(c_entry["highlight"] as Panel).add_theme_stylebox_override("panel", _make_highlight_style(Color(0.16, 0.80, 0.28, 0.18), Color("#52e063"), 4))
			(c_entry["badge"] as PanelContainer).add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.95), Color("#74e379")))
			(c_entry["badge_lbl"] as Label).text = "✓ " + k["role"].to_upper()
			(c_entry["badge_lbl"] as Label).add_theme_color_override("font_color", Color("#b8f5bc"))

			(k_entry["highlight"] as Panel).add_theme_stylebox_override("panel", _make_highlight_style(Color(0.16, 0.80, 0.28, 0.22), Color("#52e063"), 4))
			(k_entry["badge"] as PanelContainer).add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.95), Color("#74e379")))
			(k_entry["badge_lbl"] as Label).text = "✓ " + k["role"]
			(k_entry["badge_lbl"] as Label).add_theme_color_override("font_color", Color("#b8f5bc"))

			(card_entry["panel"] as PanelContainer).add_theme_stylebox_override("panel", _make_badge_style(Color(0.08, 0.26, 0.10, 0.95), Color("#74e379")))
			(card_entry["name_lbl"] as Label).text = "✓ " + c_entry["name"]
			(card_entry["name_lbl"] as Label).add_theme_color_override("font_color", Color("#b8f5bc"))

		_feedback_label.text = "✓ Todas as associações estão corretas!"
		_feedback_label.add_theme_color_override("font_color", Color("#74e379"))
		_result_desc.text = "Excelente liderança! Piloto (João Ribeiro de Barros), Copiloto (João Negrão), Navegador (Newton Braga) e Mecânico (Vasco Cinquini) estão prontos para voar rumo a Santiago! (Tentativas: %d)" % _attempts
		_result_banner.visible = true
	else:
		_locked = true
		for k in KITS_DATA:
			var kid: String = k["id"]
			var cid: String = _assignments[kid]
			var ok: bool = (cid == k["correct_crew"])
			var col_border := Color("#52e063") if ok else Color("#ef5350")
			var col_bg := Color(0.08, 0.24, 0.10, 0.95) if ok else Color(0.30, 0.06, 0.05, 0.95)
			var col_fill := Color(0.16, 0.80, 0.28, 0.16) if ok else Color(0.86, 0.16, 0.14, 0.22)
			(_char_nodes[cid]["highlight"] as Panel).add_theme_stylebox_override("panel", _make_highlight_style(col_fill, col_border, 4))
			(_kit_nodes[kid]["highlight"] as Panel).add_theme_stylebox_override("panel", _make_highlight_style(col_fill, col_border, 4))
			(_assoc_cards[kid]["panel"] as PanelContainer).add_theme_stylebox_override("panel", _make_badge_style(col_bg, col_border))

		_feedback_label.text = "✗ Associação incorreta! Reveja os papéis históricos da tripulação — reiniciando o minijogo..."
		_feedback_label.add_theme_color_override("font_color", Color("#ffb3ad"))

		var tw := create_tween()
		tw.tween_interval(1.6)
		tw.tween_callback(_reset_minigame)


func _reset_minigame() -> void:
	_selected_char_id = ""
	_assignments.clear()
	_char_to_kit.clear()
	_locked = false
	_progress_label.text = "Associações: 0 / %d" % KITS_DATA.size()
	_feedback_label.text = "Minijogo reiniciado! Selecione um personagem e associe-o ao kit correto."
	_feedback_label.add_theme_color_override("font_color", COLOR_CREAM)
	_refresh_visuals()


func _make_transparent_button(r: Rect2) -> Button:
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


func _make_highlight_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	return sb


func _make_badge_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _make_button(label_text: String, primary: bool, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(200, min_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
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
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
