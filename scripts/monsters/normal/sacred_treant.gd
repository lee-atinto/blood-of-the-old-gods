extends CharacterBody2D

signal alerted(target: Node2D)
signal died

@export var data: MonsterData

@export_group("Fallback Monster Data (if Data is empty)")
@export var monster_name: String = "sacred treant"
@export var max_health: int = 220
@export var damage: int = 20
@export var range_alert: float = 260.0
@export var alert_duration: float = 5.0
@export var attack_range: float = 80.0
@export var awaken_duration: float = 0.65
@export var attack_duration: float = 0.7

@export_group("Physics")
@export var use_gravity: bool = false

@export_group("UI / Scenes")
@export var damage_label_scene: PackedScene
@export var health_bar_scene: PackedScene
@export var hud_offset: Vector2 = Vector2(0.0, -48.0)

@export_group("Z-Index Sorting")
@export var auto_z_index: bool = true
@export var z_index_base: int = 0
@export var z_index_scale: float = 1.0
@export var z_index_min: int = -1000
@export var z_index_max: int = 1000

const ANIM_PREFIX := "sacred_treant"
const TARGET_GROUPS: Array[String] = ["player", "players", "hero", "heroes", "party"]

enum State {
	IDLE,
	ALERT,
	AWAKEN,
	ATTACK,
	HIT,
	DEATH
}

var health: int = 220
var state: State = State.IDLE
var _target: Node2D = null
var _state_timer: float = 0.0
var _is_awakened: bool = false
var _health_bar_instance: Node = null
var _anim_player: AnimationPlayer = null
var _anim_sprite: AnimatedSprite2D = null


func _ready() -> void:
	for grp in ["enemies", "monster", "damageable"]:
		if not is_in_group(grp):
			add_to_group(grp)

	_apply_resource_data()
	health = max_health
	_find_animation_nodes()
	_setup_health_bar()
	_update_z_index()
	_refresh_health_bar()
	_play_anim(["idle"])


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
	if "attack_range" in data and float(data.attack_range) > 0.0:
		attack_range = float(data.attack_range)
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
	velocity = Vector2.ZERO
	if state == State.DEATH:
		move_and_slide()
		_update_z_index()
		_refresh_health_bar()
		return

	if use_gravity and not is_on_floor():
		velocity += get_gravity() * delta

	_update_target_detection()

	match state:
		State.IDLE:
			_process_idle()
		State.ALERT:
			_process_alert(delta)
		State.AWAKEN:
			_process_awaken(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HIT:
			_process_hit(delta)

	move_and_slide()
	_update_z_index()
	_refresh_health_bar()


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


func _find_target_in_range(max_dist: float) -> Node2D:
	var best_target: Node2D = null
	var best_dist := max_dist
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
				best_target = spatial

	return best_target


func _update_target_detection() -> void:
	if state == State.HIT or state == State.ATTACK or state == State.AWAKEN or state == State.ALERT:
		return

	var alert_dist := maxf(range_alert, 1.0)
	var candidate := _find_target_in_range(alert_dist)

	if candidate != null:
		_target = candidate
		var d := global_position.distance_to(_target.global_position)
		if d <= maxf(attack_range, 16.0):
			_enter_awaken()
		else:
			_enter_alert()
	else:
		_target = null
		_is_awakened = false


func _process_idle() -> void:
	_play_anim(["idle"])


func _enter_alert() -> void:
	state = State.ALERT
	_state_timer = alert_duration
	_play_anim(["idle-alert", "idle_alert", "idle"])
	alerted.emit(_target)


func _process_alert(delta: float) -> void:
	_play_anim(["idle-alert", "idle_alert", "idle"])

	if _target and is_instance_valid(_target):
		var d := global_position.distance_to(_target.global_position)
		if d > maxf(range_alert, 1.0) * 1.25:
			_target = null
			state = State.IDLE
			return
		if d <= maxf(attack_range, 16.0):
			_enter_awaken()
			return

	_state_timer -= delta
	if _state_timer <= 0.0:
		if _target and is_instance_valid(_target):
			_enter_awaken()
		else:
			state = State.IDLE


func _enter_awaken() -> void:
	if _is_awakened:
		_start_attack()
		return
	state = State.AWAKEN
	_is_awakened = true
	_state_timer = awaken_duration
	_play_anim(["awaken", "idle-alert", "idle_alert"])


func _process_awaken(delta: float) -> void:
	_play_anim(["awaken", "idle-alert", "idle_alert"])
	_state_timer -= delta
	if _state_timer <= 0.0:
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	_state_timer = attack_duration
	_play_anim(["attack", "normal_attack"])


func _process_attack(delta: float) -> void:
	_play_anim(["attack", "normal_attack"])
	_state_timer -= delta
	if _state_timer <= 0.0:
		if _target and is_instance_valid(_target):
			var d := global_position.distance_to(_target.global_position)
			if d <= maxf(attack_range, 16.0) * 1.2:
				_start_attack()
			elif d <= maxf(range_alert, 1.0):
				state = State.ALERT
				_state_timer = alert_duration
			else:
				_target = null
				_is_awakened = false
				state = State.IDLE
		else:
			_is_awakened = false
			state = State.IDLE


func _process_hit(delta: float) -> void:
	_play_anim(["hit", "hurt"])
	_state_timer -= delta
	if _state_timer <= 0.0:
		if _target and is_instance_valid(_target):
			state = State.ALERT
			_state_timer = alert_duration
		else:
			state = State.IDLE


func take_damage(amount: int, _hit_from_pos: Vector2 = Vector2.INF) -> void:
	if state == State.DEATH:
		return

	var actual_dmg := maxi(0, amount)
	health = maxi(0, health - actual_dmg)
	_spawn_damage_label(actual_dmg)
	_refresh_health_bar()

	if health <= 0:
		state = State.DEATH
		_play_anim(["death"])
		died.emit()
	else:
		state = State.HIT
		_state_timer = 0.35
		_play_anim(["hit", "hurt"])


func hit(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func apply_damage(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func receive_damage(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func take_hit(amount: int = 10, hit_from_pos: Vector2 = Vector2.INF) -> void:
	take_damage(amount, hit_from_pos)


func _play_anim(names_to_try: Array[String]) -> void:
	var candidates: Array[String] = []
	for base_name in names_to_try:
		if not ANIM_PREFIX.is_empty():
			candidates.append("%s_%s" % [ANIM_PREFIX, base_name])
			candidates.append("%s_%s" % [ANIM_PREFIX, base_name.replace("-", "_")])
		candidates.append(base_name)
		candidates.append(base_name.replace("-", "_"))

	for anim_name in candidates:
		if _anim_player and _anim_player.has_animation(anim_name):
			if _anim_player.current_animation != anim_name:
				_anim_player.play(anim_name)
			return
		if _anim_sprite and _anim_sprite.sprite_frames and _anim_sprite.sprite_frames.has_animation(anim_name):
			if _anim_sprite.animation != anim_name or not _anim_sprite.is_playing():
				_anim_sprite.play(anim_name)
			return