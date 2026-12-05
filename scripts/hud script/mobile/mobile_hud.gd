extends CanvasLayer

signal skill_page_changed(page_index: int, total_pages: int)
signal hero_selected(hero_name: String, hero_node: Node)

@export var player: CharacterBody2D
@export var max_drag_radius := 65.0
@export var deadzone := 0.12
@export var hold_attack_threshold := 0.35
@export var visible_skill_slots := 4
@export var close_cards_on_hero_select := true

const HERO_CARD_SPECS: Array[Dictionary] = [
	{
		"key": "seraph",
		"label": "Seraph",
		"files": ["seraph-card.png", "seraph_card.png"]
	},
	{
		"key": "silverstorm_frost",
		"label": "Silver Storm Frost",
		"files": ["silver-storm-frost-card.png", "silver_storm_frost_card.png"]
	},
	{
		"key": "street_assassin",
		"label": "Street Assassin",
		"files": ["street-assassin.png", "street_assassin.png", "street-assassin-card.png"]
	},
	{
		"key": "axe_maiden",
		"label": "Axe Maiden",
		"files": ["axe-maiden.png", "axe_maiden.png", "axe-maiden-card.png"]
	}
]

var hud_root: Control
var joystick_zone: Control
var base_ring: TextureRect
var knob: TextureRect

var tap_navbar: Control
var hero_cards_btn: BaseButton
var cards_panel: Control
var close_cards_btn: BaseButton
var hero_grid: Container

var action_cluster: Control
var attack_btn: TouchScreenButton
var skill1_btn: TouchScreenButton
var skill2_btn: TouchScreenButton
var skill3_btn: TouchScreenButton
var skill4_btn: TouchScreenButton
var skill5_btn: TouchScreenButton
var skill6_btn: TouchScreenButton
var skill7_btn: TouchScreenButton
var switch_btn: TouchScreenButton

var _slot_buttons: Array[TouchScreenButton] = []
var _slot_mapped_skill_indices: Array[int] = [0, 1, 2, 3]
var _current_skill_page := 0
var _total_skill_pages := 2

var _skill_buttons: Dictionary = {}
var _skill_base_captions: Dictionary = {
	1: "S1",
	2: "S2",
	3: "S3",
	4: "S4",
	5: "S5",
	6: "S6",
	7: "S7",
	8: "S8",
	9: "S9"
}
var _skill_cooldown_remaining: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
	4: 0.0,
	5: 0.0,
	6: 0.0,
	7: 0.0,
	8: 0.0,
	9: 0.0
}

var _touch_index := -1
var _mouse_dragging := false
var _base_center := Vector2.ZERO
var output_vector := Vector2.ZERO

var _attack_btn_held := false
var _attack_hold_elapsed := 0.0
var _hold_attack_fired := false


func _ready() -> void:
	if not is_in_group("mobile_hud"):
		add_to_group("mobile_hud")

	layer = maxi(20, layer)

	if not player and get_parent() is CharacterBody2D:
		player = get_parent() as CharacterBody2D

	_resolve_nodes()
	_build_visuals()
	_build_hero_card_buttons()
	_apply_positions()
	call_deferred("_apply_positions")
	_reset_knob()
	_connect_buttons()
	_refresh_skill_captions_from_player()
	_rebuild_skill_pages(true)
	_reset_all_skill_cooldown_visuals()

	if player and is_instance_valid(player):
		if player.has_signal("skill_cooldown_updated") and not player.skill_cooldown_updated.is_connected(_on_player_skill_cooldown_updated):
			player.skill_cooldown_updated.connect(_on_player_skill_cooldown_updated)

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)


func _get_player_skill_count() -> int:
	if not player or not is_instance_valid(player):
		return 7

	if player.has_method("get_skill_count"):
		return maxi(7, clampi(int(player.call("get_skill_count")), 1, 9))

	var max_found := 0
	for idx in range(1, 10):
		if player.has_method("trigger_skill_%d" % idx):
			max_found = idx
		elif "skill_%d_name" % idx in player or "skill_%d_cooldown" % idx in player:
			max_found = idx

	if max_found > 0:
		return maxi(7, max_found)

	if player.has_method("get_hud_skill_labels"):
		var d1: Variant = player.call("get_hud_skill_labels")
		if d1 is Dictionary:
			var c1 := 0
			for idx in range(1, 10):
				if (d1 as Dictionary).has("skill_%d" % idx):
					c1 = idx
			if c1 > 0:
				return maxi(7, c1)

	if player.has_method("get_skill_names"):
		var d2: Variant = player.call("get_skill_names")
		if d2 is Dictionary:
			var c2 := 0
			for idx in range(1, 10):
				if (d2 as Dictionary).has("skill_%d" % idx):
					c2 = idx
			if c2 > 0:
				return maxi(7, c2)

	return 7


func _rebuild_skill_pages(reset_page: bool = false) -> void:
	_total_skill_pages = 2
	if reset_page or _current_skill_page >= _total_skill_pages:
		_current_skill_page = 0

	_apply_current_skill_page()


func _apply_current_skill_page() -> void:
	for hidden_btn in [skill4_btn, skill5_btn, skill6_btn, skill7_btn, switch_btn]:
		if hidden_btn and is_instance_valid(hidden_btn):
			hidden_btn.visible = false

	_slot_mapped_skill_indices.clear()

	var front_slots: Array[TouchScreenButton] = [skill1_btn, skill2_btn, skill3_btn, skill4_btn]
	for i in range(front_slots.size()):
		var btn := front_slots[i]
		if not btn or not is_instance_valid(btn):
			continue
		btn.visible = true

		if _current_skill_page == 0:
			if i == 0:
				_slot_mapped_skill_indices.append(0)
				var lbl0 := btn.get_node_or_null("HudLabel") as Label
				if lbl0 and is_instance_valid(lbl0):
					lbl0.text = "ATK"
					lbl0.add_theme_font_size_override("font_size", 18)
				var cd0 := btn.get_node_or_null("CooldownOverlay") as TextureRect
				if cd0 and is_instance_valid(cd0):
					cd0.visible = false
			else:
				var s_idx := i
				_slot_mapped_skill_indices.append(s_idx)
				var rem := float(_skill_cooldown_remaining.get(s_idx, 0.0))
				_refresh_front_slot_visual(btn, s_idx, rem, "S%d" % s_idx)
		else:
			var s_idx2 := i + 4
			_slot_mapped_skill_indices.append(s_idx2)
			var rem2 := float(_skill_cooldown_remaining.get(s_idx2, 0.0))
			_refresh_front_slot_visual(btn, s_idx2, rem2, "S%d" % s_idx2)

	if attack_btn and is_instance_valid(attack_btn):
		attack_btn.visible = true
		var sw_lbl := attack_btn.get_node_or_null("HudLabel") as Label
		if sw_lbl and is_instance_valid(sw_lbl):
			sw_lbl.text = "SW\n%d/%d" % [_current_skill_page + 1, _total_skill_pages]


func switch_skill_page() -> void:
	_current_skill_page = (_current_skill_page + 1) % _total_skill_pages
	_apply_current_skill_page()
	skill_page_changed.emit(_current_skill_page, _total_skill_pages)


func _supports_skill_cooldown() -> bool:
	if not player or not is_instance_valid(player):
		return false
	if player.has_method("get_skill_cooldown_remaining"):
		return true

	var n := String(player.name).to_lower()
	if (
		n.contains("street_assassin")
		or n.contains("street assassin")
		or n.contains("silverstorm_frost")
		or n.contains("silverstorm frost")
		or n.contains("seraph")
		or n.contains("sanctuary_guardian")
		or n.contains("sanctuary guardian")
		or n.contains("axe_maiden")
		or n.contains("axe maiden")
	):
		return true

	var script_obj: Variant = player.get_script()
	if script_obj is Script:
		var p := String((script_obj as Script).resource_path).to_lower()
		if (
			p.contains("street_assassin")
			or p.contains("silverstorm_frost")
			or p.contains("seraph")
			or p.contains("sanctuary_guardian")
			or p.contains("axe_maiden")
		):
			return true

	return false


func _refresh_skill_captions_from_player() -> void:
	_skill_base_captions = {
		1: "S1",
		2: "S2",
		3: "S3",
		4: "S4",
		5: "S5",
		6: "S6",
		7: "S7",
		8: "S8",
		9: "S9"
	}

	if player and is_instance_valid(player):
		var labels_dict: Dictionary = {}
		if player.has_method("get_hud_skill_labels"):
			var res1: Variant = player.call("get_hud_skill_labels")
			if res1 is Dictionary:
				labels_dict = res1 as Dictionary
		elif player.has_method("get_skill_names"):
			var res2: Variant = player.call("get_skill_names")
			if res2 is Dictionary:
				labels_dict = res2 as Dictionary

		for idx in range(1, 10):
			var key := "skill_%d" % idx
			if labels_dict.has(key) and not String(labels_dict[key]).strip_edges().is_empty():
				_skill_base_captions[idx] = String(labels_dict[key])

	_apply_current_skill_page()


func set_skill_labels(labels: Dictionary) -> void:
	for idx in range(1, 10):
		var key := "skill_%d" % idx
		if labels.has(key) and not String(labels[key]).strip_edges().is_empty():
			_skill_base_captions[idx] = String(labels[key])
	_apply_current_skill_page()


func _reset_all_skill_cooldown_visuals() -> void:
	for idx in range(1, 10):
		_skill_cooldown_remaining[idx] = 0.0
	_apply_current_skill_page()


func _process(delta: float) -> void:
	if action_cluster and is_instance_valid(action_cluster) and not action_cluster.visible:
		action_cluster.visible = true

	if _attack_btn_held and not _hold_attack_fired:
		var threshold := hold_attack_threshold
		if player and is_instance_valid(player) and "hold_attack_threshold" in player:
			threshold = maxf(0.05, float(player.hold_attack_threshold))
		_attack_hold_elapsed += delta
		if _attack_hold_elapsed >= threshold:
			_hold_attack_fired = true
			if player and is_instance_valid(player) and player.has_method("trigger_hold_attack"):
				player.call("trigger_hold_attack")

	var skill_count := _get_player_skill_count()
	if not _supports_skill_cooldown():
		for idx in range(1, skill_count + 1):
			_skill_cooldown_remaining[idx] = 0.0
		return

	var has_player_cd := player and is_instance_valid(player) and player.has_method("get_skill_cooldown_remaining")
	for idx in range(1, skill_count + 1):
		var rem := 0.0
		if has_player_cd:
			rem = float(player.call("get_skill_cooldown_remaining", idx))
		else:
			rem = maxf(0.0, float(_skill_cooldown_remaining.get(idx, 0.0)) - delta)
		_skill_cooldown_remaining[idx] = rem

	var front_slots: Array[TouchScreenButton] = [skill1_btn, skill2_btn, skill3_btn, skill4_btn]
	for i in range(front_slots.size()):
		if i >= _slot_mapped_skill_indices.size():
			continue
		var mapped := _slot_mapped_skill_indices[i]
		if mapped > 0:
			_refresh_front_slot_visual(front_slots[i], mapped, float(_skill_cooldown_remaining.get(mapped, 0.0)), "S%d" % mapped)


func _on_viewport_resized() -> void:
	_apply_positions()
	_reset_knob()


func _resolve_nodes() -> void:
	hud_root = get_node_or_null("Control") as Control
	if not hud_root and get_child_count() >= 1 and get_child(0) is Control:
		hud_root = get_child(0) as Control

	if hud_root and is_instance_valid(hud_root):
		hud_root.visible = true
		joystick_zone = hud_root.get_node_or_null("joystick") as Control
		if joystick_zone:
			joystick_zone.visible = true
			base_ring = joystick_zone.get_node_or_null("base_ring") as TextureRect
			knob = joystick_zone.get_node_or_null("knob") as TextureRect

		tap_navbar = hud_root.get_node_or_null("tap_navbar") as Control
		if not tap_navbar:
			tap_navbar = hud_root.find_child("tap_navbar", true, false) as Control
		if tap_navbar and is_instance_valid(tap_navbar):
			tap_navbar.visible = true
			tap_navbar.mouse_filter = Control.MOUSE_FILTER_IGNORE

		hero_cards_btn = hud_root.get_node_or_null("tap_navbar/HBoxContainer/hero_cards") as BaseButton
		if not hero_cards_btn:
			hero_cards_btn = hud_root.find_child("hero_cards", true, false) as BaseButton
		if hero_cards_btn and is_instance_valid(hero_cards_btn):
			hero_cards_btn.visible = true
			hero_cards_btn.mouse_filter = Control.MOUSE_FILTER_STOP

		cards_panel = hud_root.get_node_or_null("cards") as Control
		if not cards_panel:
			cards_panel = hud_root.find_child("cards", true, false) as Control
		if cards_panel and is_instance_valid(cards_panel):
			cards_panel.visible = false
			close_cards_btn = cards_panel.get_node_or_null("MarginContainer/VBoxContainer/close_button") as BaseButton
			if not close_cards_btn:
				close_cards_btn = cards_panel.find_child("close_button", true, false) as BaseButton
			if close_cards_btn and is_instance_valid(close_cards_btn):
				close_cards_btn.visible = true
				close_cards_btn.mouse_filter = Control.MOUSE_FILTER_STOP

			hero_grid = cards_panel.get_node_or_null("PanelContainer/GridContainer") as Container
			if not hero_grid:
				hero_grid = cards_panel.find_child("GridContainer", true, false) as Container

	action_cluster = find_child("button_skills", true, false) as Control
	if not action_cluster:
		action_cluster = find_child("action_cluster", true, false) as Control

	if not action_cluster or not is_instance_valid(action_cluster):
		action_cluster = Control.new()
		action_cluster.name = "button_skills"
		if hud_root and is_instance_valid(hud_root):
			hud_root.add_child(action_cluster)
		else:
			add_child(action_cluster)

	action_cluster.visible = true

	var old_hero := action_cluster.get_node_or_null("hero_button")
	if not old_hero:
		old_hero = find_child("hero_button", true, false)
	if old_hero and is_instance_valid(old_hero):
		old_hero.queue_free()

	attack_btn = _find_or_create_button("attack_button")
	skill1_btn = _find_or_create_button("skill_1_button")
	skill2_btn = _find_or_create_button("skill_2_button")
	skill3_btn = _find_or_create_button("skill_3_button")
	skill4_btn = _find_or_create_button("skill_4_button")
	skill5_btn = _find_or_create_button("skill_5_button")
	skill6_btn = _find_or_create_button("skill_6_button")
	skill7_btn = _find_or_create_button("skill_7_button")
	switch_btn = _find_or_create_button("switch_button")

	_slot_buttons = [skill1_btn, skill2_btn, skill3_btn, skill4_btn]
	_skill_buttons = {
		1: skill2_btn,
		2: skill3_btn,
		3: skill4_btn,
		4: skill5_btn,
		5: skill6_btn,
		6: skill7_btn,
		7: switch_btn
	}


func _find_or_create_button(btn_name: String) -> TouchScreenButton:
	var found: TouchScreenButton = null
	if action_cluster and is_instance_valid(action_cluster):
		found = action_cluster.get_node_or_null(btn_name) as TouchScreenButton
	if not found:
		found = find_child(btn_name, true, false) as TouchScreenButton
	if not found:
		found = TouchScreenButton.new()
		found.name = btn_name
		action_cluster.add_child(found)
	found.visible = true
	found.modulate = Color.WHITE
	found.self_modulate = Color.WHITE
	return found


func _find_texture_by_names(candidates: Array) -> Texture2D:
	var dir_paths: Array[String] = ["res://"]
	while not dir_paths.is_empty():
		var cur_dir: String = dir_paths.pop_back()
		var d := DirAccess.open(cur_dir)
		if not d:
			continue
		d.list_dir_begin()
		var entry := d.get_next()
		while entry != "":
			if entry.begins_with("."):
				entry = d.get_next()
				continue
			var full_path := cur_dir.path_join(entry)
			if d.current_is_dir():
				dir_paths.append(full_path)
			else:
				var lower_entry := entry.to_lower()
				for cand in candidates:
					if lower_entry == String(cand).to_lower():
						if ResourceLoader.exists(full_path):
							var loaded := ResourceLoader.load(full_path)
							if loaded is Texture2D:
								return loaded as Texture2D
			entry = d.get_next()
		d.list_dir_end()
	return null


func _build_hero_card_buttons() -> void:
	if not hero_grid or not is_instance_valid(hero_grid):
		return

	if hero_grid is GridContainer:
		(hero_grid as GridContainer).add_theme_constant_override("h_separation", 12)

	var template_btn: Button = null
	for existing in hero_grid.get_children():
		if existing is Button and template_btn == null:
			template_btn = existing as Button
		existing.queue_free()

	for spec in HERO_CARD_SPECS:
		var hero_key := String(spec.get("key", "hero"))
		var hero_label := String(spec.get("label", hero_key))
		var file_list: Array = spec.get("files", [])
		var tex := _find_texture_by_names(file_list)

		var btn := Button.new()
		btn.name = "card_%s" % hero_key
		btn.custom_minimum_size = Vector2(145.0, 155.0)
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		btn.set_meta("hero_key", hero_key)

		if template_btn and is_instance_valid(template_btn):
			btn.flat = template_btn.flat
			if template_btn.theme:
				btn.theme = template_btn.theme
		elif hero_cards_btn and is_instance_valid(hero_cards_btn) and "flat" in hero_cards_btn:
			btn.flat = hero_cards_btn.flat

		var vbox := VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.offset_left = 4.0
		vbox.offset_top = 4.0
		vbox.offset_right = -4.0
		vbox.offset_bottom = -4.0
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vbox)

		var art := TextureRect.new()
		art.name = "CardArt"
		art.texture = tex
		art.custom_minimum_size = Vector2(0.0, 112.0)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(art)

		var lbl := Label.new()
		lbl.name = "CardLabel"
		lbl.text = hero_label
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(lbl)

		btn.pressed.connect(_on_hero_card_selected.bind(btn))
		hero_grid.add_child(btn)


func _build_visuals() -> void:
	var ring_size := 180.0
	var knob_size := 78.0

	if base_ring and is_instance_valid(base_ring):
		base_ring.texture = _make_circle_texture(int(ring_size), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.65), 4)

	if knob and is_instance_valid(knob):
		knob.texture = _make_circle_texture(int(knob_size), Color(1, 1, 1, 0.85), Color(0.15, 0.82, 1.0, 1.0), 4)

	_style_button(attack_btn, "SW", 18, 54.0, Color(0.22, 0.26, 0.34, 0.95))
	_style_button(skill1_btn, "ATK", 18, 38.0, Color(0.95, 0.30, 0.30, 0.92))
	_style_button(skill2_btn, "S1", 16, 38.0, Color(0.20, 0.75, 0.98, 0.92))
	_style_button(skill3_btn, "S2", 16, 38.0, Color(0.98, 0.72, 0.20, 0.92))
	_style_button(skill4_btn, "S3", 16, 38.0, Color(0.68, 0.42, 0.98, 0.92))


func _apply_positions() -> void:
	var vp_rect := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1152, 648)
	if vp_rect.x <= 0.0 or vp_rect.y <= 0.0:
		vp_rect = Vector2(1152, 648)

	if hud_root and is_instance_valid(hud_root):
		hud_root.visible = true
		hud_root.modulate = Color.WHITE
		hud_root.anchor_left = 0.0
		hud_root.anchor_top = 0.0
		hud_root.anchor_right = 0.0
		hud_root.anchor_bottom = 0.0
		hud_root.position = Vector2.ZERO
		hud_root.size = vp_rect
		hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var joy_size := 220.0
	var ring_size := 180.0
	var knob_size := 78.0
	var margin_x := 36.0
	var margin_y := 36.0
	var joy_pos := Vector2(margin_x, vp_rect.y - joy_size - margin_y)

	if joystick_zone and is_instance_valid(joystick_zone):
		joystick_zone.visible = true
		joystick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		joystick_zone.anchor_left = 0.0
		joystick_zone.anchor_top = 0.0
		joystick_zone.anchor_right = 0.0
		joystick_zone.anchor_bottom = 0.0
		joystick_zone.size = Vector2(joy_size, joy_size)
		joystick_zone.position = joy_pos

	if base_ring and is_instance_valid(base_ring):
		base_ring.visible = true
		base_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		base_ring.anchor_left = 0.0
		base_ring.anchor_top = 0.0
		base_ring.anchor_right = 0.0
		base_ring.anchor_bottom = 0.0
		base_ring.size = Vector2(ring_size, ring_size)
		base_ring.position = Vector2((joy_size - ring_size) * 0.5, (joy_size - ring_size) * 0.5)
		_base_center = base_ring.position + (base_ring.size * 0.5)

	if knob and is_instance_valid(knob):
		knob.visible = true
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		knob.anchor_left = 0.0
		knob.anchor_top = 0.0
		knob.anchor_right = 0.0
		knob.anchor_bottom = 0.0
		knob.size = Vector2(knob_size, knob_size)

	if action_cluster and is_instance_valid(action_cluster):
		action_cluster.visible = true
		action_cluster.modulate = Color.WHITE
		action_cluster.self_modulate = Color.WHITE
		action_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action_cluster.anchor_left = 0.0
		action_cluster.anchor_top = 0.0
		action_cluster.anchor_right = 0.0
		action_cluster.anchor_bottom = 0.0
		action_cluster.position = Vector2.ZERO
		action_cluster.size = vp_rect

	var sw_inset := Vector2(112.0, 82.0)
	var sw_center := Vector2(vp_rect.x - sw_inset.x, vp_rect.y - sw_inset.y)
	_place_button_at_center(attack_btn, 54.0, sw_center)

	var arc_radius := 142.0
	var arc_angles_deg: Array[float] = [182.0, 146.0, 110.0, 74.0]
	var arc_buttons: Array[TouchScreenButton] = [skill1_btn, skill2_btn, skill3_btn, skill4_btn]

	for i in range(arc_buttons.size()):
		var rad := deg_to_rad(arc_angles_deg[i])
		var pos := sw_center + Vector2(cos(rad), -sin(rad)) * arc_radius
		_place_button_at_center(arc_buttons[i], 38.0, pos)

	_apply_current_skill_page()


func _place_button_at_center(btn: TouchScreenButton, radius: float, center_pos: Vector2) -> void:
	if not btn or not is_instance_valid(btn):
		return
	btn.modulate = Color.WHITE
	btn.self_modulate = Color.WHITE
	btn.scale = Vector2.ONE
	btn.position = center_pos - Vector2(radius, radius)


func _style_button(btn: TouchScreenButton, caption: String, font_px: int, radius: float, fill_color: Color) -> void:
	if not btn or not is_instance_valid(btn):
		return

	var diameter := int(radius * 2.0)
	btn.texture_normal = _make_circle_texture(diameter, fill_color, Color(1, 1, 1, 0.92), 3)
	btn.texture_pressed = _make_circle_texture(diameter, fill_color.lightened(0.25), Color(1, 1, 1, 1.0), 4)

	var circle := CircleShape2D.new()
	circle.radius = radius
	btn.shape = circle
	btn.shape_centered = true

	var cd_overlay := btn.get_node_or_null("CooldownOverlay") as TextureRect
	if not cd_overlay:
		cd_overlay = TextureRect.new()
		cd_overlay.name = "CooldownOverlay"
		btn.add_child(cd_overlay)

	cd_overlay.texture = _make_circle_texture(diameter, Color(0.05, 0.05, 0.08, 0.72), Color(0.7, 0.7, 0.75, 0.5), 2)
	cd_overlay.size = Vector2(diameter, diameter)
	cd_overlay.position = Vector2.ZERO
	cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd_overlay.visible = false

	var lbl := btn.get_node_or_null("HudLabel") as Label
	if not lbl:
		lbl = Label.new()
		lbl.name = "HudLabel"
		btn.add_child(lbl)

	lbl.text = caption
	lbl.visible = true
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.size = Vector2(diameter, diameter)
	lbl.position = Vector2.ZERO
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	lbl.add_theme_constant_override("outline_size", 4)


func _refresh_front_slot_visual(btn: TouchScreenButton, mapped_skill_index: int, remaining: float, fallback_caption: String) -> void:
	if not btn or not is_instance_valid(btn):
		return

	var lbl := btn.get_node_or_null("HudLabel") as Label
	var cd_overlay := btn.get_node_or_null("CooldownOverlay") as TextureRect
	var base_text := fallback_caption if _current_skill_page == 0 and not fallback_caption.is_empty() else String(_skill_base_captions.get(mapped_skill_index, fallback_caption))

	if _supports_skill_cooldown() and remaining > 0.05:
		if lbl and is_instance_valid(lbl):
			lbl.text = "%d" % int(ceil(remaining))
			lbl.add_theme_font_size_override("font_size", 20)
		if cd_overlay and is_instance_valid(cd_overlay):
			cd_overlay.visible = true
	else:
		if lbl and is_instance_valid(lbl):
			lbl.text = base_text
			var caption_font := 13 if base_text.length() > 9 else 15
			lbl.add_theme_font_size_override("font_size", caption_font)
		if cd_overlay and is_instance_valid(cd_overlay):
			cd_overlay.visible = false


func _make_circle_texture(diameter: int, fill: Color, border: Color, border_px: int) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var center := Vector2(diameter * 0.5, diameter * 0.5)
	var outer_r := diameter * 0.5
	var inner_r := maxf(0.0, outer_r - float(border_px))

	for y in range(diameter):
		for x in range(diameter):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if dist <= inner_r:
				img.set_pixel(x, y, fill)
			elif dist <= outer_r:
				img.set_pixel(x, y, border)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	return ImageTexture.create_from_image(img)


func _on_attack_button_pressed() -> void:
	_attack_btn_held = true
	_attack_hold_elapsed = 0.0
	_hold_attack_fired = false

	if player and is_instance_valid(player) and player.has_method("on_normal_attack_button_pressed"):
		player.call("on_normal_attack_button_pressed")


func _on_attack_button_released() -> void:
	var did_hold := _hold_attack_fired
	_attack_btn_held = false
	_attack_hold_elapsed = 0.0
	_hold_attack_fired = false

	if player and is_instance_valid(player):
		if player.has_method("on_normal_attack_button_released"):
			player.call("on_normal_attack_button_released")
		elif not did_hold and player.has_method("trigger_normal_attack"):
			player.call("trigger_normal_attack")


func _on_slot_button_pressed(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_mapped_skill_indices.size():
		return

	var mapped := _slot_mapped_skill_indices[slot_index]
	if mapped == 0:
		_on_attack_button_pressed()
		return

	if player == null or not is_instance_valid(player) or mapped <= 0:
		return

	var method_name := "trigger_skill_%d" % mapped
	if player.has_method(method_name):
		player.call(method_name)


func _on_slot_button_released(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_mapped_skill_indices.size():
		return
	if _slot_mapped_skill_indices[slot_index] == 0:
		_on_attack_button_released()


func _on_hero_cards_pressed() -> void:
	if cards_panel and is_instance_valid(cards_panel):
		cards_panel.visible = not cards_panel.visible


func _on_close_cards_pressed() -> void:
	if cards_panel and is_instance_valid(cards_panel):
		cards_panel.visible = false


func _on_hero_card_selected(hero_node: Node) -> void:
	if not hero_node or not is_instance_valid(hero_node):
		return

	var h_key := String(hero_node.get_meta("hero_key", hero_node.name))
	hero_selected.emit(h_key, hero_node)

	for target in [player, get_parent()]:
		if target and is_instance_valid(target):
			if target.has_method("select_hero"):
				target.call("select_hero", h_key)
				break
			elif target.has_method("switch_hero"):
				target.call("switch_hero", h_key)
				break
			elif target.has_method("set_hero"):
				target.call("set_hero", h_key)
				break

	if close_cards_on_hero_select and cards_panel and is_instance_valid(cards_panel):
		cards_panel.visible = false


func _disconnect_player_handlers(target: Node) -> void:
	if not target or not is_instance_valid(target):
		return
	if target.has_signal("skill_cooldown_updated") and target.skill_cooldown_updated.is_connected(_on_player_skill_cooldown_updated):
		target.skill_cooldown_updated.disconnect(_on_player_skill_cooldown_updated)


func set_player(target_player: CharacterBody2D) -> void:
	if player and player != target_player:
		_disconnect_player_handlers(player)

	player = target_player
	_attack_btn_held = false
	_attack_hold_elapsed = 0.0
	_hold_attack_fired = false
	_resolve_nodes()
	_connect_buttons()
	_refresh_skill_captions_from_player()
	_rebuild_skill_pages(true)
	_reset_all_skill_cooldown_visuals()

	if player and is_instance_valid(player):
		if player.has_signal("skill_cooldown_updated") and not player.skill_cooldown_updated.is_connected(_on_player_skill_cooldown_updated):
			player.skill_cooldown_updated.connect(_on_player_skill_cooldown_updated)


func _on_player_skill_cooldown_updated(skill_index: int, remaining: float, _duration: float) -> void:
	if not _supports_skill_cooldown():
		_reset_all_skill_cooldown_visuals()
		return
	var clamped_rem := maxf(0.0, remaining)
	_skill_cooldown_remaining[skill_index] = clamped_rem
	_apply_current_skill_page()


func _connect_buttons() -> void:
	if hero_cards_btn and is_instance_valid(hero_cards_btn):
		if not hero_cards_btn.pressed.is_connected(_on_hero_cards_pressed):
			hero_cards_btn.pressed.connect(_on_hero_cards_pressed)

	if close_cards_btn and is_instance_valid(close_cards_btn):
		if not close_cards_btn.pressed.is_connected(_on_close_cards_pressed):
			close_cards_btn.pressed.connect(_on_close_cards_pressed)

	if attack_btn and is_instance_valid(attack_btn):
		if attack_btn.pressed.is_connected(_on_attack_button_pressed):
			attack_btn.pressed.disconnect(_on_attack_button_pressed)
		if attack_btn.released.is_connected(_on_attack_button_released):
			attack_btn.released.disconnect(_on_attack_button_released)
		if not attack_btn.pressed.is_connected(switch_skill_page):
			attack_btn.pressed.connect(switch_skill_page)

	var front_slots: Array[TouchScreenButton] = [skill1_btn, skill2_btn, skill3_btn, skill4_btn]
	for i in range(front_slots.size()):
		var btn := front_slots[i]
		if btn and is_instance_valid(btn):
			var cb_press := Callable(self, "_on_slot_button_pressed").bind(i)
			if not btn.pressed.is_connected(cb_press):
				btn.pressed.connect(cb_press)
			var cb_rel := Callable(self, "_on_slot_button_released").bind(i)
			if not btn.released.is_connected(cb_rel):
				btn.released.connect(cb_rel)


func _input(event: InputEvent) -> void:
	if not joystick_zone or not base_ring or not knob:
		return
	if not is_instance_valid(joystick_zone) or not is_instance_valid(base_ring) or not is_instance_valid(knob):
		return

	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			if joystick_zone.get_global_rect().has_point(event.position):
				_touch_index = event.index
				_update_joystick(event.position)
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			output_vector = Vector2.ZERO
			_reset_knob()

	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_joystick(event.position)

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _mouse_dragging:
			if joystick_zone.get_global_rect().has_point(event.position):
				_mouse_dragging = true
				_update_joystick(event.position)
		elif not event.pressed and _mouse_dragging:
			_mouse_dragging = false
			output_vector = Vector2.ZERO
			_reset_knob()

	elif event is InputEventMouseMotion and _mouse_dragging:
		_update_joystick(event.position)


func _update_joystick(touch_global_pos: Vector2) -> void:
	var local_pos := joystick_zone.get_global_transform().affine_inverse() * touch_global_pos
	var drag_delta := local_pos - _base_center
	var clamped := drag_delta.limit_length(max_drag_radius)

	knob.position = _base_center + clamped - (knob.size * 0.5)

	var strength := clamped.length() / max_drag_radius
	if strength < deadzone:
		output_vector = Vector2.ZERO
	else:
		output_vector = clamped.normalized() * strength


func _reset_knob() -> void:
	if knob and is_instance_valid(knob):
		knob.position = _base_center - (knob.size * 0.5)