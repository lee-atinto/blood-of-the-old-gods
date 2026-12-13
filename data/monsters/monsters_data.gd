extends Resource
class_name MonsterData

enum MonsterType {
	CORRUPTED_BOAR,
	CORRUPTED_BEAR,
	CORRUPTED_WOLF,
	FUNGAL_TREE,
	SACRED_TREANT
}

@export var monster_type: MonsterType = MonsterType.CORRUPTED_BOAR:
	set(value):
		monster_type = value
		apply_preset(value)

@export var monster_name: String = "corrupted boar"
@export var max_health: int = 100
@export var damage: int = 10
@export var alert_range: float = 55.0
@export var range_alert: float = 280.0
@export var alert_duration: float = 5.0
@export var attack_range: float = 64.0
@export var is_stationary: bool = false

@export_group("Movement & Free Patrol")
@export var patrol_speed: float = 65.0
@export var patrol_distance: float = 320.0
@export var patrol_wait_min: float = 1.0
@export var patrol_wait_max: float = 2.5
@export var max_patrol_move_time: float = 5.0
@export var chase_speed: float = 130.0
@export var circle_radius: float = 48.0
@export var circle_angular_speed: float = 1.6
@export var use_gravity: bool = false


func apply_preset(type: MonsterType = monster_type) -> void:
	match type:
		MonsterType.CORRUPTED_BOAR:
			monster_name = "corrupted boar"
			max_health = 100
			damage = 10
			patrol_speed = 65.0
			chase_speed = 130.0
			range_alert = 280.0
			alert_duration = 5.0
			attack_range = 24.0
			is_stationary = false
		MonsterType.CORRUPTED_BEAR:
			monster_name = "corrupted bear"
			max_health = 180
			damage = 18
			patrol_speed = 50.0
			chase_speed = 110.0
			range_alert = 260.0
			alert_duration = 5.0
			attack_range = 28.0
			is_stationary = false
		MonsterType.CORRUPTED_WOLF:
			monster_name = "corrupted wolf"
			max_health = 90
			damage = 14
			patrol_speed = 80.0
			chase_speed = 165.0
			range_alert = 320.0
			alert_duration = 5.0
			attack_range = 24.0
			is_stationary = false
		MonsterType.FUNGAL_TREE:
			monster_name = "fungal tree"
			max_health = 160
			damage = 15
			patrol_speed = 0.0
			chase_speed = 0.0
			range_alert = 240.0
			alert_duration = 5.0
			attack_range = 72.0
			is_stationary = true
		MonsterType.SACRED_TREANT:
			monster_name = "sacred treant"
			max_health = 220
			damage = 20
			patrol_speed = 0.0
			chase_speed = 0.0
			range_alert = 260.0
			alert_duration = 5.0
			attack_range = 80.0
			is_stationary = true