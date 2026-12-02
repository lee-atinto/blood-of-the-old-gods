class_name SeraphData
extends Resource

@export_group("Base Stats")
@export_range(1, 100, 1) var level := 1
@export var max_hp := 100.0
@export var walk_speed := 140.0
@export var snap_deploy_to_enemy := true
@export var auto_aim_enabled := true

@export_group("Normal Attack")
@export var normal_attack_range := 600.0
@export var normal_attack_damage := 30.0
@export var normal_attack_vfx_travel_speed := 900.0
@export var normal_attack_last_frame_hold := 0.0

@export_group("Skill 1 - Health Regen & Shield")
@export var skill_1_vfx_scale := 2.0
@export var skill_1_regen_per_sec := 3.0
@export var skill_1_regen_duration := 10.0
@export var skill_1_shield_amount := 35.0
@export var skill_1_shield_duration := 15.0
@export var skill_1_cooldown := 25.0

@export_group("Skill 2 - Long Range Landing AoE")
@export var skill_2_range := 800.0
@export var skill_2_area_radius := 130.0
@export var skill_2_damage := 35.0
@export var skill_2_vfx_scale := 2.0
@export var skill_2_cooldown := 30.0

@export_group("Skill 3 - Small Area Damage")
@export var skill_3_range := 800.0
@export var skill_3_area_radius := 95.0
@export var skill_3_damage := 45.0
@export var skill_3_vfx_scale := 2.0
@export var skill_3_cooldown := 30.0

@export_group("Skill 4 - Solo Heal")
@export var skill_4_vfx_scale := 2.0
@export var skill_4_heal_percent := 25.0
@export var skill_4_cooldown := 60.0


func set_level(new_level: int) -> void:
	level = clampi(new_level, 1, 100)


func level_up(amount: int = 1) -> void:
	set_level(level + amount)


func get_scaled_value(base_value: float, per_level_value: float, scale_type: String = "linear") -> float:
	var lvl_offset := maxi(0, level - 1)
	if scale_type == "percent":
		return base_value * (1.0 + (per_level_value * lvl_offset))
	return base_value + (per_level_value * lvl_offset)