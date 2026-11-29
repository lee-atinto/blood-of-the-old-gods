class_name StreetAssassinData
extends Resource

signal level_changed(new_level: int, computed_stats: Dictionary)
signal buff_state_changed(buff_name: String, active: bool, remaining: float)

@export var character_id := "street_assassin"
@export var display_name := "Street Assassin"
@export var role := "Skirmisher / Crowd Control"
@export var archetype := "Agile Street Fighter"
@export_multiline var bio := ""

@export_range(1, 100, 1) var level := 10:
	set(value):
		level = clampi(value, 1, 100)
		level_changed.emit(level, get_stats_for_level())

@export var base_max_hp := 100.0
@export var hp_per_level := 15.0
@export var walk_speed := 140.0
@export var base_attack := 25.0
@export var attack_per_level := 4.0
@export var base_defense := 10.0
@export var defense_per_level := 2.0
@export var crit_chance := 0.05
@export var crit_multiplier := 1.5

@export var skill_1_duration := 20.0
@export var skill_2_duration := 10.0
@export var base_skill_3_damage := 30.0
@export var skill_3_damage_per_level := 5.0
@export var base_skill_4_damage := 45.0
@export var skill_4_damage_per_level := 7.5

@export var skills: Dictionary = {
	"normal_attack": {"range": 600.0},
	"skill_1": {"range": 600.0, "cooldown": 20.0, "vfx_stay_duration": 5.0, "vfx_scale": 2.25},
	"skill_2": {"range": 600.0, "cooldown": 25.0, "vfx_stay_duration": -1.0, "vfx_scale": 1.5},
	"skill_3": {"range": 100.0, "cooldown": 25.0, "vfx_stay_duration": -1.0, "vfx_scale": 1.0},
	"skill_4": {"range": 800.0, "cooldown": 60.0, "vfx_stay_duration": -1.0, "vfx_scale": 1.0}
}

var _active_buffs: Dictionary = {}


func set_level(new_level: int) -> void:
	level = new_level


func get_stats_for_level() -> Dictionary:
	var lvl_offset := maxi(0, level - 1)
	var atk_mult := 1.0
	var spd_mult := 1.0
	var def_bonus := 0.0
	var crit_bonus := 0.0

	for buff_name in _active_buffs.keys():
		var b: Dictionary = _active_buffs[buff_name]
		atk_mult *= float(b.get("attack_mult", 1.0))
		spd_mult *= float(b.get("speed_mult", 1.0))
		def_bonus += float(b.get("defense_bonus", 0.0))
		crit_bonus += float(b.get("crit_chance_bonus", 0.0))

	return {
		"max_hp": base_max_hp + (hp_per_level * lvl_offset),
		"walk_speed": walk_speed * spd_mult,
		"attack": (base_attack + (attack_per_level * lvl_offset)) * atk_mult,
		"defense": base_defense + (defense_per_level * lvl_offset) + def_bonus,
		"crit_chance": clampf(crit_chance + crit_bonus, 0.0, 1.0),
		"crit_multiplier": crit_multiplier,
		"skill_1_duration": skill_1_duration,
		"skill_2_duration": skill_2_duration,
		"skill_3_damage": (base_skill_3_damage + (skill_3_damage_per_level * lvl_offset)) * atk_mult,
		"skill_4_damage": (base_skill_4_damage + (skill_4_damage_per_level * lvl_offset)) * atk_mult
	}


func apply_buff(buff_name: String, duration: float, attack_mult: float = 1.0, speed_mult: float = 1.0, defense_bonus: float = 0.0, crit_chance_bonus: float = 0.0) -> void:
	if buff_name.is_empty() or duration <= 0.0:
		return
	_active_buffs[buff_name] = {
		"remaining": duration,
		"attack_mult": attack_mult,
		"speed_mult": speed_mult,
		"defense_bonus": defense_bonus,
		"crit_chance_bonus": crit_chance_bonus
	}
	buff_state_changed.emit(buff_name, true, duration)


func tick_buffs(delta: float) -> void:
	if _active_buffs.is_empty() or delta <= 0.0:
		return
	var expired: Array[String] = []
	for buff_name in _active_buffs.keys():
		var b: Dictionary = _active_buffs[buff_name]
		var rem := float(b.get("remaining", 0.0)) - delta
		if rem <= 0.0:
			expired.append(str(buff_name))
		else:
			b["remaining"] = rem
			_active_buffs[buff_name] = b
	for name_key in expired:
		_active_buffs.erase(name_key)
		buff_state_changed.emit(name_key, false, 0.0)
