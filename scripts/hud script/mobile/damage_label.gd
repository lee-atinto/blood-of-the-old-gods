extends Node2D

@export var rise_height := 28.0
@export var horizontal_drift := 10.0
@export var pop_scale := 1.28
@export var normal_scale := 1.0
@export var pop_duration := 0.09
@export var float_duration := 0.36
@export var fade_duration := 0.16

@export var normal_color := Color(1.0, 0.96, 0.82, 1.0)
@export var crit_color := Color(1.0, 0.24, 0.16, 1.0)
@export var skill_color := Color(1.0, 0.78, 0.22, 1.0)
@export var status_color := Color(0.68, 0.88, 1.0, 1.0)

@onready var value_label: Label = get_node_or_null("ValueLabel") as Label

var _tween: Tween = null


func _ready() -> void:
	z_index = 50
	top_level = true
	if value_label == null:
		value_label = Label.new()
		value_label.name = "ValueLabel"
		add_child(value_label)


func show_damage(amount: float, is_crit: bool = false, action_name: String = "", custom_text: String = "") -> void:
	if not is_inside_tree():
		await ready
	if not value_label:
		return

	var display_str := custom_text
	if display_str.is_empty():
		var rounded := int(round(amount))
		if rounded <= 0 and amount > 0.0:
			display_str = "%.1f" % amount
		else:
			display_str = str(rounded)
		if is_crit:
			display_str = "%s!" % display_str

	value_label.text = display_str

	var chosen_color := normal_color
	if not custom_text.is_empty():
		chosen_color = status_color
	elif is_crit:
		chosen_color = crit_color
	elif action_name.begins_with("skill_"):
		chosen_color = skill_color

	value_label.modulate = chosen_color
	modulate.a = 1.0

	var start_pos := global_position
	var side := -1.0 if randf() < 0.5 else 1.0
	var drift_x := side * randf_range(horizontal_drift * 0.4, horizontal_drift)
	var peak_pos := start_pos + Vector2(drift_x * 0.45, -rise_height * 0.65)
	var end_pos := start_pos + Vector2(drift_x, -rise_height)

	var target_s := pop_scale if is_crit else normal_scale
	scale = Vector2.ONE * (target_s * 0.72)

	if _tween and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	_tween.set_parallel(false)

	var pop_step := _tween.tween_property(self, "scale", Vector2.ONE * target_s, pop_duration)
	pop_step.set_trans(Tween.TRANS_BACK)
	pop_step.set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "global_position", peak_pos, pop_duration)

	var settle_step := _tween.tween_property(self, "scale", Vector2.ONE * (normal_scale * 0.95), float_duration * 0.55)
	settle_step.set_trans(Tween.TRANS_QUAD)
	settle_step.set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "global_position", end_pos, float_duration)

	var fade_step := _tween.tween_property(self, "modulate:a", 0.0, fade_duration)
	fade_step.set_trans(Tween.TRANS_QUAD)
	fade_step.set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE * (normal_scale * 0.8), fade_duration)

	_tween.finished.connect(queue_free)