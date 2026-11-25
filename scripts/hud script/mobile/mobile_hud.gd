extends CanvasLayer

@export var player: CharacterBody2D
@export var max_drag_radius := 65.0
@export var deadzone := 0.12

var hud_root: Control
var joystick_zone: Control
var base_ring: TextureRect
var knob: TextureRect

var action_cluster: Control
var attack_btn: TouchScreenButton
var skill1_btn: TouchScreenButton
var skill2_btn: TouchScreenButton
var skill3_btn: TouchScreenButton
var skill4_btn: TouchScreenButton

var _skill_buttons: Dictionary = {}
var _skill_base_captions: Dictionary = {
	1: "S1",
	2: "S2",
	3: "S3",
	4: "S4"
}
var _skill_cooldown_remaining: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
	4: 0.0
}

var _touch_index := -1
var _mouse_dragging := false
var _base_center := Vector2.ZERO
var output_vector := Vector2.ZERO


func _ready() -> void:
	if not player and get_parent() is CharacterBody2D:
		player = get_parent() as CharacterBody2D

	_resolve_nodes()
	_build_visuals()
	_apply_positions()
	call_deferred("_apply_positions")
	_reset_knob()
	_connect_buttons()
	_reset_all_skill_cooldown_visuals()

	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func _is_street_assassin() -> bool:
	if not player or not is_instance_valid(player):
		return false
	var n := String(player.name).to_lower()
	if n.contains("street_assassin") or n.contains("street assassin"):
		return true
	var script_obj: Variant = player.get_script()
	if script_obj is Script:
		var p := String((script_obj as Script).resource_path).to_lower()
		if p.contains("street_assassin"):
			return true
	return false


func _reset_all_skill_cooldown_visuals() -> void:
	for idx in [1, 2, 3, 4]:
		_skill_cooldown_remaining[idx] = 0.0
		_refresh_skill_button_visual(idx, 0.0)


func _process(delta: float) -> void:
	if not _is_street_assassin():
		_reset_all_skill_cooldown_visuals()
		return

	var has_player_cd := player.has_method("get_skill_cooldown_remaining")
	for idx in [1, 2, 3, 4]:
		var rem := 0.0
		if has_player_cd:
			rem = float(player.call("get_skill_cooldown_remaining", idx))
		else:
			rem = maxf(0.0, float(_skill_cooldown_remaining.get(idx, 0.0)) - delta)

		_skill_cooldown_remaining[idx] = rem
		_refresh_skill_button_visual(idx, rem)


func _on_viewport_resized() -> void:
	_apply_positions()
	_reset_knob()


func _resolve_nodes() -> void:
	if get_child_count() >= 1:
		var c0 := get_child(0)
		if c0 is Control:
			hud_root = c0
			joystick_zone = hud_root.get_node_or_null("joystick")
			if joystick_zone:
				base_ring = joystick_zone.get_node_or_null("base_ring")
				knob = joystick_zone.get_node_or_null("knob")

	if get_child_count() >= 2:
		var c1 := get_child(1)
		if c1 is Control:
			action_cluster = c1

	if not action_cluster:
		action_cluster = Control.new()
		action_cluster.name = "action_cluster"
		add_child(action_cluster)

	var old_hero := action_cluster.get_node_or_null("hero_button")
	if not old_hero:
		old_hero = find_child("hero_button", true, false)
	if old_hero:
		old_hero.queue_free()

	attack_btn = _find_or_create_button("attack_button")
	skill1_btn = _find_or_create_button("skill_1_button")
	skill2_btn = _find_or_create_button("skill_2_button")
	skill3_btn = _find_or_create_button("skill_3_button")
	skill4_btn = _find_or_create_button("skill_4_button")

	_skill_buttons = {
		1: skill1_btn,
		2: skill2_btn,
		3: skill3_btn,
		4: skill4_btn
	}


func _find_or_create_button(btn_name: String) -> TouchScreenButton:
	var found := action_cluster.get_node_or_null(btn_name) as TouchScreenButton
	if not found:
		found = find_child(btn_name, true, false) as TouchScreenButton
	if not found:
		found = TouchScreenButton.new()
		found.name = btn_name
		action_cluster.add_child(found)
	found.visible = true
	return found


func _build_visuals() -> void:
	var ring_size := 180.0
	var knob_size := 78.0

	if base_ring:
		base_ring.texture = _make_circle_texture(int(ring_size), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.65), 4)

	if knob:
		knob.texture = _make_circle_texture(int(knob_size), Color(1, 1, 1, 0.85), Color(0.15, 0.82, 1.0, 1.0), 4)

	_style_button(attack_btn, "ATK", 22, 54.0, Color(0.95, 0.30, 0.30, 0.88))
	_style_button(skill1_btn, "S1", 18, 40.0, Color(0.20, 0.75, 0.98, 0.88))
	_style_button(skill2_btn, "S2", 18, 40.0, Color(0.98, 0.72, 0.20, 0.88))
	_style_button(skill3_btn, "S3", 18, 40.0, Color(0.68, 0.42, 0.98, 0.88))
	_style_button(skill4_btn, "S4", 18, 40.0, Color(0.22, 0.86, 0.56, 0.88))


func _apply_positions() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1152, 648)

	if hud_root:
		hud_root.anchor_left = 0.0
		hud_root.anchor_top = 0.0
		hud_root.anchor_right = 0.0
		hud_root.anchor_bottom = 0.0
		hud_root.position = Vector2.ZERO
		hud_root.size = vp
		hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var joy_size := 220.0
	var ring_size := 180.0
	var knob_size := 78.0
	var margin_x := 36.0
	var margin_y := 36.0
	var joy_pos := Vector2(margin_x, vp.y - joy_size - margin_y)

	if joystick_zone:
		joystick_zone.visible = true
		joystick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		joystick_zone.anchor_left = 0.0
		joystick_zone.anchor_top = 0.0
		joystick_zone.anchor_right = 0.0
		joystick_zone.anchor_bottom = 0.0
		joystick_zone.size = Vector2(joy_size, joy_size)
		joystick_zone.position = joy_pos

	if base_ring:
		base_ring.visible = true
		base_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		base_ring.anchor_left = 0.0
		base_ring.anchor_top = 0.0
		base_ring.anchor_right = 0.0
		base_ring.anchor_bottom = 0.0
		base_ring.size = Vector2(ring_size, ring_size)
		base_ring.position = Vector2((joy_size - ring_size) * 0.5, (joy_size - ring_size) * 0.5)
		_base_center = base_ring.position + (base_ring.size * 0.5)

	if knob:
		knob.visible = true
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		knob.anchor_left = 0.0
		knob.anchor_top = 0.0
		knob.anchor_right = 0.0
		knob.anchor_bottom = 0.0
		knob.size = Vector2(knob_size, knob_size)

	if action_cluster:
		action_cluster.visible = true
		action_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action_cluster.anchor_left = 0.0
		action_cluster.anchor_top = 0.0
		action_cluster.anchor_right = 0.0
		action_cluster.anchor_bottom = 0.0
		action_cluster.position = Vector2.ZERO
		action_cluster.size = vp

	_place_button_from_bottom_right(attack_btn, 54.0, vp, Vector2(108.0, 108.0))
	_place_button_from_bottom_right(skill1_btn, 40.0, vp, Vector2(224.0, 92.0))
	_place_button_from_bottom_right(skill2_btn, 40.0, vp, Vector2(216.0, 184.0))
	_place_button_from_bottom_right(skill3_btn, 40.0, vp, Vector2(138.0, 246.0))
	_place_button_from_bottom_right(skill4_btn, 40.0, vp, Vector2(62.0, 286.0))


func _place_button_from_bottom_right(btn: TouchScreenButton, radius: float, vp: Vector2, inset_from_br: Vector2) -> void:
	if not btn:
		return
	btn.visible = true
	btn.scale = Vector2.ONE
	var center_pos := Vector2(vp.x - inset_from_br.x, vp.y - inset_from_br.y)
	btn.position = center_pos - Vector2(radius, radius)


func _style_button(btn: TouchScreenButton, caption: String, font_px: int, radius: float, fill_color: Color) -> void:
	if not btn:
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
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.size = Vector2(diameter, diameter)
	lbl.position = Vector2.ZERO
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	lbl.add_theme_constant_override("outline_size", 4)


func _refresh_skill_button_visual(skill_index: int, remaining: float) -> void:
	var btn := _skill_buttons.get(skill_index) as TouchScreenButton
	if not btn:
		return

	var lbl := btn.get_node_or_null("HudLabel") as Label
	var cd_overlay := btn.get_node_or_null("CooldownOverlay") as TextureRect
	var base_text := String(_skill_base_captions.get(skill_index, "S%d" % skill_index))

	if _is_street_assassin() and remaining > 0.05:
		if lbl:
			lbl.text = "%d" % int(ceil(remaining))
			lbl.add_theme_font_size_override("font_size", 20)
		if cd_overlay:
			cd_overlay.visible = true
	else:
		if lbl:
			lbl.text = base_text
			lbl.add_theme_font_size_override("font_size", 18)
		if cd_overlay:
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


func set_player(target_player: CharacterBody2D) -> void:
	if player and is_instance_valid(player) and player.has_signal("skill_cooldown_updated") and player.skill_cooldown_updated.is_connected(_on_player_skill_cooldown_updated):
		player.skill_cooldown_updated.disconnect(_on_player_skill_cooldown_updated)

	player = target_player
	_connect_buttons()
	_reset_all_skill_cooldown_visuals()

	if _is_street_assassin() and player.has_signal("skill_cooldown_updated") and not player.skill_cooldown_updated.is_connected(_on_player_skill_cooldown_updated):
		player.skill_cooldown_updated.connect(_on_player_skill_cooldown_updated)


func _on_player_skill_cooldown_updated(skill_index: int, remaining: float, _duration: float) -> void:
	if not _is_street_assassin():
		_reset_all_skill_cooldown_visuals()
		return
	_skill_cooldown_remaining[skill_index] = maxf(0.0, remaining)
	_refresh_skill_button_visual(skill_index, maxf(0.0, remaining))


func _connect_buttons() -> void:
	if not player:
		return

	if attack_btn and player.has_method("trigger_normal_attack") and not attack_btn.pressed.is_connected(player.trigger_normal_attack):
		attack_btn.pressed.connect(player.trigger_normal_attack)
	if skill1_btn and player.has_method("trigger_skill_1") and not skill1_btn.pressed.is_connected(player.trigger_skill_1):
		skill1_btn.pressed.connect(player.trigger_skill_1)
	if skill2_btn and player.has_method("trigger_skill_2") and not skill2_btn.pressed.is_connected(player.trigger_skill_2):
		skill2_btn.pressed.connect(player.trigger_skill_2)
	if skill3_btn and player.has_method("trigger_skill_3") and not skill3_btn.pressed.is_connected(player.trigger_skill_3):
		skill3_btn.pressed.connect(player.trigger_skill_3)
	if skill4_btn and player.has_method("trigger_skill_4") and not skill4_btn.pressed.is_connected(player.trigger_skill_4):
		skill4_btn.pressed.connect(player.trigger_skill_4)


func _input(event: InputEvent) -> void:
	if not joystick_zone or not base_ring or not knob:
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
	if knob:
		knob.position = _base_center - (knob.size * 0.5)
