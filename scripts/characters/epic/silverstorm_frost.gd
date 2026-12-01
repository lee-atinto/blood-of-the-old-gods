extends CharacterBody2D

signal attack_hit_detected(action_name: String, target: Node, damage: float, status_effect: Dictionary, hit_position: Vector2)
signal status_applied(target: Node, effect_name: String, duration: float)
signal health_changed(current_hp: float, max_hp: float)
signal shield_changed(current_shield: float, max_shield: float)
signal attack_boost_changed(multiplier: float, remaining: float)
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
	"east": 8,
	"north": 10,
	"north_east": 11,
	"north_west": 11,
	"south": 11,
	"south_east": 11,
	"south_west": 10,
	"west": 11
}

const SKILL_1_TRIGGER_FRAMES: Dictionary = {
	"east": 8,
	"north": 5,
	"north_east": 8,
	"north_west": 7,
	"south": 10,
	"south_east": 8,
	"south_west": 7,
	"west": 16
}

const SKILL_2_TRIGGER_FRAMES: Dictionary = {
	"east": 5,
	"north": 6,
	"north_east": 7,
	"north_west": 7,
	"south": 7,
	"south_east": 7,
	"south_west": 7,
	"west": 6
}

const SKILL_3_TRIGGER_FRAMES: Dictionary = {
	"east": 12,
	"north": 8,
	"north_east": 7,
	"north_west": 11,
	"south": 12,
	"south_east": 12,
	"south_west": 7,
	"west": 12
}

const SKILL_4_TRIGGER_FRAMES: Dictionary = {
	"east": 5,
	"north": 8,
	"north_east": 11,
	"north_west": 8,
	"south": 5,
	"south_east": 4,
	"south_west": 8,
	"west": 8
}

const SKILL_2_VFX_OFFSET := Vector2(21.0, -8.0)

@export var silverstorm_frost_data: Resource
@export var damage_label_scene: PackedScene
@export var buff_heal_label_scene: PackedScene
@export var health_bar_scene: PackedScene

@export var walk_speed := 140.0
@export var vfx_distance := 32.0
@export var vfx_fade_duration := 0.14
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
@export var vfx_z_index := 3
@export var y_sort_offset := 0.0

@export_group("Health Bar & Feedback Labels")
@export var max_hp := 100.0
@export var health_bar_offset := Vector2(0.0, -44.0)
@export var health_bar_size := Vector2(54.0, 7.0)
@export var health_bar_scale := Vector2.ONE
@export var damage_label_offset := Vector2(0.0, -28.0)
@export var buff_heal_label_offset := Vector2(0.0, -34.0)

@export_group("Normal Attack")
@export var normal_attack_range := 90.0
@export var normal_attack_damage := 25.0
@export var normal_attack_last_frame_hold := 0.0

@export_group("Skill 1 - Shield")
@export var skill_1_range := 0.0
@export var skill_1_shield_amount := 35.0
@export var skill_1_shield_cooldown := 20.0
@export var skill_1_cooldown := 25.0

@export_group("Skill 2 - Shield, Reflect & Slow")
@export var skill_2_range := 160.0
@export var skill_2_shield_amount := 20.0
@export var skill_2_shield_cooldown := 15.0
@export var skill_2_vfx_scale := 2.0
@export var skill_2_reflect_damage := 15.0
@export var skill_2_slow_amount := 25.0
@export var skill_2_slow_duration := 4.0
@export var skill_2_cooldown := 35.0

@export_group("Skill 3 - Attack Boost & Slow Synergy")
@export var skill_3_range := 220.0
@export var skill_3_vfx_scale := 2.0
@export var skill_3_attack_boost_percent := 3.0
@export var skill_3_attack_boost_duration := 30.0
@export var skill_3_hits_per_slow_enemy := 2
@export var skill_3_cooldown := 30.0

@export_group("Skill 4 - Large Area Damage & Slow")
@export var skill_4_area_radius := 240.0
@export var skill_4_vfx_scale := 6.0
@export var skill_4_damage := 200.0
@export var skill_4_slow_amount := 30.0
@export var skill_4_slow_duration := 5.0
@export var skill_4_cooldown := 60.0

# Kapag nagdagdag ka na ng silverstorm_frost_run_<dir> sa SpriteFrames, i-uncomment ang 2 @export sa ibaba:
# @export var run_speed := 280.0
# @export var run_threshold := 0.75
@export var mobile_hud: CanvasLayer
@export var mobile_hud_scene: PackedScene

@onready var anim: AnimatedSprite2D = get_node_or_null("silverstorm_frost") as AnimatedSprite2D
@onready var vfx_anim: AnimatedSprite2D = get_node_or_null("vfx") as AnimatedSprite2D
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
var move_input := Vector2.ZERO
var hp := 100.0
var shield := 0.0
var max_shield := 0.0

var _health_bar: Node = null
var _camera_target_parent: Node2D = null
var _camera_reparent_pending := false
var _vfx_base_pos := Vector2.ZERO
var _vfx_base_scale := Vector2.ONE
var _vfx_tween: Tween = null
var _last_frame_hold_timer: Timer = null
var _action_recovery_timer: Timer = null
var _holding_last_frame := false
var _hit_instance_counter := 0
var _hit_targets_in_current_action: Dictionary = {}
var _pending_normal_attack: Dictionary = {}
var _normal_attack_triggered_this_swing := false
var _pending_skill_1: Dictionary = {}
var _skill_1_triggered_this_cast := false
var _pending_skill_2: Dictionary = {}
var _skill_2_triggered_this_cast := false
var _pending_skill_3: Dictionary = {}
var _skill_3_triggered_this_cast := false
var _pending_skill_4: Dictionary = {}
var _skill_4_triggered_this_cast := false

var _skill_1_shield_cd_rem := 0.0
var _skill_2_shield_cd_rem := 0.0
var _skill_2_shield_active := false
var _attack_boost_rem := 0.0

var _skill_cooldowns_remaining: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
	4: 0.0
}


func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

	_apply_silverstorm_frost_data()

	y_sort_enabled = true
	_update_depth_z_index()

	if camera:
		camera.enabled = true
	call_deferred("_setup_camera_on_training_ground")

	max_hp = maxf(1.0, max_hp)
	hp = max_hp

	_ensure_damage_label_scene()
	_ensure_buff_heal_label_scene()
	_setup_health_bar()
	_update_health_bar()

	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)

	if vfx_anim:
		_vfx_base_pos = vfx_anim.position
		_vfx_base_scale = vfx_anim.scale
		vfx_anim.z_index = vfx_z_index
		vfx_anim.top_level = false
		vfx_anim.visible = false

	_setup_last_frame_timer()
	_setup_action_recovery_timer()

	if anim:
		if not anim.frame_changed.is_connected(_on_anim_frame_changed):
			anim.frame_changed.connect(_on_anim_frame_changed)
		if not anim.animation_finished.is_connected(_on_animation_finished):
			anim.animation_finished.connect(_on_animation_finished)

	if vfx_anim and not vfx_anim.animation_finished.is_connected(_on_vfx_animation_finished):
		vfx_anim.animation_finished.connect(_on_vfx_animation_finished)

	if not attack_hit_detected.is_connected(_on_attack_hit_detected):
		attack_hit_detected.connect(_on_attack_hit_detected)

	_setup_mobile_hud()
	health_changed.emit(hp, max_hp)
	_play_locomotion("idle")


func _apply_silverstorm_frost_data() -> void:
	if silverstorm_frost_data == null:
		return

	if "max_hp" in silverstorm_frost_data:
		max_hp = float(silverstorm_frost_data.max_hp)
	if "walk_speed" in silverstorm_frost_data:
		walk_speed = float(silverstorm_frost_data.walk_speed)
	if "snap_deploy_to_enemy" in silverstorm_frost_data:
		snap_deploy_to_enemy = bool(silverstorm_frost_data.snap_deploy_to_enemy)

	if "normal_attack_range" in silverstorm_frost_data:
		normal_attack_range = float(silverstorm_frost_data.normal_attack_range)
	if "normal_attack_damage" in silverstorm_frost_data:
		normal_attack_damage = float(silverstorm_frost_data.normal_attack_damage)
	if "normal_attack_last_frame_hold" in silverstorm_frost_data:
		normal_attack_last_frame_hold = float(silverstorm_frost_data.normal_attack_last_frame_hold)

	if "skill_1_range" in silverstorm_frost_data:
		skill_1_range = float(silverstorm_frost_data.skill_1_range)
	if "skill_1_shield_amount" in silverstorm_frost_data:
		skill_1_shield_amount = float(silverstorm_frost_data.skill_1_shield_amount)
	if "skill_1_shield_cooldown" in silverstorm_frost_data:
		skill_1_shield_cooldown = float(silverstorm_frost_data.skill_1_shield_cooldown)
	if "skill_1_cooldown" in silverstorm_frost_data:
		skill_1_cooldown = float(silverstorm_frost_data.skill_1_cooldown)

	if "skill_2_range" in silverstorm_frost_data:
		skill_2_range = float(silverstorm_frost_data.skill_2_range)
	if "skill_2_shield_amount" in silverstorm_frost_data:
		skill_2_shield_amount = float(silverstorm_frost_data.skill_2_shield_amount)
	if "skill_2_shield_cooldown" in silverstorm_frost_data:
		skill_2_shield_cooldown = float(silverstorm_frost_data.skill_2_shield_cooldown)
	if "skill_2_vfx_scale" in silverstorm_frost_data:
		skill_2_vfx_scale = float(silverstorm_frost_data.skill_2_vfx_scale)
	if "skill_2_reflect_damage" in silverstorm_frost_data:
		skill_2_reflect_damage = float(silverstorm_frost_data.skill_2_reflect_damage)
	if "skill_2_slow_amount" in silverstorm_frost_data:
		skill_2_slow_amount = float(silverstorm_frost_data.skill_2_slow_amount)
	if "skill_2_slow_duration" in silverstorm_frost_data:
		skill_2_slow_duration = float(silverstorm_frost_data.skill_2_slow_duration)
	if "skill_2_cooldown" in silverstorm_frost_data:
		skill_2_cooldown = float(silverstorm_frost_data.skill_2_cooldown)

	if "skill_3_range" in silverstorm_frost_data:
		skill_3_range = float(silverstorm_frost_data.skill_3_range)
	if "skill_3_vfx_scale" in silverstorm_frost_data:
		skill_3_vfx_scale = float(silverstorm_frost_data.skill_3_vfx_scale)
	if "skill_3_attack_boost_percent" in silverstorm_frost_data:
		skill_3_attack_boost_percent = float(silverstorm_frost_data.skill_3_attack_boost_percent)
	if "skill_3_attack_boost_duration" in silverstorm_frost_data:
		skill_3_attack_boost_duration = float(silverstorm_frost_data.skill_3_attack_boost_duration)
	if "skill_3_hits_per_slow_enemy" in silverstorm_frost_data:
		skill_3_hits_per_slow_enemy = int(silverstorm_frost_data.skill_3_hits_per_slow_enemy)
	if "skill_3_cooldown" in silverstorm_frost_data:
		skill_3_cooldown = float(silverstorm_frost_data.skill_3_cooldown)

	if "skill_4_area_radius" in silverstorm_frost_data:
		skill_4_area_radius = float(silverstorm_frost_data.skill_4_area_radius)
	if "skill_4_vfx_scale" in silverstorm_frost_data:
		skill_4_vfx_scale = float(silverstorm_frost_data.skill_4_vfx_scale)
	if "skill_4_damage" in silverstorm_frost_data:
		skill_4_damage = float(silverstorm_frost_data.skill_4_damage)
	if "skill_4_slow_amount" in silverstorm_frost_data:
		skill_4_slow_amount = float(silverstorm_frost_data.skill_4_slow_amount)
	if "skill_4_slow_duration" in silverstorm_frost_data:
		skill_4_slow_duration = float(silverstorm_frost_data.skill_4_slow_duration)
	if "skill_4_cooldown" in silverstorm_frost_data:
		skill_4_cooldown = float(silverstorm_frost_data.skill_4_cooldown)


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
		"shield":
			if lbl.has_method("show_shield"):
				lbl.call("show_shield", amount, text if not text.is_empty() else "SHIELD")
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
		pb.z_index = vfx_z_index
		return

	if _health_bar is Node2D:
		var bar_2d := _health_bar as Node2D
		bar_2d.position = health_bar_offset
		bar_2d.scale = health_bar_scale
		bar_2d.z_index = vfx_z_index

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
	if vfx_anim:
		vfx_anim.z_index = vfx_z_index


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


func get_attack_multiplier() -> float:
	if _attack_boost_rem > 0.0:
		return 1.0 + (skill_3_attack_boost_percent / 100.0)
	return 1.0


func _add_shield(amount: float, grant_skill_2_reflect: bool = false) -> void:
	if amount <= 0.0:
		return
	shield += amount
	max_shield = maxf(max_shield, shield)
	if grant_skill_2_reflect:
		_skill_2_shield_active = true
	_spawn_buff_heal_label("shield", amount, "SHIELD")
	shield_changed.emit(shield, max_shield)


func take_damage(amount: float, payload: Dictionary = {}) -> void:
	if amount <= 0.0 or hp <= 0.0:
		return

	var remaining_dmg := amount
	if shield > 0.0:
		var absorbed := minf(shield, remaining_dmg)
		shield = maxf(0.0, shield - absorbed)
		remaining_dmg -= absorbed
		if shield <= 0.0:
			max_shield = 0.0
			_skill_2_shield_active = false
		shield_changed.emit(shield, max_shield)

		if _skill_2_shield_active:
			var attacker: Node = payload.get("source") as Node
			if attacker and is_instance_valid(attacker) and attacker != self:
				_apply_skill_2_reflect_and_slow(attacker)

	if remaining_dmg > 0.0:
		hp = maxf(0.0, hp - remaining_dmg)
		_spawn_damage_label(remaining_dmg, false, "incoming_damage", global_position, {})
		_update_health_bar()
		health_changed.emit(hp, max_hp)


func on_enemy_attacked_while_shielded(attacker: Node) -> void:
	if shield > 0.0 and _skill_2_shield_active and attacker and is_instance_valid(attacker) and attacker != self:
		_apply_skill_2_reflect_and_slow(attacker)


func _apply_skill_2_reflect_and_slow(attacker: Node) -> void:
	if skill_2_reflect_damage > 0.0:
		var reflect_payload := _create_separate_damage_payload("skill_2_reflect", skill_2_reflect_damage, attacker)
		_deliver_damage_to_target(attacker, reflect_payload)

	_deliver_status_to_target(attacker, {
		"type": "slow",
		"amount": skill_2_slow_amount,
		"slow_amount": skill_2_slow_amount,
		"duration": skill_2_slow_duration
	})


func apply_damage(amount: float) -> void:
	take_damage(amount, {})


func heal(amount: float) -> void:
	if amount <= 0.0 or hp <= 0.0:
		return
	var prev_hp := hp
	hp = minf(max_hp, hp + amount)
	var actual_healed := hp - prev_hp
	if actual_healed > 0.0:
		_spawn_buff_heal_label("heal", actual_healed, "")
	_update_health_bar()
	health_changed.emit(hp, max_hp)


func _process(delta: float) -> void:
	_tick_skill_cooldowns(delta)
	_tick_buffs(delta)
	_clamp_inside_training_ground()
	_update_depth_z_index()
	_sync_camera_position()


func _tick_buffs(delta: float) -> void:
	if _skill_1_shield_cd_rem > 0.0:
		_skill_1_shield_cd_rem = maxf(0.0, _skill_1_shield_cd_rem - delta)
	if _skill_2_shield_cd_rem > 0.0:
		_skill_2_shield_cd_rem = maxf(0.0, _skill_2_shield_cd_rem - delta)

	if _attack_boost_rem > 0.0:
		_attack_boost_rem = maxf(0.0, _attack_boost_rem - delta)
		attack_boost_changed.emit(get_attack_multiplier(), _attack_boost_rem)
		if _attack_boost_rem <= 0.0:
			attack_boost_changed.emit(1.0, 0.0)


func _tick_skill_cooldowns(delta: float) -> void:
	for idx in [1, 2, 3, 4]:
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
	_last_frame_hold_timer.name = "NormalAttackLastFrameTimer"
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
	_pending_skill_1.clear()
	_skill_1_triggered_this_cast = false
	_pending_skill_2.clear()
	_skill_2_triggered_this_cast = false
	_pending_skill_3.clear()
	_skill_3_triggered_this_cast = false
	_pending_skill_4.clear()
	_skill_4_triggered_this_cast = false
	is_acting = false
	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	if move_input.length() > 0.05:
		# Kapag may run animation na:
		# _play_locomotion("run" if move_input.length() >= run_threshold else "walk")
		_play_locomotion("walk")
	else:
		_play_locomotion("idle")


func _on_action_recovery_timeout() -> void:
	_finish_action_to_locomotion()


func _physics_process(delta: float) -> void:
	move_input = _get_move_input()

	if is_acting or _holding_last_frame:
		# Tapusin muna nang buo ang skill/action animation (naka-action_anim_speed_scale)
		# bago bumalik sa walk, idle, o run.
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

		# Kapag nagdagdag ka na ng silverstorm_frost_run_<dir> sa SpriteFrames:
		# 1. I-uncomment ang run_speed at run_threshold sa taas.
		# 2. I-uncomment ang 4 na linya sa ibaba at i-comment out ang velocity at _play_locomotion("walk").
		# var is_running := move_input.length() >= run_threshold
		# var current_speed := run_speed if is_running else walk_speed
		# velocity = move_input.normalized() * current_speed
		# _play_locomotion("run" if is_running else "walk")
		velocity = move_input.normalized() * walk_speed
		_play_locomotion("walk")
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
	if is_acting or _holding_last_frame:
		return
	if not anim or not anim.sprite_frames:
		return

	anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	var anim_name := "silverstorm_frost_%s_%s" % [state, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		if anim.animation != anim_name or not anim.is_playing():
			anim.play(anim_name)


func trigger_normal_attack() -> void:
	if is_acting:
		return

	_apply_auto_aim_facing(normal_attack_range)

	var scaled_dmg := normal_attack_damage * get_attack_multiplier()
	if not anim or not anim.sprite_frames:
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(normal_attack_range, false)
		_play_vfx_at("vfx_normal_attack", fallback_pos, -1.0, 1.0)
		_apply_action_hits("normal_attack", fallback_pos, normal_attack_range, scaled_dmg, {}, normal_attack_range, false)
		return

	var anim_name := "silverstorm_frost_normal_attack_%s" % facing_dir
	if not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(normal_attack_range, false)
		_play_vfx_at("vfx_normal_attack", fallback_pos, -1.0, 1.0)
		_apply_action_hits("normal_attack", fallback_pos, normal_attack_range, scaled_dmg, {}, normal_attack_range, false)
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_skill_1.clear()
	_skill_1_triggered_this_cast = false
	_pending_skill_2.clear()
	_skill_2_triggered_this_cast = false
	_pending_skill_3.clear()
	_skill_3_triggered_this_cast = false
	_pending_skill_4.clear()
	_skill_4_triggered_this_cast = false
	_normal_attack_triggered_this_swing = false
	_pending_normal_attack = {
		"anim_name": anim_name,
		"vfx_anim_name": "vfx_normal_attack",
		"action_range": normal_attack_range,
		"damage_amount": scaled_dmg,
		"vfx_stay_override": -1.0,
		"vfx_scale_mult": 1.0,
		"hit_radius_override": normal_attack_range,
		"use_center_area": false
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_normal_attack()


func _get_normal_attack_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(NORMAL_ATTACK_TRIGGER_FRAMES.get(facing_dir, 11))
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

	var vfx_anim_name := str(_pending_normal_attack.get("vfx_anim_name", "vfx_normal_attack"))
	var action_range := float(_pending_normal_attack.get("action_range", normal_attack_range))
	var damage_amount := float(_pending_normal_attack.get("damage_amount", normal_attack_damage * get_attack_multiplier()))
	var vfx_stay_override := float(_pending_normal_attack.get("vfx_stay_override", -1.0))
	var vfx_scale_mult := float(_pending_normal_attack.get("vfx_scale_mult", 1.0))
	var hit_radius_override := float(_pending_normal_attack.get("hit_radius_override", normal_attack_range))
	var use_center_area := bool(_pending_normal_attack.get("use_center_area", false))
	_pending_normal_attack.clear()

	var deploy_pos := _compute_deploy_position(action_range, use_center_area)
	_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
	_apply_action_hits("normal_attack", deploy_pos, action_range, damage_amount, {}, hit_radius_override, use_center_area)


func trigger_skill_1() -> void:
	if is_acting or not is_skill_ready(1):
		return

	_apply_auto_aim_facing(skill_1_range)

	if not anim or not anim.sprite_frames:
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_1_range, false)
		_play_vfx_at("vfx_skill_1", fallback_pos, -1.0, 1.0)
		_add_shield(skill_1_shield_amount, false)
		_skill_1_shield_cd_rem = maxf(0.0, skill_1_shield_cooldown)
		_start_skill_cooldown(1)
		return

	var anim_name := "silverstorm_frost_skill_1_%s" % facing_dir
	if not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_1_range, false)
		_play_vfx_at("vfx_skill_1", fallback_pos, -1.0, 1.0)
		_add_shield(skill_1_shield_amount, false)
		_skill_1_shield_cd_rem = maxf(0.0, skill_1_shield_cooldown)
		_start_skill_cooldown(1)
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_pending_skill_2.clear()
	_skill_2_triggered_this_cast = false
	_pending_skill_3.clear()
	_skill_3_triggered_this_cast = false
	_pending_skill_4.clear()
	_skill_4_triggered_this_cast = false
	_skill_1_triggered_this_cast = false
	_pending_skill_1 = {
		"anim_name": anim_name,
		"vfx_anim_name": "vfx_skill_1",
		"action_range": skill_1_range,
		"vfx_stay_override": -1.0,
		"vfx_scale_mult": 1.0,
		"use_center_area": false
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_skill_1()


func _get_skill_1_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(SKILL_1_TRIGGER_FRAMES.get(facing_dir, 8))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_skill_1() -> void:
	if _skill_1_triggered_this_cast or _pending_skill_1.is_empty():
		return
	_skill_1_triggered_this_cast = true

	var vfx_anim_name := str(_pending_skill_1.get("vfx_anim_name", "vfx_skill_1"))
	var action_range := float(_pending_skill_1.get("action_range", skill_1_range))
	var vfx_stay_override := float(_pending_skill_1.get("vfx_stay_override", -1.0))
	var vfx_scale_mult := float(_pending_skill_1.get("vfx_scale_mult", 1.0))
	var use_center_area := bool(_pending_skill_1.get("use_center_area", false))
	_pending_skill_1.clear()

	var deploy_pos := _compute_deploy_position(action_range, use_center_area)
	_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
	_add_shield(skill_1_shield_amount, false)
	_skill_1_shield_cd_rem = maxf(0.0, skill_1_shield_cooldown)
	_start_skill_cooldown(1)


func trigger_skill_2() -> void:
	if is_acting or not is_skill_ready(2):
		return

	_apply_auto_aim_facing(skill_2_range)

	if not anim or not anim.sprite_frames:
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_2_range, false) + SKILL_2_VFX_OFFSET
		_play_vfx_at("vfx_skill_2", fallback_pos, -1.0, skill_2_vfx_scale)
		_add_shield(skill_2_shield_amount, true)
		_skill_2_shield_cd_rem = maxf(0.0, skill_2_shield_cooldown)
		_start_skill_cooldown(2)
		return

	var anim_name := "silverstorm_frost_skill_2_%s" % facing_dir
	if not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_2_range, false) + SKILL_2_VFX_OFFSET
		_play_vfx_at("vfx_skill_2", fallback_pos, -1.0, skill_2_vfx_scale)
		_add_shield(skill_2_shield_amount, true)
		_skill_2_shield_cd_rem = maxf(0.0, skill_2_shield_cooldown)
		_start_skill_cooldown(2)
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_pending_skill_1.clear()
	_skill_1_triggered_this_cast = false
	_pending_skill_3.clear()
	_skill_3_triggered_this_cast = false
	_pending_skill_4.clear()
	_skill_4_triggered_this_cast = false
	_skill_2_triggered_this_cast = false
	_pending_skill_2 = {
		"anim_name": anim_name,
		"vfx_anim_name": "vfx_skill_2",
		"action_range": skill_2_range,
		"vfx_stay_override": -1.0,
		"vfx_scale_mult": skill_2_vfx_scale,
		"vfx_offset": SKILL_2_VFX_OFFSET,
		"use_center_area": false
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_skill_2()


func _get_skill_2_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(SKILL_2_TRIGGER_FRAMES.get(facing_dir, 7))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_skill_2() -> void:
	if _skill_2_triggered_this_cast or _pending_skill_2.is_empty():
		return
	_skill_2_triggered_this_cast = true

	var vfx_anim_name := str(_pending_skill_2.get("vfx_anim_name", "vfx_skill_2"))
	var action_range := float(_pending_skill_2.get("action_range", skill_2_range))
	var vfx_stay_override := float(_pending_skill_2.get("vfx_stay_override", -1.0))
	var vfx_scale_mult := float(_pending_skill_2.get("vfx_scale_mult", skill_2_vfx_scale))
	var vfx_offset: Vector2 = _pending_skill_2.get("vfx_offset", SKILL_2_VFX_OFFSET)
	var use_center_area := bool(_pending_skill_2.get("use_center_area", false))
	_pending_skill_2.clear()

	var deploy_pos := _compute_deploy_position(action_range, use_center_area) + vfx_offset
	_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
	_add_shield(skill_2_shield_amount, true)
	_skill_2_shield_cd_rem = maxf(0.0, skill_2_shield_cooldown)
	_start_skill_cooldown(2)


func trigger_skill_3() -> void:
	if is_acting or not is_skill_ready(3):
		return

	_apply_auto_aim_facing(skill_3_range)

	if not anim or not anim.sprite_frames:
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_3_range, false)
		_play_vfx_at("vfx_skill_3", fallback_pos, -1.0, skill_3_vfx_scale)
		_apply_action_hits("skill_3", fallback_pos, skill_3_range, 0.0, {}, skill_3_range, false)
		_attack_boost_rem = maxf(0.0, skill_3_attack_boost_duration)
		attack_boost_changed.emit(get_attack_multiplier(), _attack_boost_rem)
		_apply_skill_3_slow_synergy()
		_start_skill_cooldown(3)
		return

	var anim_name := "silverstorm_frost_skill_3_%s" % facing_dir
	if not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_3_range, false)
		_play_vfx_at("vfx_skill_3", fallback_pos, -1.0, skill_3_vfx_scale)
		_apply_action_hits("skill_3", fallback_pos, skill_3_range, 0.0, {}, skill_3_range, false)
		_attack_boost_rem = maxf(0.0, skill_3_attack_boost_duration)
		attack_boost_changed.emit(get_attack_multiplier(), _attack_boost_rem)
		_apply_skill_3_slow_synergy()
		_start_skill_cooldown(3)
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_pending_skill_1.clear()
	_skill_1_triggered_this_cast = false
	_pending_skill_2.clear()
	_skill_2_triggered_this_cast = false
	_pending_skill_4.clear()
	_skill_4_triggered_this_cast = false
	_skill_3_triggered_this_cast = false
	_pending_skill_3 = {
		"anim_name": anim_name,
		"vfx_anim_name": "vfx_skill_3",
		"action_range": skill_3_range,
		"damage_amount": 0.0,
		"vfx_stay_override": -1.0,
		"vfx_scale_mult": skill_3_vfx_scale,
		"hit_radius_override": skill_3_range,
		"use_center_area": false
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_skill_3()


func _get_skill_3_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(SKILL_3_TRIGGER_FRAMES.get(facing_dir, 12))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_skill_3() -> void:
	if _skill_3_triggered_this_cast or _pending_skill_3.is_empty():
		return
	_skill_3_triggered_this_cast = true

	var vfx_anim_name := str(_pending_skill_3.get("vfx_anim_name", "vfx_skill_3"))
	var action_range := float(_pending_skill_3.get("action_range", skill_3_range))
	var damage_amount := float(_pending_skill_3.get("damage_amount", 0.0))
	var vfx_stay_override := float(_pending_skill_3.get("vfx_stay_override", -1.0))
	var vfx_scale_mult := float(_pending_skill_3.get("vfx_scale_mult", skill_3_vfx_scale))
	var hit_radius_override := float(_pending_skill_3.get("hit_radius_override", skill_3_range))
	var use_center_area := bool(_pending_skill_3.get("use_center_area", false))
	_pending_skill_3.clear()

	var deploy_pos := _compute_deploy_position(action_range, use_center_area)
	_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
	_apply_action_hits("skill_3", deploy_pos, action_range, damage_amount, {}, hit_radius_override, use_center_area)
	_attack_boost_rem = maxf(0.0, skill_3_attack_boost_duration)
	attack_boost_changed.emit(get_attack_multiplier(), _attack_boost_rem)
	_apply_skill_3_slow_synergy()
	_start_skill_cooldown(3)


func trigger_skill_4() -> void:
	if is_acting or not is_skill_ready(4):
		return

	_apply_auto_aim_facing(skill_4_area_radius)

	var scaled_area_dmg := skill_4_damage * get_attack_multiplier()
	var slow_effect := {
		"type": "slow",
		"amount": skill_4_slow_amount,
		"slow_amount": skill_4_slow_amount,
		"duration": skill_4_slow_duration
	}

	if not anim or not anim.sprite_frames:
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_4_area_radius, true)
		_play_vfx_at("vfx_skill_4", fallback_pos, -1.0, skill_4_vfx_scale)
		_apply_action_hits("skill_4", fallback_pos, skill_4_area_radius, scaled_area_dmg, slow_effect, skill_4_area_radius, true)
		_start_skill_cooldown(4)
		return

	var anim_name := "silverstorm_frost_skill_4_%s" % facing_dir
	if not anim.sprite_frames.has_animation(anim_name):
		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		var fallback_pos := _compute_deploy_position(skill_4_area_radius, true)
		_play_vfx_at("vfx_skill_4", fallback_pos, -1.0, skill_4_vfx_scale)
		_apply_action_hits("skill_4", fallback_pos, skill_4_area_radius, scaled_area_dmg, slow_effect, skill_4_area_radius, true)
		_start_skill_cooldown(4)
		return

	_cancel_last_frame_hold()
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	_hit_instance_counter += 1
	_hit_targets_in_current_action.clear()
	_pending_normal_attack.clear()
	_normal_attack_triggered_this_swing = false
	_pending_skill_1.clear()
	_skill_1_triggered_this_cast = false
	_pending_skill_2.clear()
	_skill_2_triggered_this_cast = false
	_pending_skill_3.clear()
	_skill_3_triggered_this_cast = false
	_skill_4_triggered_this_cast = false
	_pending_skill_4 = {
		"anim_name": anim_name,
		"vfx_anim_name": "vfx_skill_4",
		"action_range": skill_4_area_radius,
		"damage_amount": scaled_area_dmg,
		"status_effect": slow_effect,
		"vfx_stay_override": -1.0,
		"vfx_scale_mult": skill_4_vfx_scale,
		"hit_radius_override": skill_4_area_radius,
		"use_center_area": true
	}

	is_acting = true
	anim.stop()
	anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	anim.play(anim_name)

	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 1:
		_execute_pending_skill_4()


func _get_skill_4_trigger_frame(anim_name: String) -> int:
	var configured_frame := int(SKILL_4_TRIGGER_FRAMES.get(facing_dir, 5))
	if not anim or not anim.sprite_frames or not anim.sprite_frames.has_animation(anim_name):
		return configured_frame
	var frame_cnt := anim.sprite_frames.get_frame_count(anim_name)
	if frame_cnt <= 0:
		return 0
	return mini(configured_frame, frame_cnt - 1)


func _execute_pending_skill_4() -> void:
	if _skill_4_triggered_this_cast or _pending_skill_4.is_empty():
		return
	_skill_4_triggered_this_cast = true

	var vfx_anim_name := str(_pending_skill_4.get("vfx_anim_name", "vfx_skill_4"))
	var action_range := float(_pending_skill_4.get("action_range", skill_4_area_radius))
	var damage_amount := float(_pending_skill_4.get("damage_amount", skill_4_damage * get_attack_multiplier()))
	var status_effect: Dictionary = _pending_skill_4.get("status_effect", {})
	var vfx_stay_override := float(_pending_skill_4.get("vfx_stay_override", -1.0))
	var vfx_scale_mult := float(_pending_skill_4.get("vfx_scale_mult", skill_4_vfx_scale))
	var hit_radius_override := float(_pending_skill_4.get("hit_radius_override", skill_4_area_radius))
	var use_center_area := bool(_pending_skill_4.get("use_center_area", true))
	_pending_skill_4.clear()

	var deploy_pos := _compute_deploy_position(action_range, use_center_area)
	_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
	_apply_action_hits("skill_4", deploy_pos, action_range, damage_amount, status_effect, hit_radius_override, use_center_area)
	_start_skill_cooldown(4)


func _apply_skill_3_slow_synergy() -> void:
	var hits_per_enemy := maxi(1, skill_3_hits_per_slow_enemy)
	for node in get_tree().get_nodes_in_group(enemy_group):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		if enemy.global_position.distance_to(global_position) <= skill_3_range and _is_enemy_slowed(enemy):
			for _i in range(hits_per_enemy):
				var _payload := _create_separate_damage_payload("skill_3_slow_hit", 0.0, enemy)
				attack_hit_detected.emit("skill_3", enemy, 0.0, {"type": "slow_synergy_hit"}, enemy.global_position)


func _is_enemy_slowed(enemy: Node) -> bool:
	if "is_slowed" in enemy and bool(enemy.is_slowed):
		return true
	if "slow_amount" in enemy and float(enemy.slow_amount) > 0.0:
		return true
	if "slow_timer" in enemy and float(enemy.slow_timer) > 0.0:
		return true
	return false


func _compute_deploy_position(action_range: float, use_center_area: bool = false) -> Vector2:
	if use_center_area:
		return global_position

	var dir_vec := _get_facing_vector()
	var effective_dist := minf(action_range, 72.0) if action_range > 0.0 else vfx_distance
	var default_deploy := global_position + (_vfx_base_pos * _vfx_base_scale) + (dir_vec * effective_dist)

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


func _start_action(
	prefix: String,
	vfx_anim_name: String,
	action_range: float,
	damage_amount: float,
	status_effect: Dictionary,
	vfx_stay_override: float = -1.0,
	vfx_scale_mult: float = 1.0,
	hit_radius_override: float = -1.0,
	use_center_area: bool = false
) -> bool:
	if not anim or not anim.sprite_frames:
		return false

	_apply_auto_aim_facing(action_range)

	var anim_name := "silverstorm_frost_%s_%s" % [prefix, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		_cancel_last_frame_hold()
		if _action_recovery_timer and not _action_recovery_timer.is_stopped():
			_action_recovery_timer.stop()

		_hit_instance_counter += 1
		_hit_targets_in_current_action.clear()
		is_acting = true
		anim.stop()
		anim.speed_scale = maxf(0.1, action_anim_speed_scale)
		anim.play(anim_name)

		var deploy_pos := _compute_deploy_position(action_range, use_center_area)
		_play_vfx_at(vfx_anim_name, deploy_pos, vfx_stay_override, vfx_scale_mult)
		_apply_action_hits(prefix, deploy_pos, action_range, damage_amount, status_effect, hit_radius_override, use_center_area)
		return true

	return false


func _on_anim_frame_changed() -> void:
	if not anim or not anim.sprite_frames or not is_acting:
		return

	if anim.animation.begins_with("silverstorm_frost_normal_attack_"):
		var trigger_frame := _get_normal_attack_trigger_frame(anim.animation)
		if not _normal_attack_triggered_this_swing and not _pending_normal_attack.is_empty() and anim.frame >= trigger_frame:
			_execute_pending_normal_attack()

		if not _holding_last_frame:
			var last_idx := anim.sprite_frames.get_frame_count(anim.animation) - 1
			if last_idx >= 0 and anim.frame == last_idx and normal_attack_last_frame_hold > 0.0:
				_holding_last_frame = true
				anim.pause()
				_last_frame_hold_timer.start(normal_attack_last_frame_hold)

	elif anim.animation.begins_with("silverstorm_frost_skill_1_"):
		var s1_trigger_frame := _get_skill_1_trigger_frame(anim.animation)
		if not _skill_1_triggered_this_cast and not _pending_skill_1.is_empty() and anim.frame >= s1_trigger_frame:
			_execute_pending_skill_1()

	elif anim.animation.begins_with("silverstorm_frost_skill_2_"):
		var s2_trigger_frame := _get_skill_2_trigger_frame(anim.animation)
		if not _skill_2_triggered_this_cast and not _pending_skill_2.is_empty() and anim.frame >= s2_trigger_frame:
			_execute_pending_skill_2()

	elif anim.animation.begins_with("silverstorm_frost_skill_3_"):
		var s3_trigger_frame := _get_skill_3_trigger_frame(anim.animation)
		if not _skill_3_triggered_this_cast and not _pending_skill_3.is_empty() and anim.frame >= s3_trigger_frame:
			_execute_pending_skill_3()

	elif anim.animation.begins_with("silverstorm_frost_skill_4_"):
		var s4_trigger_frame := _get_skill_4_trigger_frame(anim.animation)
		if not _skill_4_triggered_this_cast and not _pending_skill_4.is_empty() and anim.frame >= s4_trigger_frame:
			_execute_pending_skill_4()


func _on_last_frame_hold_timeout() -> void:
	_holding_last_frame = false
	_begin_action_recovery(0.08)


func _cancel_last_frame_hold() -> void:
	_holding_last_frame = false
	if _last_frame_hold_timer and not _last_frame_hold_timer.is_stopped():
		_last_frame_hold_timer.stop()


func _apply_action_hits(
	action_name: String,
	deploy_pos: Vector2,
	action_range: float,
	damage_amount: float,
	status_effect: Dictionary,
	hit_radius_override: float = -1.0,
	use_center_area: bool = false
) -> void:
	var targets := _find_enemies_for_action(deploy_pos, action_range, hit_radius_override, use_center_area)
	for target in targets:
		if not is_instance_valid(target):
			continue

		var target_id := target.get_instance_id()
		if _hit_targets_in_current_action.has(target_id):
			continue
		_hit_targets_in_current_action[target_id] = true

		var separate_damage := _create_separate_damage_payload(action_name, damage_amount, target)
		_deliver_damage_to_target(target, separate_damage)

		if not status_effect.is_empty():
			var copied_effect := status_effect.duplicate(true)
			_deliver_status_to_target(target, copied_effect)

		var hit_pos: Vector2 = target.global_position if target is Node2D else deploy_pos
		attack_hit_detected.emit(action_name, target, float(separate_damage["amount"]), status_effect.duplicate(true), hit_pos)


func _create_separate_damage_payload(action_name: String, amount: float, target: Node) -> Dictionary:
	return {
		"hit_id": _hit_instance_counter,
		"source": self,
		"source_name": String(name),
		"action": action_name,
		"target_id": target.get_instance_id(),
		"amount": float(amount)
	}


func _deliver_damage_to_target(target: Node, damage_payload: Dictionary) -> void:
	var amount: float = float(damage_payload.get("amount", 0.0))
	if amount <= 0.0:
		return

	if target.has_method("take_damage"):
		target.call("take_damage", amount, damage_payload)
	elif target.has_method("apply_damage"):
		target.call("apply_damage", amount)
	elif "hp" in target:
		target.hp = maxf(0.0, float(target.hp) - amount)
	elif "health" in target:
		target.health = maxf(0.0, float(target.health) - amount)


func _deliver_status_to_target(target: Node, status_effect: Dictionary) -> void:
	var effect_type := String(status_effect.get("type", ""))
	var duration := float(status_effect.get("duration", 0.0))
	if effect_type.is_empty() or duration <= 0.0:
		return

	if target.has_method("apply_status_effect"):
		var arg_count := _get_method_arg_count(target, "apply_status_effect")
		if arg_count >= 3:
			target.call("apply_status_effect", effect_type, duration, status_effect)
		elif arg_count == 2:
			target.call("apply_status_effect", effect_type, duration)
		elif arg_count == 1:
			target.call("apply_status_effect", status_effect)
		else:
			target.call("apply_status_effect")
	elif effect_type == "slow" and target.has_method("apply_slow"):
		target.call("apply_slow", float(status_effect.get("amount", 0.0)), duration)
	elif effect_type == "blind" and target.has_method("apply_blind"):
		target.call("apply_blind", duration)
	elif effect_type == "lock_skills_and_attack" and target.has_method("apply_skill_and_attack_lock"):
		target.call("apply_skill_and_attack_lock", duration)

	status_applied.emit(target, effect_type, duration)


func _get_method_arg_count(target: Object, method_name: String) -> int:
	if target == null or not is_instance_valid(target):
		return -1
	for method_info in target.get_method_list():
		if String(method_info.get("name", "")) == method_name:
			var args: Variant = method_info.get("args", [])
			if args is Array:
				return (args as Array).size()
	return -1


func _find_enemies_for_action(deploy_pos: Vector2, action_range: float, hit_radius_override: float = -1.0, use_center_area: bool = false) -> Array[Node]:
	var results: Array[Node] = []
	if action_range <= 0.0 and hit_radius_override <= 0.0:
		return results

	var center_pos := global_position if use_center_area else deploy_pos
	var hit_radius := hit_radius_override if hit_radius_override > 0.0 else maxf(40.0, action_range)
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
		if enemy.global_position.distance_to(center_pos) <= hit_radius:
			var eid := enemy.get_instance_id()
			if not seen_ids.has(eid):
				seen_ids[eid] = true
				results.append(enemy)

	var space_state := get_world_2d().direct_space_state
	if space_state and hit_collision_mask > 0:
		var shape := CircleShape2D.new()
		shape.radius = hit_radius
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0.0, center_pos)
		query.collision_mask = hit_collision_mask
		query.collide_with_bodies = true
		query.collide_with_areas = true

		for hit in space_state.intersect_shape(query, 32):
			var collider: Variant = hit.get("collider")
			if collider is Node:
				var candidate := collider as Node
				if candidate == self or candidate.get_parent() == self:
					continue
				if candidate.is_in_group(enemy_group) or candidate.is_in_group(training_dummy_group) or candidate.has_method("take_damage") or candidate.has_method("apply_damage"):
					var cid := candidate.get_instance_id()
					if not seen_ids.has(cid):
						seen_ids[cid] = true
						results.append(candidate)

	return results


func _play_vfx_at(vfx_anim_name: String, deploy_pos: Vector2, vfx_stay_override: float = -1.0, vfx_scale_mult: float = 1.0) -> void:
	if not vfx_anim:
		return

	if _vfx_tween and _vfx_tween.is_valid():
		_vfx_tween.kill()

	if vfx_anim_name.is_empty() or not vfx_anim.sprite_frames or not vfx_anim.sprite_frames.has_animation(vfx_anim_name):
		_hide_vfx_immediate()
		return

	var dir_vec := _get_facing_vector()
	var base_sc := _vfx_base_scale if _vfx_base_scale.length() > 0.05 else Vector2.ONE
	var effective_scale := base_sc * maxf(0.1, vfx_scale_mult)

	vfx_anim.z_index = vfx_z_index
	vfx_anim.top_level = true
	vfx_anim.global_position = deploy_pos
	vfx_anim.scale = effective_scale
	vfx_anim.modulate.a = 1.0
	vfx_anim.visible = true
	vfx_anim.stop()
	vfx_anim.speed_scale = maxf(0.1, action_anim_speed_scale)
	vfx_anim.play(vfx_anim_name)

	var frame_cnt := vfx_anim.sprite_frames.get_frame_count(vfx_anim_name)
	var fps := vfx_anim.sprite_frames.get_animation_speed(vfx_anim_name) * maxf(0.1, action_anim_speed_scale)
	var anim_dur := float(frame_cnt) / maxf(fps, 1.0)
	var stay_dur := anim_dur if vfx_stay_override < 0.0 else maxf(anim_dur, vfx_stay_override)
	var fade_dur := minf(vfx_fade_duration, maxf(0.05, stay_dur * 0.25))
	var wait_before_fade := maxf(0.0, stay_dur - fade_dur)

	_vfx_tween = create_tween()
	if wait_before_fade > 0.0:
		_vfx_tween.tween_interval(wait_before_fade)
	_vfx_tween.tween_property(vfx_anim, "modulate:a", 0.0, fade_dur)
	_vfx_tween.parallel().tween_property(vfx_anim, "global_position", deploy_pos + (dir_vec * 10.0), fade_dur)
	_vfx_tween.finished.connect(_hide_vfx_immediate)


func _hide_vfx_immediate() -> void:
	if not vfx_anim:
		return
	if _vfx_tween and _vfx_tween.is_valid():
		_vfx_tween.kill()
	vfx_anim.stop()
	vfx_anim.speed_scale = 1.0
	vfx_anim.visible = false
	vfx_anim.top_level = false
	vfx_anim.modulate.a = 1.0
	vfx_anim.scale = _vfx_base_scale
	vfx_anim.position = _vfx_base_pos
	vfx_anim.z_index = vfx_z_index


func _on_vfx_animation_finished() -> void:
	if _vfx_tween and _vfx_tween.is_running():
		return
	_hide_vfx_immediate()


func _on_animation_finished() -> void:
	if anim and anim.animation.begins_with("silverstorm_frost_normal_attack_") and not _normal_attack_triggered_this_swing:
		_execute_pending_normal_attack()
	elif anim and anim.animation.begins_with("silverstorm_frost_skill_1_") and not _skill_1_triggered_this_cast:
		_execute_pending_skill_1()
	elif anim and anim.animation.begins_with("silverstorm_frost_skill_2_") and not _skill_2_triggered_this_cast:
		_execute_pending_skill_2()
	elif anim and anim.animation.begins_with("silverstorm_frost_skill_3_") and not _skill_3_triggered_this_cast:
		_execute_pending_skill_3()
	elif anim and anim.animation.begins_with("silverstorm_frost_skill_4_") and not _skill_4_triggered_this_cast:
		_execute_pending_skill_4()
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