extends CharacterBody2D

signal attack_hit_detected(action_name: String, target: Node, damage: float, status_effect: Dictionary, hit_position: Vector2)
signal status_applied(target: Node, effect_name: String, duration: float)
signal health_changed(current_hp: float, max_hp: float)
signal shield_changed(current_shield: float, max_shield: float)
signal attack_boost_changed(multiplier: float, remaining: float)
signal skill_cooldown_updated(skill_index: int, remaining: float, duration: float)

@export var walk_speed := 140.0
@export var vfx_distance := 32.0
@export var vfx_fade_duration := 0.14
@export var snap_deploy_to_enemy := true
@export var action_recovery_duration := 0.12
@export var action_anim_speed_scale := 3.5
@export var locomotion_anim_speed_scale := 2.0
@export var enemy_group := "enemies"
@export var hit_collision_mask: int = 1

@export_group("Health Bar")
@export var max_hp := 100.0
@export var health_bar_offset := Vector2(0.0, -44.0)
@export var health_bar_size := Vector2(54.0, 7.0)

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

var _health_bar: ProgressBar = null
var _vfx_base_pos := Vector2.ZERO
var _vfx_base_scale := Vector2.ONE
var _vfx_tween: Tween = null
var _last_frame_hold_timer: Timer = null
var _action_recovery_timer: Timer = null
var _holding_last_frame := false
var _hit_instance_counter := 0
var _hit_targets_in_current_action: Dictionary = {}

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
	if camera:
		camera.enabled = true

	max_hp = maxf(1.0, max_hp)
	hp = max_hp
	_setup_health_bar()
	_update_health_bar()

	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)

	if vfx_anim:
		_vfx_base_pos = vfx_anim.position
		_vfx_base_scale = vfx_anim.scale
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

	if not mobile_hud:
		var child_hud := get_node_or_null("mobile_hud")
		if child_hud is CanvasLayer:
			mobile_hud = child_hud

	if not mobile_hud and mobile_hud_scene:
		var inst := mobile_hud_scene.instantiate()
		if inst is CanvasLayer:
			mobile_hud = inst
			get_tree().current_scene.add_child.call_deferred(mobile_hud)

	if mobile_hud and mobile_hud.has_method("set_player"):
		mobile_hud.set_player(self)

	_play_locomotion("idle")


func _setup_health_bar() -> void:
	var existing := get_node_or_null("SimpleHealthBar") as ProgressBar
	if existing:
		_health_bar = existing
	else:
		_health_bar = ProgressBar.new()
		_health_bar.name = "SimpleHealthBar"
		add_child(_health_bar)

	_health_bar.show_percentage = false
	_health_bar.min_value = 0.0
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_health_bar.size = health_bar_size
	_health_bar.position = health_bar_offset - (health_bar_size * 0.5)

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

	_health_bar.add_theme_stylebox_override("background", bg_style)
	_health_bar.add_theme_stylebox_override("fill", fill_style)


func _update_health_bar() -> void:
	if not _health_bar:
		return
	_health_bar.max_value = max_hp
	_health_bar.value = clampf(hp, 0.0, max_hp)
	_health_bar.size = health_bar_size
	_health_bar.position = health_bar_offset - (health_bar_size * 0.5)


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
	hp = minf(max_hp, hp + amount)
	_update_health_bar()
	health_changed.emit(hp, max_hp)


func _process(delta: float) -> void:
	_tick_skill_cooldowns(delta)
	_tick_buffs(delta)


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


func _update_facing(vec: Vector2) -> void:
	var best_idx := 0
	var best_dot := -INF
	var norm_vec := vec.normalized()

	for i in range(DIRS_8.size()):
		var d := norm_vec.dot(DIRS_8[i].normalized())
		if d > best_dot:
			best_dot = d
			best_idx = i

	facing_dir = DIR_NAMES[best_idx]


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
	var scaled_dmg := normal_attack_damage * get_attack_multiplier()
	_start_action("normal_attack", "vfx_normal_attack", normal_attack_range, scaled_dmg, {}, -1.0, 1.0, normal_attack_range)


func trigger_skill_1() -> void:
	if is_acting or not is_skill_ready(1):
		return
	var triggered := _start_action("skill_1", "vfx_skill_1", skill_1_range, 0.0, {}, -1.0, 1.0, 0.0, false)
	if triggered or not anim or not anim.sprite_frames:
		_add_shield(skill_1_shield_amount, false)
		_skill_1_shield_cd_rem = maxf(0.0, skill_1_shield_cooldown)
		_start_skill_cooldown(1)


func trigger_skill_2() -> void:
	if is_acting or not is_skill_ready(2):
		return
	var triggered := _start_action("skill_2", "vfx_skill_2", skill_2_range, 0.0, {}, -1.0, skill_2_vfx_scale, 0.0, false)
	if triggered or not anim or not anim.sprite_frames:
		_add_shield(skill_2_shield_amount, true)
		_skill_2_shield_cd_rem = maxf(0.0, skill_2_shield_cooldown)
		_start_skill_cooldown(2)


func trigger_skill_3() -> void:
	if is_acting or not is_skill_ready(3):
		return
	var triggered := _start_action("skill_3", "vfx_skill_3", skill_3_range, 0.0, {}, -1.0, skill_3_vfx_scale, skill_3_range, false)
	if triggered or not anim or not anim.sprite_frames:
		_attack_boost_rem = maxf(0.0, skill_3_attack_boost_duration)
		attack_boost_changed.emit(get_attack_multiplier(), _attack_boost_rem)
		_apply_skill_3_slow_synergy()
		_start_skill_cooldown(3)


func trigger_skill_4() -> void:
	if is_acting or not is_skill_ready(4):
		return
	var scaled_area_dmg := skill_4_damage * get_attack_multiplier()
	var triggered := _start_action(
		"skill_4",
		"vfx_skill_4",
		skill_4_area_radius,
		scaled_area_dmg,
		{
			"type": "slow",
			"amount": skill_4_slow_amount,
			"slow_amount": skill_4_slow_amount,
			"duration": skill_4_slow_duration
		},
		-1.0,
		skill_4_vfx_scale,
		skill_4_area_radius,
		true
	)
	if triggered or not anim or not anim.sprite_frames:
		_start_skill_cooldown(4)


func _apply_skill_3_slow_synergy() -> void:
	var hits_per_enemy := maxi(1, skill_3_hits_per_slow_enemy)
	for node in get_tree().get_nodes_in_group(enemy_group):
		if not (node is Node2D):
			continue
		var enemy := node as Node2D
		if enemy.global_position.distance_to(global_position) <= skill_3_range and _is_enemy_slowed(enemy):
			for _i in range(hits_per_enemy):
				var payload := _create_separate_damage_payload("skill_3_slow_hit", 0.0, enemy)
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

	var current_move := _get_move_input()
	if current_move.length() > 0.05:
		_update_facing(current_move)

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

	if anim.animation.begins_with("silverstorm_frost_normal_attack_") and not _holding_last_frame:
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
		target.call("apply_status_effect", effect_type, duration, status_effect)
	elif effect_type == "slow" and target.has_method("apply_slow"):
		target.call("apply_slow", float(status_effect.get("amount", 0.0)), duration)
	elif effect_type == "blind" and target.has_method("apply_blind"):
		target.call("apply_blind", duration)
	elif effect_type == "lock_skills_and_attack" and target.has_method("apply_skill_and_attack_lock"):
		target.call("apply_skill_and_attack_lock", duration)

	status_applied.emit(target, effect_type, duration)


func _find_enemies_for_action(deploy_pos: Vector2, action_range: float, hit_radius_override: float = -1.0, use_center_area: bool = false) -> Array[Node]:
	var results: Array[Node] = []
	if action_range <= 0.0 and hit_radius_override <= 0.0:
		return results

	var center_pos := global_position if use_center_area else deploy_pos
	var hit_radius := hit_radius_override if hit_radius_override > 0.0 else maxf(40.0, action_range)
	var seen_ids: Dictionary = {}

	for node in get_tree().get_nodes_in_group(enemy_group):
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
				if candidate.is_in_group(enemy_group) or candidate.has_method("take_damage") or candidate.has_method("apply_damage"):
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
	var effective_scale := _vfx_base_scale * maxf(0.1, vfx_scale_mult)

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


func _on_vfx_animation_finished() -> void:
	if _vfx_tween and _vfx_tween.is_running():
		return
	_hide_vfx_immediate()


func _on_animation_finished() -> void:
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