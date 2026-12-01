class_name SilverstormFrostData
extends Resource

@export_group("Base Stats")
@export var max_hp := 100.0
@export var walk_speed := 140.0
@export var snap_deploy_to_enemy := true

@export_group("Normal Attack")
@export var normal_attack_range := 90.0
@export var normal_attack_damage := 25.0
@export var normal_attack_last_frame_hold := 0.0

@export_group("Skill 1 - Shield")
@export var skill_1_range := 0.0
@export var skill_1_shield_amount := 35.0
@export var skill_1_shield_cooldown := 20.0
@export var skill_1_cooldown := 25.0

@export_group("Skill 2 - Shield, Reflect & Slow")
@export var skill_2_range := 160.0
@export var skill_2_shield_amount := 20.0
@export var skill_2_shield_cooldown := 15.0
@export var skill_2_vfx_scale := 2.0
@export var skill_2_reflect_damage := 15.0
@export var skill_2_slow_amount := 25.0
@export var skill_2_slow_duration := 4.0
@export var skill_2_cooldown := 35.0

@export_group("Skill 3 - Attack Boost & Slow Synergy")
@export var skill_3_range := 220.0
@export var skill_3_vfx_scale := 2.0
@export var skill_3_attack_boost_percent := 3.0
@export var skill_3_attack_boost_duration := 30.0
@export var skill_3_hits_per_slow_enemy := 2
@export var skill_3_cooldown := 30.0

@export_group("Skill 4 - Large Area Damage & Slow")
@export var skill_4_area_radius := 240.0
@export var skill_4_vfx_scale := 6.0
@export var skill_4_damage := 200.0
@export var skill_4_slow_amount := 30.0
@export var skill_4_slow_duration := 5.0
@export var skill_4_cooldown := 60.0