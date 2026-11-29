extends Node2D

@export var rise_distance := 28.0
@export var pop_scale := 1.2
@export var duration := 0.75
@export var heal_color := Color(0.28, 0.96, 0.45, 1.0)
@export var buff_color := Color(0.45, 0.82, 1.0, 1.0)
@export var shield_color := Color(0.98, 0.84, 0.28, 1.0)

@onready var label: Label = get_node_or_null("Label") as Label

var _tween: Tween = null


func _ready() -> void:
	if not label:
		for child in get_children():
			if child is Label:
				label = child as Label
				break

	if label:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.modulate.a = 0.0


func show_heal(amount: float, prefix: String = "+") -> void:
	var rounded := roundi(amount)
	if rounded <= 0:
		return
	_play_popup("%s%d HP" % [prefix, rounded], heal_color)


func show_buff(text: String, custom_color: Color = Color.TRANSPARENT) -> void:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return
	var col := custom_color if custom_color.a > 0.01 else buff_color
	_play_popup(cleaned.to_upper(), col)


func show_shield(amount: float, label_text: String = "SHIELD") -> void:
	var rounded := roundi(amount)
	if rounded > 0:
		_play_popup("+%d %s" % [rounded, label_text.to_upper()], shield_color)
	else:
		_play_popup(label_text.to_upper(), shield_color)


func _play_popup(text_value: String, tint: Color) -> void:
	if not label:
		queue_free()
		return

	if _tween and _tween.is_valid():
		_tween.kill()

	label.text = text_value
	label.modulate = Color(tint.r, tint.g, tint.b, 1.0)
	label.scale = Vector2(0.65, 0.65)
	label.position = Vector2(-label.size.x * 0.5, -label.size.y * 0.5)

	var start_pos := global_position
	var end_pos := start_pos + Vector2(randf_range(-6.0, 6.0), -rise_distance)

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(label, "scale", Vector2(pop_scale, pop_scale), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "global_position", end_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tween.chain()
	_tween.tween_property(label, "scale", Vector2.ONE, 0.08)
	_tween.tween_interval(maxf(0.1, duration * 0.45))
	_tween.tween_property(label, "modulate:a", 0.0, maxf(0.15, duration * 0.35))
	_tween.finished.connect(queue_free)