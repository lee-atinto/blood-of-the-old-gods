extends StaticBody2D

signal dummy_hit(amount: float, hit_position: Vector2, payload: Dictionary)
signal status_received(effect_type: String, duration: float)

@export var idle_anim_name := "idle_south_east"
@export var max_hp := 999999.0
@export var infinite_hp := true

@export_group("Depth Z-Index")
@export var default_z_index := 2
@export var y_sort_offset := 0.0

@export_group("Juicy Hit Feedback")
@export var squash_amount := 0.22
@export var hitstop_duration := 0.035
@export var enable_hitstop := true

@export_group("Blood Particles")
@export var blood_body_offset := Vector2(0.0, -8.0)
@export var blood_color := Color(0.76, 0.02, 0.05, 1.0)
@export var blood_secondary_color := Color(0.34, 0.005, 0.02, 1.0)
@export var blood_amount := 65
@export var blood_lifetime := 0.45
@export var blood_speed_min := 45.0
@export var blood_speed_max := 145.0
@export var blood_spread := 65.0
@export var blood_scale_min := 2.8
@export var blood_scale_max := 6.2
@export var blood_max_travel_distance := 58.0

var hp := 999999.0

var _anim: AnimatedSprite2D = null
var _blood_particles: CPUParticles2D = null
var _base_anim_scale := Vector2.ONE
var _juice_tween: Tween = null
var _hitstop_active := false


func _ready() -> void:
	if not is_in_group("training_dummy"):
		add_to_group("training_dummy")

	y_sort_enabled = true
	z_index = default_z_index

	max_hp = maxf(1.0, max_hp)
	hp = max_hp

	_anim = _find_animated_sprite()
	if _anim:
		_anim.z_index = 0
		_base_anim_scale = _anim.scale
		_play_idle_south_east()

	_setup_blood_particles()


func set_depth_z_index(val: int) -> void:
	z_index = val
	if _blood_particles:
		_blood_particles.z_index = 1


func _find_animated_sprite() -> AnimatedSprite2D:
	var direct := get_node_or_null("training_dummy")
	if direct is AnimatedSprite2D:
		return direct as AnimatedSprite2D
	if direct:
		var nested := direct.find_child("*", true, false)
		if nested is AnimatedSprite2D:
			return nested as AnimatedSprite2D
	for child in get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
	var found := find_child("*", true, false)
	if found is AnimatedSprite2D:
		return found as AnimatedSprite2D
	return null


func _play_idle_south_east() -> void:
	if not _anim or not _anim.sprite_frames:
		return
	var target_anim := idle_anim_name
	if not _anim.sprite_frames.has_animation(target_anim):
		if _anim.sprite_frames.has_animation("idle_south_east"):
			target_anim = "idle_south_east"
		elif _anim.sprite_frames.has_animation("idle"):
			target_anim = "idle"
		else:
			var names := _anim.sprite_frames.get_animation_names()
			if names.size() > 0:
				target_anim = String(names[0])
			else:
				return

	if _anim.sprite_frames.has_method("set_animation_loop"):
		_anim.sprite_frames.set_animation_loop(target_anim, true)
	if _anim.animation != target_anim or not _anim.is_playing():
		_anim.play(target_anim)


func _setup_blood_particles() -> void:
	var existing := get_node_or_null("HitBloodParticles")
	if existing is CPUParticles2D:
		_blood_particles = existing as CPUParticles2D
	else:
		_blood_particles = CPUParticles2D.new()
		_blood_particles.name = "HitBloodParticles"
		add_child(_blood_particles)

	_blood_particles.z_index = 1
	_blood_particles.emitting = false
	_blood_particles.one_shot = true
	_blood_particles.explosiveness = 0.95
	_blood_particles.randomness = 0.45
	_blood_particles.local_coords = true
	_blood_particles.position = blood_body_offset
	_blood_particles.amount = maxi(6, blood_amount)
	_blood_particles.lifetime = maxf(0.15, blood_lifetime)
	_blood_particles.gravity = Vector2(0.0, 220.0)
	_blood_particles.initial_velocity_min = blood_speed_min
	_blood_particles.initial_velocity_max = blood_speed_max
	_blood_particles.damping_min = 6.0
	_blood_particles.damping_max = 12.0
	_blood_particles.scale_amount_min = blood_scale_min
	_blood_particles.scale_amount_max = blood_scale_max
	_blood_particles.color = blood_color

	var grad := Gradient.new()
	grad.set_color(0, blood_color)
	grad.add_point(0.5, blood_secondary_color)
	grad.set_color(1, Color(blood_secondary_color.r, blood_secondary_color.g, blood_secondary_color.b, 0.0))
	_blood_particles.color_ramp = grad


func apply_status_effect(effect_type: String, duration: float) -> void:
	status_received.emit(effect_type, duration)
	_trigger_juicy_hit(Vector2(0.7071, 0.7071), global_position + blood_body_offset, {
		"action": effect_type,
		"duration": duration
	})


func apply_blind(duration: float) -> void:
	apply_status_effect("blind", duration)


func apply_skill_and_attack_lock(duration: float) -> void:
	apply_status_effect("lock_skills_and_attack", duration)


func _extract_hit_direction(payload: Dictionary) -> Vector2:
	if payload.has("source") and payload["source"] is Node2D:
		var src := payload["source"] as Node2D
		if is_instance_valid(src):
			var diff := global_position - src.global_position
			if diff.length_squared() > 0.0001:
				return diff.normalized()
	return Vector2(0.7071, 0.7071)


func _trigger_juicy_hit(hit_dir: Vector2, hit_pos: Vector2, payload: Dictionary) -> void:
	var norm_dir := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector2(0.7071, 0.7071)

	if _blood_particles:
		var safe_life := maxf(0.15, blood_lifetime)
		var max_vel_from_dist := maxf(blood_speed_min, blood_max_travel_distance / safe_life)
		var capped_max_speed := minf(blood_speed_max, max_vel_from_dist)

		_blood_particles.local_coords = true
		_blood_particles.position = blood_body_offset
		_blood_particles.amount = maxi(6, blood_amount)
		_blood_particles.lifetime = safe_life
		_blood_particles.initial_velocity_min = minf(blood_speed_min, capped_max_speed)
		_blood_particles.initial_velocity_max = capped_max_speed
		_blood_particles.scale_amount_min = blood_scale_min
		_blood_particles.scale_amount_max = blood_scale_max
		_blood_particles.direction = norm_dir
		_blood_particles.spread = blood_spread
		_blood_particles.restart()
		_blood_particles.emitting = true

	if _anim:
		if _juice_tween and _juice_tween.is_valid():
			_juice_tween.kill()

		var stretch_x := 1.0 + (absf(norm_dir.x) * squash_amount) - (absf(norm_dir.y) * squash_amount * 0.5)
		var stretch_y := 1.0 + (absf(norm_dir.y) * squash_amount) - (absf(norm_dir.x) * squash_amount * 0.5)
		_anim.scale = Vector2(_base_anim_scale.x * stretch_x, _base_anim_scale.y * stretch_y)

		_juice_tween = create_tween()
		_juice_tween.tween_property(_anim, "scale", _base_anim_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if enable_hitstop and hitstop_duration > 0.0 and not _hitstop_active:
		_do_hitstop(hitstop_duration)

	dummy_hit.emit(0.0, hit_pos, payload)


func _do_hitstop(duration: float) -> void:
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false