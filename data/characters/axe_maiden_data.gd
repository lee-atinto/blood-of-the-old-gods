class_name AxeMaidenData
extends Resource

@export_group("Character Info")
@export var rarity := "Legendary"
@export var has_vfx := false

@export_group("Base Stats")
@export_range(1, 100, 1) var level := 1
@export var max_hp := 100.0
@export var walk_speed := 140.0
@export var run_speed := 280.0
@export var run_threshold := 0.75
@export var snap_deploy_to_enemy := true
@export var auto_aim_enabled := true

@export_group("Basic Attack (Normal & Hold)")
@export var normal_attack_range := 90.0
@export var normal_attack_damage := 25.0
@export var hold_attack_range := 110.0
@export var hold_attack_damage := 40.0
@export var hold_attack_threshold := 0.35
@export var normal_attack_last_frame_hold := 0.0

@export_group("Skill 1 - Whirling Axe")
@export var skill_1_name := "Whirling Axe"
@export var skill_1_cooldown := 0.0

@export_group("Skill 2 - Earth Shatter")
@export var skill_2_name := "Earth Shatter"
@export var skill_2_cooldown := 0.0

@export_group("Skill 3 - War Cry")
@export var skill_3_name := "War Cry"
@export var skill_3_cooldown := 0.0

@export_group("Skill 4 - Spell Cast")
@export var skill_4_name := "spell cast"
@export var skill_4_cooldown := 0.0

@export_group("Skill 5 - Crimson Judgement")
@export var skill_5_name := "Crimson Judgement"
@export var skill_5_cooldown := 0.0


func get_skill_names() -> Dictionary:
	return {
		"basic": "Basic Attack",
		"skill_1": skill_1_name,
		"skill_2": skill_2_name,
		"skill_3": skill_3_name,
		"skill_4": skill_4_name,
		"skill_5": skill_5_name
	}


func set_level(new_level: int) -> void:
	level = clampi(new_level, 1, 100)


func level_up(amount: int = 1) -> void:
	set_level(level + amount)


func get_scaled_value(base_value: float, per_level_value: float, scale_type: String = "linear") -> float:
	var lvl_offset := maxi(0, level - 1)
	if scale_type == "percent":
		return base_value * (1.0 + (per_level_value * lvl_offset))
	return base_value + (per_level_value * lvl_offset)