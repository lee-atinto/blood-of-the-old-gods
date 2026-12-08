extends Resource
class_name MonsterData

@export var monster_name: String = "corrupted boar"
@export var max_health: int = 100
@export var damage: int = 10
@export var alert_range: float = 55.0

@export_group("Movement & Circle Pattern")
@export var patrol_speed: float = 65.0
@export var chase_speed: float = 130.0
@export var circle_radius: float = 48.0
@export var circle_angular_speed: float = 1.6
@export var use_gravity: bool = false