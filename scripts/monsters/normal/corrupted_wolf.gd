extends CharacterBody2D

signal alerted(target: Node2D)
signal died

@export var data: MonsterData

@export_group("Fallback Monster Data (if Data is empty)")
@export var monster_name: String = "corrupted wolf"
@export var max_health: int = 100
@export var damage: int = 10
@export var range_alert: float = 280.0
@export var alert_duration: float = 5.0

@export_group("Movement & Free Patrol")
@export var patrol_speed: float = 65.0
@export var patrol_distance: float = 320.0
@export var patrol_wait_min: float = 1.0
@export var patrol_wait_max: float = 2.5
@export var max_patrol_move_time: float = 5.0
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

const ANIM_PREFIX := "corrupted_wolf"
const TARGET_GROUPS: Array[String] = ["player", "players", "hero", "heroes", "party"]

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
	IDLE_EAT,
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
var _patrol_move_timer: float = 0.0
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
	_find_animation_nodes()
	_pick_new_patrol_target()
	_setup_health_bar()
	_update_z_index()
	_refresh_health_bar()
	_play_anim("walk", facing_dir)


func _apply_resource_data() -> void:
	if not data:
		return
	if not data.monster_name.is_empty():
		monster_name = data.monster_name
	max_health = data.max_health
	damage = data.damage
	if "range_alert" in data and float(data.range_alert) > 0.0:
		range_alert = float(data.range_alert)
	elif "alert_range" in data and float(data.alert_range) > 0.0:
		range_alert = float(data.alert_range)
	if "alert_duration" in data and float(data.alert_duration) > 0.0:
		alert_duration = float(data.alert_duration)
	if "patrol_speed" in data and float(data.patrol_speed) > 0.0:
		patrol_speed = float(data.patrol_speed)
	if "patrol_distance" in data and float(data.patrol_distance) > 0.0:
		patrol_distance = float(data.patrol_distance)
	if "patrol_wait_min" in data and float(data.patrol_wait_min) >= 0.0:
		patrol_wait_min = float(data.patrol_wait_min)
	if "patrol_wait_max" in data and float(data.patrol_wait_max) >= patrol_wait_min:
		patrol_wait_max = float(data.patrol_wait_max)
	if "max_patrol_move_time" in data and float(data.max_patrol_move_time) > 0.0:
		max_patrol_move_time = float(data.max_patrol_move_time)
	if "chase_speed" in data and float(data.chase_speed) > 0.0:
		run_speed = float(data.chase_speed)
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
		State.IDLE_EAT:
			_process_idle_eat(delta)
		State.PATROL:
			_process_patrol(delta)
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
	var min_r := patrol_distance * 0.35
	var r := sqrt(randf()) * (patrol_distance - min_r) + min_r
	var base_origin := _spawn_pos if global_position.distance_to(_spawn_pos) <= patrol_distance * 1.4 else global_position
	_patrol_target = base_origin + Vector2(cos(angle), sin(angle)) * r
	_patrol_move_timer = max_patrol_move_time


func _choose_random_stop_state() -> void:
	velocity = Vector2.ZERO
	_state_timer = randf_range(patrol_wait_min, patrol_wait_max)
	if randf() < 0.5:
		state = State.IDLE
		_play_anim("idle", facing_dir)
	else:
		state = State.IDLE_EAT
		_play_anim("idle_eat", facing_dir)


func _resolve_spatial_node(node: Node) -> Node2D:
	if node == null or node == self or is_queued_for_deletion():
		return null
	if node is Node2D:
		return node as Node2D
	var cur := node.get_parent()
	while cur != null:
		if cur is Node2D and cur != self:
			return cur as Node2D
		cur = cur.get_parent()
	for child in node.get_children():
		if child is Node2D and child != self:
			return child as Node2D
	return null


func _find_player_in_range_alert(max_alert_dist: float) -> Node2D:
	var best_player: Node2D = null
	var best_dist := max_alert_dist
	var seen_ids := {}

	for grp in TARGET_GROUPS:
		for node in get_tree().get_nodes_in_group(grp):
			var spatial := _resolve_spatial_node(node)
			if spatial == null:
				continue
			var id := spatial.get_instance_id()
			if seen_ids.has(id):
				continue
			seen_ids[id] = true
			var d := global_position.distance_to(spatial.global_position)
			if d <= best_dist:
				best_dist = d
				best_player = spatial

	return best_player


func _update_target_detection() -> void:
	if state == State.HURT or state == State.ATTACK or state == State.ALERT:
		return

	var alert_dist := maxf(range_alert, 1.0)
	var candidate := _find_player_in_range_alert(alert_dist)

	if state == State.CHASE:
		if candidate == null or not is_instance_valid(candidate):
			var still_near := _find_player_in_range_alert(alert_dist * 1.4)
			if still_near == null:
				_target = null
				_spawn_pos = global_position
				_pick_new_patrol_target()
				state = State.PATROL
			else:
				_target = still_near
		else:
			_target = candidate
		return

	if candidate != null:
		_target = candidate
		_enter_alert()
	else:
		_target = null


func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	_play_anim("idle", facing_dir)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_pick_new_patrol_target()
		state = State.PATROL


func _process_idle_eat(delta: float) -> void:
	velocity = Vector2.ZERO
	_play_anim("idle_eat", facing_dir)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_pick_new_patrol_target()
		state = State.PATROL


func _process_patrol(delta: float) -> void:
	_patrol_move_timer -= delta
	var to_target := _patrol_target - global_position
	if to_target.length() <= 5.0 or _patrol_move_timer <= 0.0:
		_choose_random_stop_state()
		return

	var move_dir := to_target.normalized()
	facing_dir = move_dir
	velocity = move_dir * patrol_speed
	_play_anim("walk", facing_dir)


func _enter_alert() -> void:
	state = State.ALERT
	_state_timer = alert_duration
	velocity = Vector2.ZERO
	if _target and is_instance_valid(_target):
		var delta_pos := _target.global_position - global_position
		if delta_pos.length() > 0.001:
			facing_dir = delta_pos.normalized()
	_play_anim("idle_alert", facing_dir)
	alerted.emit(_target)


func _process_alert(delta: float) -> void:
	velocity = Vector2.ZERO
	if _target and is_instance_valid(_target):
		var delta_pos := _target.global_position - global_position
		if delta_pos.length() > 0.001:
			facing_dir = delta_pos.normalized()

	_play_anim("idle_alert", facing_dir)
	_state_timer -= delta

	if _state_timer <= 0.0:
		if _target and is_instance_valid(_target):
			state = State.CHASE
		else:
			_target = null
			_pick_new_patrol_target()
			state = State.PATROL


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