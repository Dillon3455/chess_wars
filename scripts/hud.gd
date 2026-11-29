extends CanvasLayer
## Screen-space HUD:
##   - top-right:    hourglass + tick counter (left) + minimap (right)
##   - bottom-right: resource counter above the action buttons
##   - bottom-left:  chat (above) + player HP (below)
## Emits action_pressed(action_id) when a button is clicked.

signal action_pressed(action_id: String)

const MARGIN := 20.0
const GAP := 8.0
const BUTTON_HEIGHT := 44.0
const PANEL_WIDTH := 200.0
const FONT_SIZE := 20
const MINIMAP_SIZE := 160.0
const HOURGLASS_SIZE := 48.0
const TICK_FONT_SIZE := 16
const CHAT_WIDTH := 260.0
const CHAT_HEIGHT := 120.0
const CHAT_MAX_LINES := 8

var _panel: VBoxContainer
var _res_bar: ResBar
var _shop_window: Control
var _hp_bar: HpBar
var _minimap: Minimap
var _hourglass: Hourglass
var _chat_log: Label
var _chat_input: LineEdit
var _chat_lines: Array[String] = []
var _board: Node2D
var _banner: Label
var _game_over := false
var _flash: ColorRect
var _respawn_label: Label
var _main_menu: Control
var _pause_menu: Control
var _over_restart: Button
var _inv_slots: Array[InvSlot] = []
var _scoreboard: Scoreboard
var _settings_menu: Control
var _pan_label: Label
var _zoom_label: Label
var _camera: Camera2D

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_bar(root)
	_build_bottom_right(root)
	_build_bottom_left(root)
	_build_banner(root)
	_build_flash(root)
	_build_respawn(root)
	_build_main_menu(root)
	_build_pause_menu(root)
	_build_settings(root)
	_build_shop(root)
	_main_menu.visible = true
	get_tree().paused = true

func _build_bottom_left(root: Control) -> void:
	var box := VBoxContainer.new()
	box.name = "BottomLeft"
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.anchor_left = 0.0
	box.anchor_right = 0.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = MARGIN
	box.offset_right = MARGIN + CHAT_WIDTH
	box.offset_top = -MARGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.grow_horizontal = Control.GROW_DIRECTION_END
	box.add_theme_constant_override("separation", 4)
	root.add_child(box)

	_chat_log = Label.new()
	_chat_log.name = "Log"
	_chat_log.text = "Чат:"
	_chat_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_log.custom_minimum_size = Vector2(CHAT_WIDTH, CHAT_HEIGHT)
	_chat_log.add_theme_font_size_override("font_size", 16)
	_chat_log.add_theme_color_override("font_color", Color("ffffff"))
	_chat_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_chat_log.add_theme_constant_override("outline_size", 4)
	box.add_child(_chat_log)

	_chat_input = LineEdit.new()
	_chat_input.name = "Input"
	_chat_input.placeholder_text = "Сообщение..."
	_chat_input.custom_minimum_size = Vector2(CHAT_WIDTH, 32)
	_chat_input.add_theme_font_size_override("font_size", 16)
	_chat_input.text_submitted.connect(_on_chat_submit)
	box.add_child(_chat_input)

	var hp_gap := Control.new()
	hp_gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(hp_gap)

	_hp_bar = HpBar.new()
	_hp_bar.name = "HpBar"
	_hp_bar.custom_minimum_size = Vector2(CHAT_WIDTH, 22)
	box.add_child(_hp_bar)

func _build_respawn(root: Control) -> void:
	_respawn_label = Label.new()
	_respawn_label.name = "Respawn"
	_respawn_label.set_anchors_preset(Control.PRESET_CENTER)
	_respawn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_label.add_theme_font_size_override("font_size", 28)
	_respawn_label.add_theme_color_override("font_color", Color("9ad1ff"))
	_respawn_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_respawn_label.add_theme_constant_override("outline_size", 6)
	_respawn_label.visible = false
	root.add_child(_respawn_label)

func set_respawn(ticks: int) -> void:
	if ticks > 0:
		_respawn_label.text = "Возрождение через %d тиков" % ticks
		_respawn_label.visible = true
	else:
		_respawn_label.visible = false

func _build_flash(root: Control) -> void:
	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.8, 0.1, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)

func _on_player_damaged(_amount: int) -> void:
	_flash.color.a = 0.35
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.3)

func _build_banner(root: Control) -> void:
	_banner = Label.new()
	_banner.name = "Banner"
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 48)
	_banner.add_theme_color_override("font_color", Color("ffd27a"))
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.visible = false
	root.add_child(_banner)
	_over_restart = Button.new()
	_over_restart.name = "OverRestart"
	_over_restart.text = "Заново (R)"
	_over_restart.set_anchors_preset(Control.PRESET_CENTER)
	_over_restart.offset_left = -110
	_over_restart.offset_right = 110
	_over_restart.offset_top = 80
	_over_restart.offset_bottom = 124
	_over_restart.add_theme_font_size_override("font_size", 20)
	_over_restart.pressed.connect(_restart)
	_over_restart.visible = false
	root.add_child(_over_restart)

func _on_game_over(winner: String) -> void:
	_game_over = true
	var title := "ПОБЕДА!" if winner == "white" else "ПОРАЖЕНИЕ"
	var eaten := 0
	var ticks := 0
	if _board != null:
		eaten = _board.player_eaten
		ticks = _board.tick_index
	_banner.text = "%s\nТиков: %d · Съедено: %d" % [title, ticks, eaten]
	_banner.visible = true
	_over_restart.visible = true

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _settings_menu.visible:
			_close_settings()
			get_viewport().set_input_as_handled()
			return
		if _main_menu.visible or _game_over:
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if _game_over and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()

func _on_king_captured(team: String) -> void:
	var who := "белых" if team == "white" else "чёрных"
	_add_system("Король %s съеден — возрождение отключено!" % who)

func _add_system(text: String) -> void:
	_chat_lines.append("Система: " + text)
	while _chat_lines.size() > CHAT_MAX_LINES:
		_chat_lines.remove_at(0)
	_chat_log.text = "\n".join(_chat_lines)

func _on_chat_submit(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed == "":
		return
	_chat_lines.append("Игрок: " + trimmed)
	while _chat_lines.size() > CHAT_MAX_LINES:
		_chat_lines.remove_at(0)
	_chat_log.text = "\n".join(_chat_lines)
	_chat_input.text = ""
	_chat_input.release_focus()

func _build_top_bar(root: Control) -> void:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = -(MINIMAP_SIZE + GAP + HOURGLASS_SIZE + MARGIN)
	bar.offset_right = -MARGIN
	bar.offset_top = MARGIN
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.add_theme_constant_override("separation", GAP)
	root.add_child(bar)

	var hour_box := VBoxContainer.new()
	hour_box.name = "HourBox"
	hour_box.add_theme_constant_override("separation", 2)
	bar.add_child(hour_box)

	_hourglass = Hourglass.new()
	_hourglass.name = "Hourglass"
	_hourglass.custom_minimum_size = Vector2(HOURGLASS_SIZE, HOURGLASS_SIZE)
	_hourglass.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hour_box.add_child(_hourglass)

	var tick_label := Label.new()
	tick_label.name = "TickLabel"
	tick_label.text = "1"
	tick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tick_label.add_theme_font_size_override("font_size", TICK_FONT_SIZE)
	tick_label.add_theme_color_override("font_color", Color("ffffff"))
	tick_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	tick_label.add_theme_constant_override("outline_size", 4)
	hour_box.add_child(tick_label)

	var map_box := VBoxContainer.new()
	map_box.name = "MapBox"
	map_box.add_theme_constant_override("separation", 4)
	bar.add_child(map_box)

	_minimap = Minimap.new()
	_minimap.name = "Minimap"
	_minimap.custom_minimum_size = Vector2(MINIMAP_SIZE, MINIMAP_SIZE)
	map_box.add_child(_minimap)

	_scoreboard = Scoreboard.new()
	_scoreboard.name = "Scoreboard"
	_scoreboard.custom_minimum_size = Vector2(MINIMAP_SIZE, 60)
	map_box.add_child(_scoreboard)

func _build_bottom_right(root: Control) -> void:
	_panel = VBoxContainer.new()
	_panel.name = "Panel"
	_anchor_bottom_right(_panel)
	_panel.add_theme_constant_override("separation", GAP)
	root.add_child(_panel)

	_res_bar = ResBar.new()
	_res_bar.name = "ResBar"
	_res_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_child(_res_bar)

	var inv_row := HBoxContainer.new()
	inv_row.name = "InvRow"
	inv_row.add_theme_constant_override("separation", 2)
	_panel.add_child(inv_row)
	for i in 5:
		var slot := InvSlot.new()
		slot.name = "InvSlot%d" % i
		slot.key_label = str(i + 1)
		inv_row.add_child(slot)
		slot.custom_minimum_size = Vector2(36, 36)
		_inv_slots.append(slot)

func _anchor_bottom_right(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = -PANEL_WIDTH - MARGIN
	c.offset_right = -MARGIN
	c.offset_top = -MARGIN
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Color("ffffff"))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	return label

func _add_shop_button(text: String, action_id: String) -> void:
	var button := Button.new()
	button.name = action_id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_shop.bind(action_id))
	_panel.add_child(button)

func _on_shop(action_id: String) -> void:
	if _board == null:
		return
	match action_id:
		"up_radius":
			_board.upgrade_radius()
		"up_hp":
			_board.upgrade_hp()
		"buy_block":
			_board.buy_block()

func _add_button(text: String, action_id: String) -> void:
	var button := Button.new()
	button.name = action_id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_button.bind(action_id))
	_panel.add_child(button)

func set_board(board: Node2D) -> void:
	_board = board
	_minimap.board = board
	_scoreboard.board = board
	board.king_captured.connect(_on_king_captured)
	board.game_over.connect(_on_game_over)
	board.player_damaged.connect(_on_player_damaged)
	board.respawn_countdown.connect(set_respawn)
	board.blocks_changed.connect(set_blocks)

func set_blocks(count: int) -> void:
	if not _inv_slots.is_empty():
		_inv_slots[0].count = count
		_inv_slots[0].queue_redraw()

func set_camera(camera: Camera2D) -> void:
	_camera = camera
	_minimap.camera = camera

func on_tick(_tick_index: int = 0) -> void:
	_hourglass.spin()

func set_resources(values: Dictionary) -> void:
	_res_bar.set_values(values)

func set_hp(hp: int, max_hp: int) -> void:
	_hp_bar.set_values(hp, max_hp)

func set_button_text(action_id: String, text: String) -> void:
	var button := _panel.get_node_or_null(action_id) as Button
	if button != null:
		button.text = text

func _build_main_menu(root: Control) -> void:
	_main_menu = Control.new()
	_main_menu.name = "MainMenu"
	_main_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_main_menu)
	var bg := TextureRect.new()
	bg.texture = _gradient_tex()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "ChessWars"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("ffd257"))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "BedWars в шахматах"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color("9aa4b2"))
	box.add_child(sub)
	box.add_child(_spacer(14))
	var play := _menu_button(box, "Играть", _start_game, true)
	play.custom_minimum_size = Vector2(280, 0)
	_menu_button(box, "Настройки", _open_settings, false)
	var quit := _menu_button(box, "Выход", _quit, false)
	quit.custom_minimum_size = Vector2(280, 0)
	box.add_child(_spacer(8))
	var hint := Label.new()
	hint.text = "WASD — движение · ЛКМ/1 — блок · ПКМ — действие · Esc — пауза"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("6b7280"))
	box.add_child(hint)

func _build_pause_menu(root: Control) -> void:
	_pause_menu = Control.new()
	_pause_menu.name = "PauseMenu"
	_pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_pause_menu)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	_pause_menu.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "Пауза"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color("ffffff"))
	box.add_child(title)
	box.add_child(_spacer(6))
	_menu_button(box, "Продолжить", _resume, true)
	_menu_button(box, "Главное меню", _goto_main_menu, false)
	_menu_button(box, "Настройки", _open_settings, false)
	_menu_button(box, "Выход", _quit, false)
	_pause_menu.visible = false

func _menu_button(parent: Node, text: String, cb: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var base := Color("#2a6fb0") if primary else Color("#2b2f3a")
	var hover := Color("#3a8fd8") if primary else Color("#3a3f4d")
	b.add_theme_stylebox_override("normal", _sb(base))
	b.add_theme_stylebox_override("hover", _sb(hover))
	b.add_theme_stylebox_override("pressed", _sb(base.darkened(0.25)))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _sb(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func _gradient_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color("#16202e"))
	g.set_color(1, Color("#07080c"))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 1)
	return t

func _build_settings(root: Control) -> void:
	_settings_menu = Control.new()
	_settings_menu.name = "SettingsMenu"
	_settings_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_settings_menu)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.88)
	_settings_menu.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := Label.new()
	title.text = "Настройки"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)
	box.add_child(_spacer(6))
	_pan_label = _make_label("Скорость камеры: %d" % int(Settings.pan_speed))
	_pan_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_pan_label)
	var pan_row := HBoxContainer.new()
	pan_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pan_row.add_theme_constant_override("separation", 12)
	box.add_child(pan_row)
	_small_button(pan_row, "−", func() -> void: _adjust_pan(-50.0))
	_small_button(pan_row, "+", func() -> void: _adjust_pan(50.0))
	_zoom_label = _make_label("Шаг зума: %.2f" % Settings.zoom_step)
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_zoom_label)
	var zoom_row := HBoxContainer.new()
	zoom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	zoom_row.add_theme_constant_override("separation", 12)
	box.add_child(zoom_row)
	_small_button(zoom_row, "−", func() -> void: _adjust_zoom(-0.02))
	_small_button(zoom_row, "+", func() -> void: _adjust_zoom(0.02))
	box.add_child(_spacer(8))
	_menu_button(box, "Назад", _close_settings, false)
	_settings_menu.visible = false

func _small_button(parent: Node, txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(52, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	parent.add_child(b)

func _adjust_pan(d: float) -> void:
	Settings.pan_speed = clampf(Settings.pan_speed + d, 200.0, 2000.0)
	Settings.save_settings()
	if _camera != null:
		_camera.pan_speed = Settings.pan_speed
	_pan_label.text = "Скорость камеры: %d" % int(Settings.pan_speed)

func _adjust_zoom(d: float) -> void:
	Settings.zoom_step = clampf(Settings.zoom_step + d, 0.02, 0.5)
	Settings.save_settings()
	if _camera != null:
		_camera.zoom_step = Settings.zoom_step
	_zoom_label.text = "Шаг зума: %.2f" % Settings.zoom_step

func _open_settings() -> void:
	_settings_menu.visible = true

func _close_settings() -> void:
	_settings_menu.visible = false

func _build_shop(root: Control) -> void:
	_shop_window = Control.new()
	_shop_window.name = "ShopWindow"
	_shop_window.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_shop_window.offset_top = -150
	_shop_window.offset_bottom = -20
	_shop_window.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_shop_window)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_window.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)
	var title := _make_label("Магазин")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_shop_button(box, "Радиус +1 — 30 зол.", "up_radius")
	_shop_button(box, "HP +20 — 30 алм.", "up_hp")
	_shop_button(box, "4 блока — 4 железа", "buy_block")
	_shop_window.visible = false

func _shop_button(parent: Node, txt: String, id: String) -> void:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(260, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(_buy_upgrade.bind(id))
	parent.add_child(b)

func _buy_upgrade(id: String) -> void:
	if _board == null:
		return
	match id:
		"up_radius":
			_board.upgrade_radius()
		"up_hp":
			_board.upgrade_hp()
		"buy_block":
			_board.buy_block()

func _process(_d: float) -> void:
	if _board != null and _shop_window != null:
		_shop_window.visible = _board.near_shop() and not _game_over and not _main_menu.visible and not get_tree().paused

func _toggle_pause() -> void:
	if get_tree().paused:
		_resume()
	else:
		_pause()

func _pause() -> void:
	get_tree().paused = true
	_pause_menu.visible = true

func _resume() -> void:
	get_tree().paused = false
	_pause_menu.visible = false

func _start_game() -> void:
	_main_menu.visible = false
	get_tree().paused = false

func _goto_main_menu() -> void:
	get_tree().paused = true
	get_tree().reload_current_scene()

func _quit() -> void:
	get_tree().quit()

func _restart() -> void:
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not _main_menu.visible and not _game_over and not get_tree().paused:
			_pause()

func _on_button(action_id: String) -> void:
	action_pressed.emit(action_id)
