extends Node2D

@export var show_text := false
@export var hide_when_full := false
@export var bar_scale := Vector2.ONE

var _bar_node: Range = null
var _hp_text: Label = null
var _current_hp := 100.0
var _max_hp := 100.0


func _ready() -> void:
	scale = bar_scale
	_resolve_nodes()
	_refresh_ui()


func _resolve_nodes() -> void:
	var named_bar := get_node_or_null("Bar")
	if named_bar is Range:
		_bar_node = named_bar as Range
	else:
		for child in find_children("*", "Range", true, false):
			if child is Range:
				_bar_node = child as Range
				break

	var named_lbl := get_node_or_null("HpText")
	if named_lbl is Label:
		_hp_text = named_lbl as Label
	else:
		for child in find_children("*", "Label", true, false):
			if child is Label:
				_hp_text = child as Label
				break


func set_health(current_val: float, max_val: float) -> void:
	if _bar_node == null:
		_resolve_nodes()
	_max_hp = maxf(1.0, max_val)
	_current_hp = clampf(current_val, 0.0, _max_hp)
	_refresh_ui()


func _refresh_ui() -> void:
	if _bar_node:
		_bar_node.min_value = 0.0
		_bar_node.max_value = _max_hp
		_bar_node.value = _current_hp

	if _hp_text:
		_hp_text.visible = show_text
		if show_text:
			_hp_text.text = "%d / %d" % [int(ceil(_current_hp)), int(ceil(_max_hp))]

	if hide_when_full:
		visible = _current_hp < _max_hp and _current_hp > 0.0
	else:
		visible = true