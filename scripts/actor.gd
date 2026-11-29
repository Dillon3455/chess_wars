class_name Actor
extends RefCounted
## A moving piece (player or enemy). Both teams use the same class.

var cell: Vector2i
var visual: Vector2
var team: String
var kind: String
var hp: int
var max_hp: int
var can_respawn: bool
var respawn_ticks: int

func _init(p_cell: Vector2i, p_team: String, p_kind: String, p_hp: int = 100) -> void:
	cell = p_cell
	team = p_team
	kind = p_kind
	hp = p_hp
	max_hp = p_hp
	can_respawn = true
	respawn_ticks = 0

func is_enemy() -> bool:
	return team == "black" and kind == "p"