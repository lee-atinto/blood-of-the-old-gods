class_name SeraphData
extends Resource

@export_group("Base Stats")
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