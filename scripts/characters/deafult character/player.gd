extends CharacterBody2D

@export var walk_speed := 140.0
@export var run_speed := 280.0
@export var run_threshold := 0.75
@export var mobile_hud: CanvasLayer
@export var mobile_hud_scene: PackedScene

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var epic_card_cover: Sprite2D = get_node_or_null("epic_card_cover") as Sprite2D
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


func _ready() -> void:
	if camera:
		camera.enabled = true

	if epic_card_cover:
		epic_card_cover.visible = false
		epic_card_cover.z_index = 100

	if anim and not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)

	_setup_mobile_hud()
	_play_locomotion("idle")


func _setup_mobile_hud() -> void:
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


func toggle_epic_card_cover() -> void:
	if not epic_card_cover:
		return

	epic_card_cover.z_index = 100
	epic_card_cover.visible = not epic_card_cover.visible
	if epic_card_cover.visible:
		epic_card_cover.move_to_front()


func _physics_process(delta: float) -> void:
	move_input = _get_move_input()

	if is_acting:
		velocity = velocity.move_toward(Vector2.ZERO, run_speed * 8.0 * delta)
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


func _play_locomotion(state: String) -> void:
	if not anim or not anim.sprite_frames:
		return

	var anim_name := "%s_%s" % [state, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		if anim.animation != anim_name or not anim.is_playing():
			anim.play(anim_name)


func trigger_normal_attack() -> void:
	_start_action("normal_attack")


func trigger_skill_1() -> void:
	_start_action("skill_1")


func trigger_skill_2() -> void:
	_start_action("skill_2")


func trigger_skill_3() -> void:
	_start_action("skill_3")


func trigger_hurt(from_pos: Variant = null) -> void:
	if from_pos is Vector2:
		var hit_dir: Vector2 = global_position - (from_pos as Vector2)
		if hit_dir.length() > 0.001:
			_update_facing(hit_dir)
	is_acting = false
	_start_action("hurt")


func _start_action(prefix: String) -> void:
	if is_acting or not anim or not anim.sprite_frames:
		return

	var anim_name := "%s_%s" % [prefix, facing_dir]
	if anim.sprite_frames.has_animation(anim_name):
		is_acting = true
		velocity = Vector2.ZERO
		anim.play(anim_name)


func _on_animation_finished() -> void:
	if is_acting:
		is_acting = false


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
