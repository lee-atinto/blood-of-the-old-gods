extends CharacterBody2D

signal attack_hit_detected(action_name: String, target: Node, damage: float, status_effect: Dictionary, hit_position: Vector2)
signal status_applied(target: Node, effect_name: String, duration: float)
signal health_changed(current_hp: float, max_hp: float)
signal shield_changed(current_shield: float, max_shield: float)
signal skill_cooldown_updated(skill_index: int, remaining: float, duration: float)
signal character_died()

@export var walk_speed := 140.0
@export var run_speed := 280.0
@export var run_threshold := 0.75
@export var action_recovery_duration := 0.12
@export var action_anim_speed_scale := 3.5
@export var locomotion_anim_speed_scale := 2.0
@export var hurt_anim_duration := 0.25
@export var enemy_group := "enemies"
@export var hit_collision_mask: int = 1

@export_group("Health & Shield Bar")
@export var max_hp := 150.0
@export var health_bar_offset := Vector2(0.0, -44.0)
@export var health_bar_size := Vector2(54.0, 7.0)

@export_group("Normal Attack - Azure Bolt")
@export var normal_attack_cooldown := 0.6

@export_group("Skills Cooldowns")
@export var skill_1_cooldown := 10.0
@export var skill_2_cooldown := 12.0
@export var skill_3_cooldown := 14.0
@export var skill_4_cooldown := 16.0
@export var skill_5_cooldown := 18.0

@export var mobile_hud: CanvasLayer
@export var mobile_hud_scene: PackedScene

@onready var anim: AnimatedSprite2D = get_node_or_null("sanctuary_guardian") as AnimatedSprite2D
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
var is_hurt := false
var is_dead := false
var move_input := Vector2.ZERO
var hp := 150.0
var shield := 0.0
var max_shield := 0.0

var _health_bar: ProgressBar = null
var _action_recovery_timer: Timer = null
var _hurt_timer: Timer = null
var _normal_attack_cd_remaining := 0.0

var _skill_cooldowns_remaining: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
	4: 0.0,
	5: 0.0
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
		vfx_anim.visible = false

	_setup_timers()

	if anim and not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)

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


func _setup_timers() -> void:
	_action_recovery_timer = Timer.new()
	_action_recovery_timer.name = "ActionRecoveryTimer"
	_action_recovery_timer.one_shot = true
	_action_recovery_timer.timeout.connect(_on_action_recovery_timeout)
	add_child(_action_recovery_timer)

	_hurt_timer = Timer.new()
	_hurt_timer.name = "HurtTimer"
	_hurt_timer.one_shot = true
	_hurt_timer.timeout.connect(_on_hurt_timeout)
	add_child(_hurt_timer)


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
	fill_style.bg_color = Color(0.22, 0.78, 0.95, 1.0)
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


func _set_shield(amount: float) -> void:
	if amount <= 0.0:
		return
	shield = maxf(shield, amount)
	max_shield = maxf(max_shield, shield)
	shield_changed.emit(shield, max_shield)


func _clear_shield() -> void:
	shield = 0.0
	max_shield = 0.0
	shield_changed.emit(0.0, 0.0)


func take_damage(amount: float, _payload: Dictionary = {}) -> void:
	if amount <= 0.0 or hp <= 0.0 or is_dead:
		return

	var remaining_dmg := amount
	if shield > 0.0:
		var absorbed := minf(shield, remaining_dmg)
		shield = maxf(0.0, shield - absorbed)
		remaining_dmg -= absorbed
		if shield <= 0.0:
			_clear_shield()
		else:
			shield_changed.emit(shield, max_shield)

	if remaining_dmg > 0.0:
		hp = maxf(0.0, hp - remaining_dmg)
		_update_health_bar()
		health_changed.emit(hp, max_hp)

		if hp <= 0.0:
			_die()
		elif not is_acting:
			_play_hurt()


func apply_damage(amount: float) -> void:
	take_damage(amount, {})


func heal(amount: float) -> void:
	if amount <= 0.0 or hp <= 0.0 or is_dead:
		return
	hp = minf(max_hp, hp + amount)
	_update_health_bar()
	health_changed.emit(hp, max_hp)


func _play_hurt() -> void:
	if not anim or not anim.sprite_frames:
		return
	var hurt_anim := "sanctuary_guardian_hurt_%s" % facing_dir
	if anim.sprite_frames.has_animation(hurt_anim):
		is_hurt = true
		anim.stop()
		anim.speed_scale = maxf(0.1, action_anim_speed_scale)
		anim.play(hurt_anim)
		if _hurt_timer:
			_hurt_timer.start(maxf(0.05, hurt_anim_duration))


func _on_hurt_timeout() -> void:
	is_hurt = false
	if not is_dead and not is_acting:
		_resume_locomotion()


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	is_acting = false
	is_hurt = false
	velocity = Vector2.ZERO
	character_died.emit()

	if anim and anim.sprite_frames:
		var death_anim := "sanctuary_guardian_death_%s" % facing_dir
		if anim.sprite_frames.has_animation(death_anim):
			anim.stop()
			anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
			anim.play(death_anim)


func _process(delta: float) -> void:
	if is_dead:
		return
	if _normal_attack_cd_remaining > 0.0:
		_normal_attack_cd_remaining = maxf(0.0, _normal_attack_cd_remaining - delta)
	_tick_skill_cooldowns(delta)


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


func _begin_action_recovery(override_seconds: float = -1.0) -> void:
	var delay := action_recovery_duration if override_seconds < 0.0 else override_seconds
	delay = clampf(delay, 0.05, 0.5)
	if _action_recovery_timer:
		_action_recovery_timer.start(delay)
	else:
		_finish_action_to_locomotion()


func _finish_action_to_locomotion() -> void:
	is_acting = false
	if is_dead:
		return
	if anim:
		anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	_resume_locomotion()


func _resume_locomotion() -> void:
	if move_input.length() > 0.05:
		var is_running := move_input.length() >= run_threshold
		_play_locomotion("run" if is_running else "walk")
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

	if is_acting or is_hurt:
		if anim:
			anim.speed_scale = maxf(0.1, action_anim_speed_scale)
		velocity = velocity.move_toward(Vector2.ZERO, walk_speed * 12.0 * delta)
		move_and_slide()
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
	if is_acting or is_hurt or is_dead:
		return
	if not anim or not anim.sprite_frames:
		return

	anim.speed_scale = maxf(0.1, locomotion_anim_speed_scale)
	var anim_name := "sanctuary_guardian_%s_%s" % [state, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		if anim.animation != anim_name or not anim.is_playing():
			anim.play(anim_name)
	elif state == "run":
		var walk_fallback := "sanctuary_guardian_walk_%s" % facing_dir
		if anim.sprite_frames.has_animation(walk_fallback):
			if anim.animation != walk_fallback or not anim.is_playing():
				anim.play(walk_fallback)


func _start_action_anim(action_suffix: String) -> void:
	var current_move := _get_move_input()
	if current_move.length() > 0.05:
		_update_facing(current_move)

	is_acting = true
	is_hurt = false
	if _action_recovery_timer and not _action_recovery_timer.is_stopped():
		_action_recovery_timer.stop()

	if anim and anim.sprite_frames:
		var anim_name := "sanctuary_guardian_%s_%s" % [action_suffix, facing_dir]
		if anim.sprite_frames.has_animation(anim_name):
			anim.stop()
			anim.speed_scale = maxf(0.1, action_anim_speed_scale)
			anim.play(anim_name)
			return

	_begin_action_recovery()


func trigger_normal_attack() -> void:
	if is_dead or is_acting or _normal_attack_cd_remaining > 0.0:
		return
	_normal_attack_cd_remaining = maxf(0.0, normal_attack_cooldown)
	_start_action_anim("normal_attack")


func trigger_skill_1() -> void:
	if is_dead or is_acting or not is_skill_ready(1):
		return
	_start_action_anim("skill_1")
	_start_skill_cooldown(1)


func trigger_skill_2() -> void:
	if is_dead or is_acting or not is_skill_ready(2):
		return
	_start_action_anim("skill_2")
	_start_skill_cooldown(2)


func trigger_skill_3() -> void:
	if is_dead or is_acting or not is_skill_ready(3):
		return
	_start_action_anim("skill_3")
	_start_skill_cooldown(3)


func trigger_skill_4() -> void:
	if is_dead or is_acting or not is_skill_ready(4):
		return
	_start_action_anim("skill_4")
	_start_skill_cooldown(4)


func trigger_skill_5() -> void:
	if is_dead or is_acting or not is_skill_ready(5):
		return
	_start_action_anim("skill_5")
	_start_skill_cooldown(5)


func _on_animation_finished() -> void:
	if is_dead:
		return
	if is_hurt:
		is_hurt = false
		_resume_locomotion()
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