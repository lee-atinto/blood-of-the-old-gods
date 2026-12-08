extends CharacterBody2D

signal attack_hit_detected(action_name: String, target: Node, damage: float, status_effect: Dictionary, hit_position: Vector2)
signal status_applied(target: Node, effect_name: String, duration: float)
signal health_changed(current_hp: float, max_hp: float)
signal skill_cooldown_updated(skill_index: int, remaining: float, duration: float)

const HUD_SCENE_PATHS: Array[String] = [
	"res://scenes/ui/mobile_hud.tscn",
	"res://scenes/mobile_hud.tscn",
	"res://ui/mobile_hud.tscn",
	"res://mobile_hud.tscn"
]

const HEALTH_BAR_SCENE_PATHS: Array[String] = [
	"res://health_bar.tscn",
	"res://health_bat.tscn",
	"res://scenes/ui/health_bar.tscn",
	"res://scenes/ui/health_bat.tscn",
	"res://ui/health_bar.tscn",
	"res://ui/health_bat.tscn"
]

const DAMAGE_LABEL_SCENE_PATHS: Array[String] = [
	"res://damage_label.tscn",
	"res://scenes/ui/damage_label.tscn",
	"res://scenes/damage_label.tscn",
	"res://ui/damage_label.tscn"
]

const BUFF_HEAL_LABEL_SCENE_PATHS: Array[String] = [
	"res://buff_heal_label.tscn",
	"res://scenes/ui/buff_heal_label.tscn",
	"res://scenes/buff_heal_label.tscn",
	"res://ui/buff_heal_label.tscn"
]

const NORMAL_ATTACK_TRIGGER_FRAMES: Dictionary = {
	"east": 9,
	"north": 9,
	"north_east": 8,
	"north_west": 8,
	"south": 10,
	"south_east": 9,
	"south_west": 9,
	"west": 9
}

const NORMAL_HOLD_ATTACK_TRIGGER_FRAMES: Dictionary = {
	"east": 8,
	"north": 8,
	"north_east": 7,
	"north_west": 7,
	"south": 8,
	"south_east": 10,
	"south_west": 8,
	"west": 8
}

@export var axe_maiden_data: Resource
@export var damage_label_scene: PackedScene
@export var buff_heal_label_scene: PackedScene
@export var health_bar_scene: PackedScene

@export var walk_speed := 140.0
@export var run_speed := 280.0
@export var run_threshold := 0.75
@export var snap_deploy_to_enemy := true
@export var action_recovery_duration := 0.12
@export var action_anim_speed_scale := 3.5
@export var locomotion_anim_speed_scale := 2.0
@export var enemy_group := "enemies"
@export var training_dummy_group := "training_dummy"
@export var hit_collision_mask: int = 1
@export var camera_parent_path: NodePath = NodePath("")
@export var clamp_inside_training_ground := true
@export var boundary_margin := 16.0

@export_group("Auto Aim")
@export var auto_aim := true
@export var auto_aim_range := 260.0
@export var use_action_range_for_auto_aim := true
@export var auto_aim_include_training_dummy := true

@export_group("Depth Z-Index")
@export var ground_z_index := 0
@export var back_z_index := 1
@export var front_z_index := 2
@export var ui_z_index := 3
@export var y_sort_offset := 0.0

@export_group("Health Bar & Feedback Labels")
@export var max_hp := 100.0
@export var health_bar_offset := Vector2(0.0, -44.0)
@export var health_bar_size := Vector2(54.0, 7.0)
@export var health_bar_scale := Vector2.ONE
@export var damage_label_offset := Vector2(0.0, -28.0)
@export var buff_heal_label_offset := Vector2(0.0, -34.0)

@export_group("Basic Attack (Normal & Hold)")
@export var normal_attack_range := 90.0
@export var normal_attack_damage := 20.0
@export var normal_hold_range := 110.0
@export var normal_hold_damage := 35.0
@export var hold_attack_threshold := 0.35
@export var normal_attack_last_frame_hold := 0.0

@export_group("Skill 1 - Whirling Axe")
@export var skill_1_name := "Whirling Axe"
@export var skill_1_cooldown := 0.0

@export_group("Skill 2 - Earth Shatter")
@export var skill_2_name := "Earth Shatter"
@export var skill_2_cooldown := 0.0

@export_group("Skill 3 - War Cry")
@export var skill_3_name := "War Cry"
@export var skill_3_cooldown := 0.0

@export_group("Skill 4 - Spell Cast")
@export var skill_4_name := "spell cast"
@export var skill_4_cooldown := 0.0

@export_group("Skill 5 - Crimson Judgement")
@export var skill_5_name := "Crimson Judgement"
@export var skill_5_cooldown := 0.0

@export var mobile_hud: CanvasLayer
@export var mobile_hud_scene: PackedScene

@onready var anim: AnimatedSprite2D = get_node_or_null("axe_maiden") as AnimatedSprite2D
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D

const DIRS_8 := [
	Vector2(1, 0),
	Vector2(1, 1),
	Vector2(0, 1),
	Vector2(-1, 1),
	Vector2(-1, 0),
	Vector2(-1, -1),
	Vector2(0, -1),
	Vector2(1, -1)
]

const DIR_NAMES := [
	"east",
	"south_east",
	"south",
	"south_west",
	"west",
	"north_west",
	"north",
	"north_east"
]

var facing_dir := "south"
var is_acting := false
var is_dead := false
var move_input := Vector2.ZERO
var hp := 100.0

var _health_bar: Node = null
var _camera_target_parent: Node2D = null
var _camera_reparent_pending := false
var _last_frame_hold_timer: Timer = null
var _action_recovery_timer: Timer = null
var _holding_last_frame := false
var _hit_instance_counter := 0
var _hit_targets_in_current_action: Dictionary = {}

var _pending_normal_attack: Dictionary = {}
var _normal_attack_triggered_this_swing := false
var _pending_hold_attack: Dictionary = {}
var _hold_attack_triggered_this_swing := false

var _normal_button_held := false
var _normal_button_hold_time := 0.0
var _hold_attack_fired := false

var _skill_cooldowns_remaining: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
	4: 0.0,
	5: 0.0
}


func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

	_apply_axe_maiden_data()

	y_sort_enabled = true
	_update_depth_z_index()

	if camera:
		camera.enabled = true
	call_deferred("_setup_camera_on_training_ground")

	max_hp = maxf(1.0, max_hp)
	hp = max_hp
	is_dead = false

	_ensure_damage_label_scene()
	_ensure_buff_heal_label_scene()
	_setup_health_bar()
	_update_health_bar()

	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
		if not anim.frame_changed.is_connected(_on_anim_frame_changed):
			anim.frame_changed.connect(_on_anim_frame_changed)
		if not anim.animation_finished.is_connected(_on_animation_finished):
			anim.animation_finished.connect(_on_animation_finished)

	if not attack_hit_detected.is_connected(_on_attack_hit_detected):
		attack_hit_detected.connect(_on_attack_hit_detected)

	_setup_last_frame_timer()
	_setup_action_recovery_timer()
	_setup_mobile_hud()
	health_changed.emit(hp, max_hp)
	_play_locomotion("idle")


func _apply_axe_maiden_data() -> void:
	if axe_maiden_data == null:
		return

	if "max_hp" in axe_maiden_data:
		max_hp = float(axe_maiden_data.max_hp)
	if "walk_speed" in axe_maiden_data:
		walk_speed = float(axe_maiden_data.walk_speed)
	if "run_speed" in axe_maiden_data:
		run_speed = float(axe_maiden_data.run_speed)
	if "run_threshold" in axe_maiden_data:
		run_threshold = float(axe_maiden_data.run_threshold)
	if "snap_deploy_to_enemy" in axe_maiden_data:
		snap_deploy_to_enemy = bool(axe_maiden_data.snap_deploy_to_enemy)
	if "auto_aim_enabled" in axe_maiden_data:
		auto_aim = bool(axe_maiden_data.auto_aim_enabled)

	if "normal_attack_range" in axe_maiden_data:
		normal_attack_range = float(axe_maiden_data.normal_attack_range)
	if "normal_attack_damage" in axe_maiden_data:
		normal_attack_damage = float(axe_maiden_data.normal_attack_damage)
	if "normal_hold_range" in axe_maiden_data:
		normal_hold_range = float(axe_maiden_data.normal_hold_range)
	elif "hold_attack_range" in axe_maiden_data:
		normal_hold_range = float(axe_maiden_data.hold_attack_range)
	if "normal_hold_damage" in axe_maiden_data:
		normal_hold_damage = float(axe_maiden_data.normal_hold_damage)
	elif "hold_attack_damage" in axe_maiden_data:
		normal_hold_damage = float(axe_maiden_data.hold_attack_damage)
	if "hold_attack_threshold" in axe_maiden_data:
		hold_attack_threshold = float(axe_maiden_data.hold_attack_threshold)
	if "normal_attack_last_frame_hold" in axe_maiden_data:
		normal_attack_last_frame_hold = float(axe_maiden_data.normal_attack_last_frame_hold)

	if "skill_1_name" in axe_maiden_data:
		skill_1_name = str(axe_maiden_data.skill_1_name)
	if "skill_1_cooldown" in axe_maiden_data:
		skill_1_cooldown = float(axe_maiden_data.skill_1_cooldown)

	if "skill_2_name" in axe_maiden_data:
		skill_2_name = str(axe_maiden_data.skill_2_name)
	if "skill_2_cooldown" in axe_maiden_data:
		skill_2_cooldown = float(axe_maiden_data.skill_2_cooldown)

	if "skill_3_name" in axe_maiden_data:
		skill_3_name = str(axe_maiden_data.skill_3_name)
	if "skill_3_cooldown" in axe_maiden_data:
		skill_3_cooldown = float(axe_maiden_data.skill_3_cooldown)

	if "skill_4_name" in axe_maiden_data:
		skill_4_name = str(axe_maiden_data.skill_4_name)
	if "skill_4_cooldown" in axe_maiden_data:
		skill_4_cooldown = float(axe_maiden_data.skill_4_cooldown)

	if "skill_5_name" in axe_maiden_data:
		skill_5_name = str(axe_maiden_data.skill_5_name)
	if "skill_5_cooldown" in axe_maiden_data:
		skill_5_cooldown = float(axe_maiden_data.skill_5_cooldown)


func get_hud_skill_labels() -> Dictionary:
	return {
		"character_name": "Axe Maiden",
		"rarity": "Legendary",
		"basic": "Basic Attack",
		"skill_1": skill_1_name,
		"skill_2": skill_2_name,
		"skill_3": skill_3_name,
		"skill_4": skill_4_name,
		"skill_5": skill_5_name
	}


func _ensure_damage_label_scene() -> void:
	if damage_label_scene != null:
		return
	for candidate_path in DAMAGE_LABEL_SCENE_PATHS:
		if ResourceLoader.exists(candidate_path):
			var loaded := ResourceLoader.load(candidate_path)
			if loaded is PackedScene:
				damage_label_scene = loaded as PackedScene
				break


func _ensure_buff_heal_label_scene() -> void:
	if buff_heal_label_scene != null:
		return
	for candidate_path in BUFF_HEAL_LABEL_SCENE_PATHS:
		if ResourceLoader.exists(candidate_path):
			var loaded := ResourceLoader.load(candidate_path)
			if loaded is PackedScene:
				buff_heal_label_scene = loaded as PackedScene
				break


func _spawn_buff_heal_label(mode: String, amount: float = 0.0, text: String = "") -> void:
	_ensure_buff_heal_label_scene()
	if buff_heal_label_scene == null:
		return
	var inst := buff_heal_label_scene.instantiate()
	if not (inst is Node2D):
		return
	var lbl := inst as Node2D
	var parent_node: Node = get_tree().current_scene if (get_tree() and get_tree().current_scene) else get_parent()
	if parent_node:
		parent_node.add_child(lbl)
	lbl.global_position = global_position + buff_heal_label_offset

	match mode:
		"heal":
			if lbl.has_method("show_heal"):
				lbl.call("show_heal", amount, "+")
		"buff":
			if lbl.has_method("show_buff"):
				lbl.call("show_buff", text)


func _setup_health_bar() -> void:
	if _health_bar == null or not is_instance_valid(_health_bar):
		for existing_name in ["SimpleHealthBar", "health_bar", "health_bat", "HealthBar", "HealthBat"]:
			var found := get_node_or_null(existing_name)
			if found != null:
				_health_bar = found
				break

	if _health_bar == null and health_bar_scene != null:
		var from_scene := health_bar_scene.instantiate()
		if from_scene:
			add_child(from_scene)
			_health_bar = from_scene

	if _health_bar == null:
		for candidate_path in HEALTH_BAR_SCENE_PATHS:
			if ResourceLoader.exists(candidate_path):
				var loaded := ResourceLoader.load(candidate_path)
				if loaded is PackedScene:
					health_bar_scene = loaded as PackedScene
					var inst := health_bar_scene.instantiate()
					if inst:
						add_child(inst)
						_health_bar = inst
					break

	if _health_bar == null:
		var pb := ProgressBar.new()
		pb.name = "SimpleHealthBar"
		add_child(pb)
		pb.show_percentage = false
		pb.min_value = 0.0
		pb.max_value = max_hp
		pb.value = hp
		pb.size = health_bar_size
		pb.position = health_bar_offset - (health_bar_size * 0.5)

		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.10, 0.10, 0.12, 0.85)
		bg_style.border_width_left = 1
		bg_style.border_width_top = 1
		bg_style.border_width_right = 1
		bg_style.border_width_bottom = 1
		bg_style.border_color = Color(0.0, 0.0, 0.0, 0.95)
		bg_style.corner_radius_top_left = 2
		bg_style.corner_radius_top_right = 2
		bg_style.corner_radius_bottom_right = 2
		bg_style.corner_radius_bottom_left = 2

		var fill_style := StyleBoxFlat.new()
		fill_style.bg_color = Color(0.92, 0.20, 0.22, 1.0)
		fill_style.corner_radius_top_left = 2
		fill_style.corner_radius_top_right = 2
		fill_style.corner_radius_bottom_right = 2
		fill_style.corner_radius_bottom_left = 2

		pb.add_theme_stylebox_override("background", bg_style)
		pb.add_theme_stylebox_override("fill", fill_style)
		_health_bar = pb

	if _health_bar and is_instance_valid(_health_bar):
		if not health_changed.is_connected(_on_health_changed_for_bar):
			health_changed.connect(_on_health_changed_for_bar)
		_update_health_bar()


func _on_health_changed_for_bar(current_hp: float, max_hp_val: float) -> void:
	_update_health_bar_values(current_hp, max_hp_val)


func _update_health_bar() -> void:
	_update_health_bar_values(hp, max_hp)


func _update_health_bar_values(current_hp: float, max_hp_val: float) -> void:
	if _health_bar == null or not is_instance_valid(_health_bar):
		return

	if _health_bar is ProgressBar and _health_bar.name == "SimpleHealthBar":
		var pb := _health_bar as ProgressBar
		pb.max_value = maxf(1.0, max_hp_val)
		pb.value = clampf(current_hp, 0.0, pb.max_value)
		pb.size = health_bar_size
		pb.position = health_bar_offset - (health_bar_size * 0.5)
		pb.z_index = ui_z_index
		return

	if _health_bar is Node2D:
		var bar_2d := _health_bar as Node2D
		bar_2d.position = health_bar_offset
		bar_2d.scale = health_bar_scale
		bar_2d.z_index = ui_z_index

	if _health_bar.has_method("set_health"):
		_health_bar.call("set_health", current_hp, max_hp_val)
	else:
		var bar_range := _health_bar.find_child("hp_bar", true, false) as Range
		if bar_range == null:
			for c in _health_bar.find_children("*", "Range", true, false):
				if c is Range:
					bar_range = c as Range
					break
		if bar_range:
			bar_range.min_value = 0.0
			bar_range.max_value = maxf(1.0, max_hp_val)
			bar_range.value = clampf(current_hp, 0.0, bar_range.max_value)


func _setup_mobile_hud() -> void:
	if not mobile_hud:
		for hud_name in ["mobile_hud", "MobileHud", "HUD", "Hud"]:
			var found_child := get_node_or_null(hud_name)
			if found_child is CanvasLayer:
				mobile_hud = found_child
				break

	if not mobile_hud and get_tree() and get_tree().current_scene:
		var grouped := get_tree().get_nodes_in_group("mobile_hud")
		if not grouped.is_empty() and grouped[0] is CanvasLayer:
			mobile_hud = grouped[0] as CanvasLayer
		else:
			for candidate_name in ["mobile_hud", "MobileHud", "HUD", "Hud"]:
				var scene_hud := get_tree().current_scene.find_child(candidate_name, true, false)
				if scene_hud is CanvasLayer:
					mobile_hud = scene_hud
					break

	if not mobile_hud and mobile_hud_scene == null:
		for candidate_path in HUD_SCENE_PATHS:
			if ResourceLoader.exists(candidate_path):
				var loaded := ResourceLoader.load(candidate_path)
				if loaded is PackedScene:
					mobile_hud_scene = loaded as PackedScene
					break

	if not mobile_hud and mobile_hud_scene:
		var inst := mobile_hud_scene.instantiate()
		if inst is CanvasLayer:
			mobile_hud = inst

	if mobile_hud:
		mobile_hud.visible = true
		mobile_hud.layer = maxi(10, mobile_hud.layer)
		if mobile_hud.get_parent() == null:
			var parent_target: Node = get_tree().current_scene if (get_tree() and get_tree().current_scene) else self
			parent_target.add_child.call_deferred(mobile_hud)
		if mobile_hud.has_method("set_player"):
			mobile_hud.set_player(self)
		if mobile_hud.has_method("set_skill_labels"):
			mobile_hud.call("set_skill_labels", get_hud_skill_labels())


func _find_training_ground_layer() -> Node2D:
	if not camera_parent_path.is_empty():
		var assigned := get_node_or_null(camera_parent_path)
		if assigned is Node2D and assigned != camera:
			return assigned as Node2D

	var root := get_tree().current_scene if get_tree() else null
	if root:
		if String(root.name).to_lower() == "training_ground" and root is Node2D and root != camera:
			return root as Node2D
		var found := root.find_child("training_ground", true, false)
		if found is Node2D and found != camera:
			return found as Node2D

	var p := get_parent()
	while p:
		if String(p.name).to_lower() == "training_ground" and p is Node2D and p != camera:
			return p as Node2D
		p = p.get_parent()

	return null


func _get_training_ground_world_rect() -> Rect2:
	var layer := _find_training_ground_layer()
	if not layer or not is_instance_valid(layer):
		return Rect2()

	if layer is TileMapLayer:
		var tml := layer as TileMapLayer
		var used := tml.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			var tile_sz := Vector2(16, 16)
			if tml.tile_set:
				tile_sz = Vector2(tml.tile_set.tile_size)
			var p1 := tml.to_global(Vector2(used.position) * tile_sz)
			var p2 := tml.to_global(Vector2(used.end) * tile_sz)
			return Rect2(Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y)), Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y)))

	return Rect2()


func _apply_camera_bounds_to_training_ground() -> void:
	if not camera or not is_instance_valid(camera):
		return
	var rect := _get_training_ground_world_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return

	camera.limit_left = int(floor(rect.position.x))
	camera.limit_top = int(floor(rect.position.y))
	camera.limit_right = int(ceil(rect.end.x))
	camera.limit_bottom = int(ceil(rect.end.y))


func _setup_camera_on_training_ground() -> void:
	if not camera or not is_instance_valid(camera):
		return

	camera.enabled = true
	_apply_camera_bounds_to_training_ground()

	var target_layer := _find_training_ground_layer()
	if not target_layer or not is_instance_valid(target_layer) or target_layer == camera:
		_camera_target_parent = null
		return

	_camera_target_parent = target_layer
	if camera.get_parent() == target_layer:
		camera.global_position = global_position
		return

	if not _camera_reparent_pending:
		_camera_reparent_pending = true
		call_deferred("_apply_camera_reparent", target_layer)


func _apply_camera_reparent(target_layer: Node2D) -> void:
	_camera_reparent_pending = false
	if not camera or not is_instance_valid(camera):
		return
	if not target_layer or not is_instance_valid(target_layer) or not target_layer.is_inside_tree():
		return
	if target_layer == camera or camera.is_ancestor_of(target_layer):
		return

	var current_parent := camera.get_parent()
	if current_parent != target_layer:
		if current_parent and is_instance_valid(current_parent):
			current_parent.remove_child(camera)
		if camera.get_parent() == null and target_layer != camera:
			target_layer.add_child(camera)
			camera.owner = null

	if camera.get_parent() != camera:
		camera.enabled = true
		_apply_camera_bounds_to_training_ground()
		camera.global_position = global_position


func _sync_camera_position() -> void:
	if not camera or not is_instance_valid(camera):
		return
	if camera.get_parent() == camera:
		return
	if not _camera_target_parent or not is_instance_valid(_camera_target_parent):
		_setup_camera_on_training_ground()
	else:
		_apply_camera_bounds_to_training_ground()
	if _camera_target_parent and is_instance_valid(_camera_target_parent) and camera.get_parent() == _camera_target_parent:
		camera.global_position = global_position


func _get_character_half_extents() -> Vector2:
	var half := Vector2(16.0, 24.0)

	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape:
		if col.shape is RectangleShape2D:
			var r := col.shape as RectangleShape2D
			half = half.max(r.size * 0.5 * col.global_scale.abs())
		elif col.shape is CircleShape2D:
			var c := col.shape as CircleShape2D
			var rad := c.radius * maxf(col.global_scale.x, col.global_scale.y)
			half = half.max(Vector2(rad, rad))
		elif col.shape is CapsuleShape2D:
			var cap := col.shape as CapsuleShape2D
			var rx := cap.radius * absf(col.global_scale.x)
			var ry := maxf(cap.radius, cap.height * 0.5) * absf(col.global_scale.y)
			half = half.max(Vector2(rx, ry))

	if anim and anim.sprite_frames and not anim.animation.is_empty() and anim.sprite_frames.has_animation(anim.animation):
		var frame_idx := clampi(anim.frame, 0, maxi(0, anim.sprite_frames.get_frame_count(anim.animation) - 1))
		var tex := anim.sprite_frames.get_frame_texture(anim.animation, frame_idx)
		if tex:
			var tex_sz := tex.get_size() * anim.global_scale.abs()
			half = half.max(tex_sz * 0.5)

	return half


func _clamp_inside_training_ground() -> void:
	if not clamp_inside_training_ground:
		return
	var rect := _get_training_ground_world_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return

	var half := _get_character_half_extents()
	var pad := maxf(0.0, boundary_margin)
	var min_x := rect.position.x + half.x + pad
	var max_x := rect.end.x - half.x - pad
	var min_y := rect.position.y + half.y + pad
	var max_y := rect.end.y - half.y - pad

	if min_x > max_x:
		var mid_x := (rect.position.x + rect.end.x) * 0.5
		min_x = mid_x
		max_x = mid_x

	if min_y > max_y:
		var mid_y := (rect.position.y + rect.end.y) * 0.5
		min_y = mid_y
		max_y = mid_y

	global_position = Vector2(
		clampf(global_position.x, min_x, max_x),
		clampf(global_position.y, min_y, max_y)
	)


func _update_depth_z_index() -> void:
	var ground := _find_training_ground_layer()
	if ground and is_instance_valid(ground):
		ground.z_index = ground_z_index

	var my_y := global_position.y + y_sort_offset
	var reference_y: float = my_y
	var has_target := false
	var nearest_dist := INF

	var pools: Array = []
	if not training_dummy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(training_dummy_group))
	if not enemy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(enemy_group))

	for node in pools:
		if node is Node2D and is_instance_valid(node) and node != self:
			var n2d := node as Node2D
			var d := global_position.distance_to(n2d.global_position)
			if d < nearest_dist:
				nearest_dist = d
				reference_y = n2d.global_position.y
				has_target = true

	if has_target:
		if my_y < reference_y:
			z_index = back_z_index
			_set_targets_z_index(front_z_index)
		else:
			z_index = front_z_index
			_set_targets_z_index(back_z_index)
	else:
		z_index = back_z_index

	if anim:
		anim.z_index = 0


func _set_targets_z_index(target_z: int) -> void:
	var seen: Dictionary = {}
	var pools: Array = []
	if not training_dummy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(training_dummy_group))
	if not enemy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(enemy_group))

	for node in pools:
		if not (node is Node2D) or not is_instance_valid(node) or node == self:
			continue
		var n2d := node as Node2D
		var nid := n2d.get_instance_id()
		if seen.has(nid):
			continue
		seen[nid] = true
		if n2d.has_method("set_depth_z_index"):
			n2d.call("set_depth_z_index", target_z)
		elif n2d is CanvasItem:
			(n2d as CanvasItem).z_index = target_z


func _spawn_damage_label(amount: float, is_crit: bool, action_name: String, hit_position: Vector2, status_effect: Dictionary = {}) -> void:
	_ensure_damage_label_scene()
	if damage_label_scene == null:
		return
	var inst := damage_label_scene.instantiate()
	if not (inst is Node2D):
		return
	var lbl := inst as Node2D
	var parent_node: Node = get_tree().current_scene if (get_tree() and get_tree().current_scene) else get_parent()
	if parent_node:
		parent_node.add_child(lbl)
	lbl.global_position = hit_position + damage_label_offset

	if lbl.has_method("show_damage"):
		if amount > 0.0:
			lbl.call("show_damage", amount, is_crit, action_name, "")
		elif not status_effect.is_empty():
			var eff_text := str(status_effect.get("type", "")).to_upper()
			if not eff_text.is_empty():
				lbl.call("show_damage", 0.0, false, action_name, eff_text)


func _on_attack_hit_detected(action_name: String, _target: Node, damage: float, status_effect: Dictionary, hit_position: Vector2) -> void:
	if damage <= 0.0 and status_effect.is_empty():
		return
	_spawn_damage_label(damage, false, action_name, hit_position, status_effect)


func take_damage(amount: float, _payload: Dictionary = {}) -> void:
	if amount <= 0.0 or is_dead or hp <= 0.0:
		return

	hp = maxf(0.0, hp - amount)
	_spawn_damage_label(amount, false, "incoming_damage", global_position, {})
	_update_health_bar()
	health_changed.emit(hp, max_hp)

	if hp <= 0.0:
		_trigger_death()
	else:
		_trigger_hurt()


func apply_damage(amount: float) -> void:
	take_damage(amount, {})


func heal(amount: float) -> void:
	if amount <= 0.0 or is_dead or hp <= 0.0:
		return
	var prev_hp := hp
	hp = minf(max_hp, hp + amount)
	var actual_healed := hp - prev_hp
	if actual_healed > 0.0:
		_spawn_buff_heal_label("heal", actual_healed, "")
	_update_health_bar()
	health_changed.emit(hp, max_hp)


func _trigger_hurt() -> void:
	if is_dead:
		return
	var hurt_anim := "axe_maiden_hurt_%s" % facing_dir
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(hurt_anim):
		is_acting = true
		anim.speed_scale = maxf(0.1, action_anim_speed_scale)
		anim.play(hurt_anim)


func _trigger_death() -> void:
	if is_dead:
		return
	is_dead = true
	is_acting = true
	velocity = Vector2.ZERO
	_normal_button_held = false
	_normal_button_hold_time = 0.0
	_hold_attack_fired = false

	var death_anim := "axe_maiden_death_%s" % facing_dir
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(death_anim):
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
		anim.play(death_anim)


func _process(delta: float) -> void:
	_tick_skill_cooldowns(delta)
	_tick_normal_button_hold(delta)
	_clamp_inside_training_ground()
	_update_depth_z_index()
	_sync_camera_position()


func _tick_normal_button_hold(delta: float) -> void:
	if is_dead or not _normal_button_held:
		return
	_normal_button_hold_time += delta
	if not _hold_attack_fired and _normal_button_hold_time >= maxf(0.05, hold_attack_threshold):
		_hold_attack_fired = true
		trigger_hold_attack()


func _tick_skill_cooldowns(delta: float) -> void:
	for idx in [1, 2, 3, 4, 5]:
		var rem: float = float(_skill_cooldowns_remaining.get(idx, 0.0))
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			_skill_cooldowns_remaining[idx] = rem
			skill_cooldown_updated.emit(idx, rem, _get_skill_cooldown_duration(idx))


func _get_skill_cooldown_duration(skill_index: int) -> float:
	match skill_index:
		1:
			return maxf(0.0, skill_1_cooldown)
		2:
			return maxf(0.0, skill_2_cooldown)
		3:
			return maxf(0.0, skill_3_cooldown)
		4:
			return maxf(0.0, skill_4_cooldown)
		5:
			return maxf(0.0, skill_5_cooldown)
		_:
			return 0.0


func get_skill_cooldown_remaining(skill_index: int) -> float:
	return float(_skill_cooldowns_remaining.get(skill_index, 0.0))


func is_skill_ready(skill_index: int) -> bool:
	return get_skill_cooldown_remaining(skill_index) <= 0.0


func _start_skill_cooldown(skill_index: int) -> void:
	var dur := _get_skill_cooldown_duration(skill_index)
	if dur <= 0.0:
		return
	_skill_cooldowns_remaining[skill_index] = dur
	skill_cooldown_updated.emit(skill_index, dur, dur)


func _setup_last_frame_timer() -> void:
	_last_frame_hold_timer = Timer.new()
	_last_frame_hold_timer.name = "BasicAttackLastFrameTimer"
	_last_frame_hold_timer.one_shot = true
	_last_frame_hold_timer.timeout.connect(_on_last_frame_hold_timeout)
	add_child(_last_frame_hold_timer)


func _setup_action_recovery_timer() -> void:
	_action_recovery_timer = Timer.new()
	_action_recovery_timer.name = "ActionRecoveryTimer"
	_action_recovery_timer.one_shot = true
	_action_recovery_timer.timeout.connect(_on_action_recovery_timeout)
	add_child(_action_recovery_timer)


func _begin_action_recovery(override_seconds: float = -1.0) -> void:
	var delay := action_recovery_duration if override_seconds < 0.0 else override_seconds
	delay = clampf(delay, 0.05, 0.5)
	if _action_recovery_timer:
		_action_recovery_timer.start(delay)
	else:
		_finish_action_to_locomotion()


func _finish_action_to_locomotion() -> void:
	_holding_last_frame = false
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_pending_hold_attack.clear()
	_hold_attack_triggered_this_swing = false
	is_acting = false
	if is_dead:
		return
	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	if move_input.length() > 0.05:
		_play_locomotion("run" if move_input.length() >= run_threshold else "walk")
	else:
		_play_locomotion("idle")


func _on_action_recovery_timeout() -> void:
	_finish_action_to_locomotion()


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	move_input = _get_move_input()

	if is_acting or _holding_last_frame:
		if anim:
			anim.speed_scale = maxf(0.1, action_anim_speed_scale)
		velocity = velocity.move_toward(Vector2.ZERO, walk_speed * 12.0 * delta)
		move_and_slide()
		_clamp_inside_training_ground()
		_update_depth_z_index()
		_sync_camera_position()
		return

	if move_input.length() > 0.05:
		_update_facing(move_input)
		var is_running := move_input.length() >= run_threshold
		var current_speed := run_speed if is_running else walk_speed
		velocity = move_input.normalized() * current_speed
		_play_locomotion("run" if is_running else "walk")
	else:
		velocity = Vector2.ZERO
		_play_locomotion("idle")

	move_and_slide()
	_clamp_inside_training_ground()
	_update_depth_z_index()
	_sync_camera_position()


func _update_facing(vec: Vector2) -> void:
	if vec.length_squared() <= 0.0001:
		return
	var best_idx := 0
	var best_dot := -INF
	var norm_vec := vec.normalized()

	for i in range(DIRS_8.size()):
		var d := norm_vec.dot(DIRS_8[i].normalized())
		if d > best_dot:
			best_dot = d
			best_idx = i

	facing_dir = DIR_NAMES[best_idx]


func _is_valid_auto_aim_target(node: Node) -> bool:
	if node == null or not is_instance_valid(node) or node == self:
		return false
	if not (node is Node2D):
		return false
	var n2d := node as Node2D
	if not n2d.is_inside_tree():
		return false
	if "is_alive" in node and not bool(node.is_alive):
		return false
	if "hp" in node and float(node.hp) <= 0.0:
		return false
	if "health" in node and float(node.health) <= 0.0:
		return false
	return true


func _find_auto_aim_target(max_range: float = -1.0) -> Node2D:
	var effective_range := auto_aim_range
	if use_action_range_for_auto_aim and max_range > 0.0:
		effective_range = max_range

	var best_target: Node2D = null
	var best_dist := INF
	var seen_ids: Dictionary = {}

	var pools: Array = []
	if not enemy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(enemy_group))
	if auto_aim_include_training_dummy and not training_dummy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(training_dummy_group))

	for candidate in pools:
		if not _is_valid_auto_aim_target(candidate):
			continue
		var t2d := candidate as Node2D
		var tid := t2d.get_instance_id()
		if seen_ids.has(tid):
			continue
		seen_ids[tid] = true

		var dist := global_position.distance_to(t2d.global_position)
		if effective_range > 0.0 and dist > effective_range:
			continue
		if dist < best_dist:
			best_dist = dist
			best_target = t2d

	return best_target


func _apply_auto_aim_facing(action_range: float = -1.0) -> void:
	var current_move := _get_move_input()
	if current_move.length() > 0.05:
		_update_facing(current_move)

	if not auto_aim:
		return

	var target := _find_auto_aim_target(action_range)
	if target != null and is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length_squared() > 0.0001:
			_update_facing(to_target)


func _get_facing_vector() -> Vector2:
	var idx := DIR_NAMES.find(facing_dir)
	if idx >= 0 and idx < DIRS_8.size():
		return DIRS_8[idx].normalized()
	return Vector2(0, 1)


func _play_locomotion(state: String) -> void:
	if is_acting or _holding_last_frame or is_dead:
		return
	if not anim or not anim.sprite_frames:
		return

	anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	var anim_name := "axe_maiden_%s_%s" % [state, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		if anim.animation != anim_name or not anim.is_playing():
			anim.play(anim_name)


# --- Normal Attack Button (Click = Normal Attack, Hold = Normal Hold Attack) ---
func on_normal_attack_button_pressed() -> void:
	if is_dead:
		return
	_normal_button_held = true
	_normal_button_hold_time = 0.0
	_hold_attack_fired = false


func on_normal_attack_button_released() -> void:
	if is_dead:
		return
	var was_held := _normal_button_held
	var did_hold := _hold_attack_fired
	_normal_button_held = false
	_normal_button_hold_time = 0.0
	_hold_attack_fired = false

	if was_held and not did_hold:
		trigger_normal_attack()


func trigger_normal_attack() -> void:
	if is_acting or is_dead:
		return

	_apply_auto_aim_facing(normal_attack_range)
	var anim_name := "axe_maiden_normal_attack_%s" % facing_dir

	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(normal_attack_range)
		_apply_action_hits("normal_attack", fallback_pos, normal_attack_range, normal_attack_damage, {})
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_hold_attack.clear()
	_hold_attack_triggered_this_swing = false
	_normal_attack_triggered_this_swing = false
	_pending_normal_attack = {
		"anim_name": anim_name,
		"action_range": normal_attack_range,
		"damage_amount": normal_attack_damage
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_normal_attack()


func _get_normal_attack_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(NORMAL_ATTACK_TRIGGER_FRAMES.get(facing_dir, 9))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_normal_attack() -> void:
	if _normal_attack_triggered_this_swing or _pending_normal_attack.is_empty():
		return
	_normal_attack_triggered_this_swing = true

	var action_range := float(_pending_normal_attack.get("action_range", normal_attack_range))
	var damage_amount := float(_pending_normal_attack.get("damage_amount", normal_attack_damage))
	_pending_normal_attack.clear()

	var deploy_pos := _compute_deploy_position(action_range)
	_apply_action_hits("normal_attack", deploy_pos, action_range, damage_amount, {})


func trigger_hold_attack() -> void:
	if is_acting or is_dead:
		return

	_apply_auto_aim_facing(normal_hold_range)
	var anim_name := "axe_maiden_normal_hold_attack_%s" % facing_dir

	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(normal_hold_range)
		_apply_action_hits("normal_hold_attack", fallback_pos, normal_hold_range, normal_hold_damage, {})
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_hold_attack_triggered_this_swing = false
	_pending_hold_attack = {
		"anim_name": anim_name,
		"action_range": normal_hold_range,
		"damage_amount": normal_hold_damage
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_hold_attack()


func _get_normal_hold_attack_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(NORMAL_HOLD_ATTACK_TRIGGER_FRAMES.get(facing_dir, 8))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_hold_attack() -> void:
	if _hold_attack_triggered_this_swing or _pending_hold_attack.is_empty():
		return
	_hold_attack_triggered_this_swing = true

	var action_range := float(_pending_hold_attack.get("action_range", normal_hold_range))
	var damage_amount := float(_pending_hold_attack.get("damage_amount", normal_hold_damage))
	_pending_hold_attack.clear()

	var deploy_pos := _compute_deploy_position(action_range)
	_apply_action_hits("normal_hold_attack", deploy_pos, action_range, damage_amount, {})


# --- Skills 1 to 5 ---
func trigger_skill_1() -> void:
	if is_acting or is_dead or not is_skill_ready(1):
		return
	_start_action("skill_1", 0.0, 0.0, {})
	_start_skill_cooldown(1)


func trigger_skill_2() -> void:
	if is_acting or is_dead or not is_skill_ready(2):
		return
	_start_action("skill_2", 0.0, 0.0, {})
	_start_skill_cooldown(2)


func trigger_skill_3() -> void:
	if is_acting or is_dead or not is_skill_ready(3):
		return
	_start_action("skill_3", 0.0, 0.0, {})
	_start_skill_cooldown(3)


func trigger_skill_4() -> void:
	if is_acting or is_dead or not is_skill_ready(4):
		return
	_start_action("skill_4", 0.0, 0.0, {})
	_start_skill_cooldown(4)


func trigger_skill_5() -> void:
	if is_acting or is_dead or not is_skill_ready(5):
		return
	_start_action("skill_5", 0.0, 0.0, {})
	_start_skill_cooldown(5)


func _compute_deploy_position(action_range: float) -> Vector2:
	var dir_vec := _get_facing_vector()
	var effective_dist := minf(action_range, 72.0) if action_range > 0.0 else 32.0
	var default_deploy := global_position + (dir_vec * effective_dist)

	if not snap_deploy_to_enemy or action_range <= 0.0:
		return default_deploy

	var origin := global_position
	var best_pos := default_deploy
	var best_dist := INF

	for node in get_tree().get_nodes_in_group(enemy_group):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		var to_enemy := enemy.global_position - origin
		var dist := to_enemy.length()
		if dist <= action_range and dist > 0.0001 and dir_vec.dot(to_enemy.normalized()) >= -0.25:
			if dist < best_dist:
				best_dist = dist
				best_pos = enemy.global_position

	return best_pos


func _start_action(prefix: String, action_range: float, damage_amount: float, status_effect: Dictionary) -> bool:
	_apply_auto_aim_facing(action_range)

	var anim_name := "axe_maiden_%s_%s" % [prefix, facing_dir]
	var deploy_pos := _compute_deploy_position(action_range)

	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		_apply_action_hits(prefix, deploy_pos, action_range, damage_amount, status_effect)
		return false

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	if action_range > 0.0 or damage_amount > 0.0 or not status_effect.is_empty():
		_apply_action_hits(prefix, deploy_pos, action_range, damage_amount, status_effect)
	return true


func _on_anim_frame_changed() -> void:
	if not anim or not anim.sprite_frames or not is_acting:
		return

	if anim.animation.begins_with("axe_maiden_normal_attack_"):
		var trigger_frame := _get_normal_attack_trigger_frame(anim.animation)
		if not _normal_attack_triggered_this_swing and not _pending_normal_attack.is_empty() and anim.frame >= trigger_frame:
			_execute_pending_normal_attack()

		if not _holding_last_frame:
			var last_idx := anim.sprite_frames.get_frame_count(anim.animation) - 1
			if last_idx >= 0 and anim.frame == last_idx and normal_attack_last_frame_hold > 0.0:
				_holding_last_frame = true
				anim.pause()
				_last_frame_hold_timer.start(normal_attack_last_frame_hold)

	elif anim.animation.begins_with("axe_maiden_normal_hold_attack_"):
		var hold_trigger_frame := _get_normal_hold_attack_trigger_frame(anim.animation)
		if not _hold_attack_triggered_this_swing and not _pending_hold_attack.is_empty() and anim.frame >= hold_trigger_frame:
			_execute_pending_hold_attack()

		if not _holding_last_frame:
			var last_idx := anim.sprite_frames.get_frame_count(anim.animation) - 1
			if last_idx >= 0 and anim.frame == last_idx and normal_attack_last_frame_hold > 0.0:
				_holding_last_frame = true
				anim.pause()
				_last_frame_hold_timer.start(normal_attack_last_frame_hold)


func _on_last_frame_hold_timeout() -> void:
	_holding_last_frame = false
	_begin_action_recovery(0.08)


func _cancel_last_frame_hold() -> void:
	_holding_last_frame = false
	if _last_frame_hold_timer and not _last_frame_hold_timer.is_stopped():
		_last_frame_hold_timer.stop()


func _apply_action_hits(action_name: String, deploy_pos: Vector2, action_range: float, damage_amount: float, status_effect: Dictionary) -> void:
	var targets := _find_enemies_for_action(deploy_pos, action_range)
	for target in targets:
		if not is_instance_valid(target):
			continue
		var target_id := target.get_instance_id()
		if _hit_targets_in_current_action.has(target_id):
			continue
		_hit_targets_in_current_action[target_id] = true

		var payload := {
			"hit_id": _hit_instance_counter,
			"source": self,
			"source_name": String(name),
			"action": action_name,
			"target_id": target_id,
			"amount": float(damage_amount)
		}
		if damage_amount > 0.0:
			if target.has_method("take_damage"):
				target.call("take_damage", damage_amount, payload)
			elif target.has_method("apply_damage"):
				target.call("apply_damage", damage_amount)
			elif "hp" in target:
				target.hp = maxf(0.0, float(target.hp) - damage_amount)

		var hit_pos: Vector2 = target.global_position if target is Node2D else deploy_pos
		attack_hit_detected.emit(action_name, target, damage_amount, status_effect.duplicate(true), hit_pos)


func _find_enemies_for_action(deploy_pos: Vector2, action_range: float) -> Array[Node]:
	var results: Array[Node] = []
	if action_range <= 0.0:
		return results

	var seen_ids: Dictionary = {}
	var pools: Array = []
	if not enemy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(enemy_group))
	if not training_dummy_group.is_empty():
		pools.append_array(get_tree().get_nodes_in_group(training_dummy_group))

	for node in pools:
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		if enemy.global_position.distance_to(deploy_pos) <= action_range:
			var eid := enemy.get_instance_id()
			if not seen_ids.has(eid):
				seen_ids[eid] = true
				results.append(enemy)

	return results


func _on_animation_finished() -> void:
	if anim and anim.animation.begins_with("axe_maiden_normal_attack_") and not _normal_attack_triggered_this_swing:
		_execute_pending_normal_attack()
	elif anim and anim.animation.begins_with("axe_maiden_normal_hold_attack_") and not _hold_attack_triggered_this_swing:
		_execute_pending_hold_attack()

	if is_dead and anim and anim.animation.begins_with("axe_maiden_death_"):
		anim.pause()
		return
	if _holding_last_frame:
		return
	if is_acting:
		_begin_action_recovery()


func _get_move_input() -> Vector2:
	if mobile_hud and "output_vector" in mobile_hud:
		var hud_vec: Vector2 = mobile_hud.output_vector
		if hud_vec.length() > 0.0:
			return hud_vec

	if _has_all_move_actions():
		var custom_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if custom_vec.length() > 0.0:
			return custom_vec

	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


func _has_all_move_actions() -> bool:
	return (
		InputMap.has_action("move_left")
		and InputMap.has_action("move_right")
		and InputMap.has_action("move_up")
		and InputMap.has_action("move_down")
	)
