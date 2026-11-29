extends Node2D
## Wires the board and the HUD together.

@onready var board: Node2D = $Board
@onready var hud: CanvasLayer = $HUD
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	hud.action_pressed.connect(_on_action)
	board.resources_changed.connect(hud.set_resources)
	board.hp_changed.connect(hud.set_hp)
	hud.set_resources(board.res_dict())
	hud.set_hp(board.player_hp, board.player_max_hp)
	hud.set_board(board)
	hud.set_camera(camera)
	board.ticked.connect(hud.on_tick)
	hud.set_blocks(board.blocks)
	camera.follow_target = board._player_node

func _on_action(action_id: String) -> void:
	match action_id:
		"place_block":
			board.set_build_mode(not board.build_mode)
			hud.set_button_text("place_block", "Выход" if board.build_mode else "Поставить блок")
