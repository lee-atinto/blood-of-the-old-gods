extends CharacterBody2D

signal alerted(target: Node2D)
signal died

@export var data: MonsterData

@export_group("Fallback Monster Data (if Data is empty)")
@export var monster_name: String = "corrupted boar"
@export var max_health: int = 100
@export var damage: int = 10
@export var alert_range: float = 55.0

@export_group("Movement & Patrol")
@export var patrol_speed: float = 65.0
@export var patrol_distance: float = 80.0
@export var patrol_wait_time: float = 1.0
@export var run_speed: float = 130.0
@export var use_gravity: bool = false

@export_group("UI / Scenes")
@export var damage_label_scene: PackedScene
@export var health_bar_scene: PackedScene
@export var hud_offset: Vector2 = Vector2(0.0, -34.0)

@export_group("Z-Index Sorting")
@export var auto_z_index: bool = true
@export var z_index_base: int = 0
@export var z_index_scale: float = 1.0
@export var z_index_min: int = -1000
@export var z_index_max: int = 1000

const ANIM_PREFIX := "corrupted_boar"

const DIRECTIONS_8: Array[Vector2] = [
	Vector2(1, 0),     # east
	Vector2(1, 1),     # south_east
	Vector2(0, 1),     # south
	Vector2(-1, 1),    # south_west
	Vector2(-1, 0),    # west
	Vector2(-1, -1),   # north_west
	Vector2(0, -1),    # north
	Vector2(1, -1)     # north_east
]

const DIR_SUFFIXES_8: Array[String] = [
	"east",
	"south_east",
	"south",
	"south_west",
	"west",
	"north_west",
	"north",
	"north_east"
]

enum State {
	IDLE,
	PATROL,
	ALERT,
	CHASE,
	ATTACK,
	HURT,
	DEATH
}

var health: int = 100
var state: State = State.PATROL
var facing_dir: Vector2 = Vector2.DOWN
var _spawn_pos: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _target: Node2D = null
var _state_timer: float = 0.0
var _health_bar_instance: Node = null
var _anim_player: AnimationPlayer = null
var _anim_sprite: AnimatedSprite2D = null


func _ready() -> void:
	for grp in ["enemies", "monster", "damageable"]:
		if not is_in_group(grp):
			add_to_group(grp)

	_apply_resource_data()
	health = max_health
	_spawn_pos = global_position
	_pick_new_patrol_target()
	_find_animation_nodes()
	_setup_health_bar()
	_update_z_index()
	_refresh_health_bar()
	_play_anim("walk", facing_dir)


func _apply_resource_data() -> void:
	if not data:
		return
	monster_name = data.monster_name
	max_health = data.max_health
	damage = data.damage
	alert_range = data.alert_range
	if "patrol_speed" in data:
		patrol_speed = data.patrol_speed
	if "chase_speed" in data:
		run_speed = data.chase_speed
	if "use_gravity" in data:
		use_gravity = data.use_gravity


func _find_animation_nodes() -> void:
	_anim_player = _find_node_by_class(self, "AnimationPlayer") as AnimationPlayer
	_anim_sprite = _find_node_by_class(self, "AnimatedSprite2D") as AnimatedSprite2D


func _find_node_by_class(root: Node, target_class: String) -> Node:
	for child in root.get_children():
		if child.get_class() == target_class:
			return child
		var found := _find_node_by_class(child, target_class)
		if found:
			return found
	return null


func _setup_health_bar() -> void:
	if not health_bar_scene or _health_bar_instance != null:
		return

	var inst := health_bar_scene.instantiate()
	add_child(inst)
	_health_bar_instance = inst
	_position_node_at_hud(inst, Vector2.ZERO)


func _position_node_at_hud(node: Node, extra_offset: Vector2) -> void:
	if node is Node2D:
		(node as Node2D).position = hud_offset + extra_offset
	elif node is Control:
		(node as Control).position = hud_offset + extra_offset


func _refresh_health_bar() -> void:
	if not _health_bar_instance or not is_instance_valid(_health_bar_instance):
		return

	_position_node_at_hud(_health_bar_instance, Vector2.ZERO)

	if _health_bar_instance.has_method("set_health"):
		_health_bar_instance.call("set_health", health, max_health)
	elif _health_bar_instance.has_method("update_health"):
		_health_bar_instance.call("update_health", health, max_health)
	else:
		if "max_value" in _health_bar_instance:
			_health_bar_instance.max_value = max_health
		if "value" in _health_bar_instance:
			_health_bar_instance.value = health
		var lbl := _health_bar_instance.find_child("Label", true, false) as Label
		if lbl:
			lbl.text = "%d / %d" % [health, max_health]


func _spawn_damage_label(amount: int) -> void:
	if not damage_label_scene:
		return

	var inst := damage_label_scene.instantiate()
	var parent_target: Node = get_parent() if get_parent() else self
	parent_target.add_child(inst)

	if inst is Node2D:
		(inst as Node2D).global_position = global_position + hud_offset + Vector2(0.0, -16.0)
	elif inst is Control:
		(inst as Control).global_position = global_position + hud_offset + Vector2(0.0, -16.0)

	if inst.has_method("set_damage"):
		inst.call("set_damage", amount)
	elif inst.has_method("show_damage"):
		inst.call("show_damage", amount)
	elif inst.has_method("set_value"):
		inst.call("set_value", amount)
	elif "text" in inst:
		inst.text = str(amount)
	else:
		var lbl := inst.find_child("Label", true, false) as Label
		if lbl:
			lbl.text = str(amount)


func _update_z_index() -> void:
	if not auto_z_index:
		return
	var computed := z_index_base + int(round(global_position.y * z_index_scale))
	z_index = clampi(computed, z_index_min, z_index_max)


func _physics_process(delta: float) -> void:
	if state == State.DEATH:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_z_index()
		_refresh_health_bar()
		return

	if use_gravity and not is_on_floor():
		velocity += get_gravity() * delta

	_update_target_detection()

	match state:
		State.IDLE:
			_process_idle(delta)
		State.PATROL:
			_process_patrol()
		State.ALERT:
			_process_alert(delta)
		State.CHASE:
			_process_chase()
		State.ATTACK:
			_process_attack(delta)
		State.HURT:
			_process_hurt(delta)

	move_and_slide()
	_update_z_index()
	_refresh_health_bar()


func _pick_new_patrol_target() -> void:
	var angle := randf() * TAU
	var dist := randf_range(patrol_distance * 0.4, patrol_distance)
	_patrol_target = _spawn_pos + Vector2(cos(angle), sin(angle)) * dist


func _update_target_detection() -> void:
	if state == State.HURT or state == State.ATTACK:
		return

	var candidate := _find_player_in_range()
	if candidate != null:
		if _target != candidate:
			_target = candidate
			_enter_alert()
		elif state == State.IDLE or state == State.PATROL:
			state = State.CHASE
	else:
		if _target != null and not is_instance_valid(_target):
			_target = null
		if _target != null and global_position.distance_to(_target.global_position) > alert_range * 1.5:
			_target = null
			_spawn_pos = global_position
			_pick_new_patrol_target()
			state = State.PATROL


func _find_player_in_range() -> Node2D:
	if _target and is_instance_valid(_target):
		if global_position.distance_to(_target.global_position) <= alert_range * 1.35:
			return _target

	for node in get_tree().get_nodes_in_group("player"):
		if node is Node2D:
			var n2d := node as Node2D
			if global_position.distance_to(n2d.global_position) <= alert_range:
				return n2d
	return null


func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	_play_anim("idle", facing_dir)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_pick_new_patrol_target()
		state = State.PATROL


func _process_patrol() -> void:
	var to_target := _patrol_target - global_position
	if to_target.length() <= 4.0:
		velocity = Vector2.ZERO
		_state_timer = patrol_wait_time
		state = State.IDLE
		_play_anim("idle", facing_dir)
		return

	var move_dir := to_target.normalized()
	facing_dir = move_dir
	velocity = move_dir * patrol_speed
	_play_anim("walk", facing_dir)


func _enter_alert() -> void:
	state = State.ALERT
	_state_timer = 0.45
	velocity = Vector2.ZERO
	if _target and is_instance_valid(_target):
		facing_dir = (_target.global_position - global_position).normalized()
	_play_anim("idle_alert", facing_dir)
	alerted.emit(_target)


func _process_alert(delta: float) -> void:
	velocity = Vector2.ZERO
	if _target and is_instance_valid(_target):
		facing_dir = (_target.global_position - global_position).normalized()
	_play_anim("idle_alert", facing_dir)
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.CHASE if (_target and is_instance_valid(_target)) else State.PATROL


func _process_chase() -> void:
	if not _target or not is_instance_valid(_target):
		_pick_new_patrol_target()
		state = State.PATROL
		return

	var delta_pos := _target.global_position - global_position
	var dist := delta_pos.length()
	if dist > 2.0:
		facing_dir = delta_pos / dist

	if dist <= 24.0:
		_start_attack()
		return

	velocity = facing_dir * run_speed
	_play_anim("run", facing_dir)


func _start_attack() -> void:
	state = State.ATTACK
	_state_timer = 0.55
	velocity = Vector2.ZERO
	_play_anim("normal_attack", facing_dir)


func _process_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.CHASE if (_target and is_instance_valid(_target)) else State.PATROL


func _process_hurt(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.CHASE if (_target and is_instance_valid(_target)) else State.PATROL


func take_damage(amount: int, hit_from_pos: Vector2 = Vector2.INF) -> void:
	if state == State.DEATH:
		return

	var actual_dmg := maxi(0, amount)
	health = maxi(0, health - actual_dmg)
	_spawn_damage_label(actual_dmg)
	_refresh_health_bar()

	if hit_from_pos != Vector2.INF:
		var push_dir := (global_position - hit_from_pos).normalized()
		if push_dir != Vector2.ZERO:
			facing_dir = -push_dir
			velocity = push_dir * 120.0

	if health <= 0:
		state = State.DEATH
		velocity = Vector2.ZERO
		_play_anim("death", facing_dir)
		died.emit()
	else:
		state = State.HURT
		_state_timer = 0.3
		_play_anim("hurt", facing_dir)


func hit(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func apply_damage(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func receive_damage(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func take_hit(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func get_direction_index(dir: Vector2) -> int:
	if dir == Vector2.ZERO:
		dir = facing_dir
	var norm := dir.normalized()
	var best_idx := 0
	var best_dot := -2.0
	for i in range(DIRECTIONS_8.size()):
		var d := DIRECTIONS_8[i].normalized().dot(norm)
		if d > best_dot:
			best_dot = d
			best_idx = i
	return best_idx


func _play_anim(base_anim: String, dir: Vector2) -> void:
	var suffix := DIR_SUFFIXES_8[get_direction_index(dir)]
	var anim_name := "%s_%s_%s" % [ANIM_PREFIX, base_anim, suffix]

	if _anim_player and _anim_player.has_animation(anim_name):
		if _anim_player.current_animation != anim_name:
			_anim_player.play(anim_name)
		return

	if _anim_sprite and _anim_sprite.sprite_frames and _anim_sprite.sprite_frames.has_animation(anim_name):
		if _anim_sprite.animation != anim_name or not _anim_sprite.is_playing():
			_anim_sprite.play(anim_name)