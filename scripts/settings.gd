extends Node
## Global game settings (camera feel), persisted to user://settings.cfg.

var pan_speed := 800.0
var zoom_step := 0.1
var edge_margin := 20.0

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		pan_speed = float(cf.get_value("camera", "pan_speed", 800.0))
		zoom_step = float(cf.get_value("camera", "zoom_step", 0.1))
		edge_margin = float(cf.get_value("camera", "edge_margin", 20.0))

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("camera", "pan_speed", pan_speed)
	cf.set_value("camera", "zoom_step", zoom_step)
	cf.set_value("camera", "edge_margin", edge_margin)
	cf.save("user://settings.cfg")