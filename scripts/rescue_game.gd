extends Control
## Coastal campaign presentation. All actions still use the deterministic puzzle model.
const RescueLevel = preload("res://scripts/rescue_level.gd")
const BoardView = preload("res://scripts/board_view.gd")
const LevelCatalog = preload("res://scripts/level_catalog.gd")
const CampaignProgress = preload("res://scripts/campaign_progress.gd")
const MissionScroll = preload("res://scripts/mission_scroll.gd")
const MissionSession = preload("res://scripts/mission_session.gd")
const Guidance = preload("res://scripts/mission_guidance.gd")
const RescueAudio = preload("res://scripts/rescue_audio.gd")
const HeroLines = preload("res://scripts/hero_lines.gd")
const Crew = preload("res://scripts/crew_progression.gd")
const Insignia = preload("res://scripts/crew_insignia.gd")
const District = preload("res://scripts/district_recovery.gd")
const UI = preload("res://scripts/coastal_style.gd")
const ICONS = {
	"back": preload("res://assets/ui/back.svg"), "undo": preload("res://assets/ui/undo.svg"),
	"restart": preload("res://assets/ui/restart.svg"), "levels": preload("res://assets/ui/levels.svg"),
	"play": preload("res://assets/ui/play.svg"), "check": preload("res://assets/ui/check.svg"),
	"lock": preload("res://assets/ui/lock.svg"),
}
var crew_path := "user://rescue_crew_v1.cfg"
var crew: RefCounted
var crew_picker: OptionButton
var crew_notice: Label
var district_view: Control
var victory_quote: Label
var _insignias: Array[Control] = []
var _unlocks_before: Array[String] = []
var catalog = LevelCatalog.new()
var progress = CampaignProgress.new()
var level = RescueLevel.new()
var current_index: int = 0
var moving: bool = false
var screen: String = "menu"
var board
var title_label: Label
var objective_label: Label
var status_label: Label
var firefighter_button: Button
var engineer_button: Button
var ranger_button: Button
var location_buttons: Array[Button] = []
var location_index: int = 0
var district_label: Label
var victory_illustration: TextureRect
var undo_button: Button
var restart_button: Button
var levels_button: Button
var next_button: Button
var menu_panel: VBoxContainer
var menu_scroll: ScrollContainer
var play_panel: VBoxContainer
var victory_panel: VBoxContainer
var victory_scroll: ScrollContainer
var level_buttons: Array[Button] = []
var completion_label: Label
var moves_label: Label
var moves_card: PanelContainer
var back_button: Button
var victory_moves: Label
var victory_best: Label
var victory_next: Label
var victory_message: Label
var victory_undo: Button
var status_portrait: TextureRect
var _safe_margin: MarginContainer
var _hero: TextureRect
var _victory_saved: bool = false
var session_path := "user://rescue_session_v1.json"
var session: RefCounted
var commands: Array = []
var hint_stage := 0
var guidance_key := ""
var training_prompt_key := ""
var resume_saved := true
var resume_button: Button
var hint_button: Button
var pending_resume: Dictionary = {}
var audio: Node
var audio_settings_path := "user://rescue_audio_v1.cfg"
var music_button: Button
var sound_button: Button
var audio_notice: Label
var _best_before_mission: int = -1
var _victory_new_best: bool = false
var victory_stars: Label
var profile_rank: Label
var profile_xp: Label
var profile_bar: ProgressBar
var profile_badges: Label
var hero_lines = HeroLines.new()
var hero_popup: PanelContainer
var hero_popup_text: Label
var hero_popup_portrait: TextureRect
var hero_popup_timer: Timer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	crew = Crew.new(crew_path)
	crew.validate_equipped(progress)
	session = MissionSession.new(session_path)
	audio = RescueAudio.new()
	audio.settings_path = audio_settings_path
	add_child(audio)
	_build_ui()
	resized.connect(_update_safe_area)
	_update_safe_area()
	location_index = 1 if progress.is_complete("10") else 0
	_show_menu()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(session) and screen == "play":
		_checkpoint()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "menu":
			get_tree().quit()
		else:
			_show_menu()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = UI.PAPER
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var ui_theme := Theme.new()
	ui_theme.default_font = UI.FONT
	ui_theme.default_font_size = 25
	theme = ui_theme
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)
	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 0)
	_safe_margin.add_child(shell)
	_build_header(shell)
	_build_menu(shell)
	_build_play(shell)
	_build_victory(shell)

func _build_header(shell: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.NAVY, UI.NAVY, 0, 14))
	shell.add_child(header)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	header.add_child(row)
	back_button = _button("", "back", UI.NAVY)
	back_button.custom_minimum_size = Vector2(96, 96)
	back_button.tooltip_text = "Back to missions"
	back_button.pressed.connect(_show_menu)
	row.add_child(back_button)
	title_label = UI.label("RESCUE TEAM", 37, true, Color.WHITE)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title_label)
	moves_card = PanelContainer.new()
	moves_card.add_theme_stylebox_override("panel", UI.box(Color("#e6eff0"), UI.NAVY, 12, 7))
	row.add_child(moves_card)
	moves_label = UI.label("Moves\n00", 25, true)
	moves_label.custom_minimum_size.x = 74
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moves_card.add_child(moves_label)

func _build_menu(shell: VBoxContainer) -> void:
	menu_panel = VBoxContainer.new()
	menu_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_constant_override("separation", 10)
	shell.add_child(menu_panel)
	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 12)
	menu_panel.add_child(audio_row)
	music_button = _button("")
	sound_button = _button("")
	for button in [music_button, sound_button]:
		button.custom_minimum_size.y = 64
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		audio_row.add_child(button)
	var crew_button := _button("CREW")
	crew_button.custom_minimum_size.y = 64
	crew_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_row.add_child(crew_button)
	crew_button.pressed.connect(func(): menu_scroll.stop_scrolling(); menu_scroll.ensure_control_visible(crew_picker))
	for button in [music_button, sound_button, crew_button]: button.add_theme_font_size_override("font_size", 22)
	music_button.pressed.connect(_toggle_music)
	sound_button.pressed.connect(_toggle_sound)
	audio_notice = UI.label("Audio preference could not be saved", 20, false, UI.MUTED)
	audio_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_panel.add_child(audio_notice)
	_refresh_audio_controls()
	resume_button = _button("RESUME MISSION", "play", UI.BLUE)
	resume_button.custom_minimum_size.y = 64
	resume_button.pressed.connect(_resume_mission)
	menu_panel.add_child(resume_button)
	var locations := HBoxContainer.new()
	locations.add_theme_constant_override("separation", 12)
	menu_panel.add_child(locations)
	for index in range(catalog.LOCATIONS.size()):
		var button := _button("")
		button.add_theme_font_size_override("font_size", 25)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_location.bind(index))
		locations.add_child(button)
		location_buttons.append(button)
	district_label = UI.label("", 30, true)
	district_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_panel.add_child(district_label)
	completion_label = UI.label("", 23)
	completion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_panel.add_child(completion_label)
	menu_scroll = MissionScroll.new()
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_panel.add_child(menu_scroll)
	var list_margin := MarginContainer.new()
	list_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left", "right"]:
		list_margin.add_theme_constant_override("margin_" + edge, 12)
	menu_scroll.add_child(list_margin)
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	list_margin.add_child(list)
	_build_profile(list)
	_hero = UI.picture(UI.HARBOR, 210)
	list.add_child(_hero)
	district_view = District.new()
	_hero.add_child(district_view)
	district_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index in range(catalog.count()):
		var button := _mission_card(index)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(_open_mission.bind(index))
		list.add_child(button)
		level_buttons.append(button)
	_build_crew(list)
	var footer := UI.label("Swipe anywhere to browse • Tap a mission to play", 22, false, UI.MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.custom_minimum_size.y = 44
	menu_panel.add_child(footer)

func _refresh_audio_controls() -> void:
	music_button.text = "MUSIC: " + ("ON" if audio.music_enabled else "OFF")
	sound_button.text = "SOUND: " + ("ON" if audio.effects_enabled else "OFF")
	music_button.tooltip_text = "Toggle background music"
	sound_button.tooltip_text = "Toggle action sounds"
	audio_notice.visible = not audio.settings_saved

func _toggle_music() -> void:
	audio.set_music_enabled(not audio.music_enabled)
	audio.play_cue("ui")
	_refresh_audio_controls()

func _toggle_sound() -> void:
	audio.set_effects_enabled(not audio.effects_enabled)
	audio.play_cue("ui")
	_refresh_audio_controls()

func _build_profile(parent: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color("#e6eff0"), UI.LINE, 18, 10))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	panel.add_child(content)
	profile_rank = UI.label("RESCUE RECRUIT", 26, true)
	content.add_child(profile_rank)
	profile_xp = UI.label("Level 1 · 0 XP", 21)
	content.add_child(profile_xp)
	profile_bar = ProgressBar.new()
	profile_bar.custom_minimum_size.y = 12
	profile_bar.max_value = 100
	profile_bar.show_percentage = false
	content.add_child(profile_bar)
	profile_badges = UI.label("", 19, false, UI.MUTED)
	profile_badges.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(profile_badges)

func _open_mission(index: int) -> void:
	if not menu_scroll.is_dragging():
		_start_level(index)

func _select_location(index: int) -> void:
	location_index = index
	menu_scroll.reset_scroll()
	_show_menu()

func _mission_card(index: int) -> Button:
	var data: Dictionary = catalog.load_level(index)
	var button := _button("")
	button.custom_minimum_size.y = 104
	button.tooltip_text = "Mission %s: %s  ·  %d/3 stars" % [data["id"], data["title"], progress.earned_stars(data["id"])]
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.offset_top = 12
	row.offset_bottom = -12
	row.add_theme_constant_override("separation", 16)
	button.add_child(row)
	var thumb := UI.picture(_mission_thumbnail(index))
	thumb.custom_minimum_size = Vector2(96, 74)
	row.add_child(thumb)
	var name_label := UI.label("%s   %s" % [data["id"], String(data["title"]).to_upper()], 30, true)
	name_label.name = "MissionTitle"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	var state := UI.picture(ICONS["lock"])
	state.name = "MissionState"
	state.custom_minimum_size = Vector2(42, 42)
	state.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(state)
	_ignore_mouse(row)
	return button

func _mission_thumbnail(index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = UI.HARBOR if catalog.location_for(index) == 0 else UI.OLD_TOWN
	var dimensions := texture.atlas.get_size()
	texture.region = Rect2(dimensions * Vector2(0.1 + (index % 3) * 0.25, 0.1 + (index % 2) * 0.2), dimensions * Vector2(0.28, 0.32))
	return texture

func _build_play(shell: VBoxContainer) -> void:
	play_panel = VBoxContainer.new()
	play_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_panel.add_theme_constant_override("separation", 12)
	shell.add_child(play_panel)
	objective_label = UI.label("Bring the civilian to the exit", 26)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size.y = 44
	play_panel.add_child(objective_label)
	var roles := HBoxContainer.new()
	roles.add_theme_constant_override("separation", 12)
	play_panel.add_child(roles)
	firefighter_button = _role_button(level.FIREFIGHTER, roles)
	engineer_button = _role_button(level.ENGINEER, roles)
	ranger_button = _role_button(level.RANGER, roles)
	board = BoardView.new()
	board.level = level
	board.custom_minimum_size.y = 300
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.cell_tapped.connect(_on_cell_tapped)
	play_panel.add_child(board)
	_build_hero_popup()
	var feedback := PanelContainer.new()
	feedback.add_theme_stylebox_override("panel", UI.box(Color("#e2edf0"), Color("#c9dce1"), 16, 12))
	play_panel.add_child(feedback)
	var feedback_row := HBoxContainer.new()
	feedback_row.add_theme_constant_override("separation", 12)
	feedback.add_child(feedback_row)
	status_portrait = UI.picture(UI.portrait(level.FIREFIGHTER))
	status_portrait.custom_minimum_size = Vector2(48, 48)
	status_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feedback_row.add_child(status_portrait)
	status_label = UI.label("", 24)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_row.add_child(status_label)
	hint_button = _button("HINT")
	hint_button.custom_minimum_size = Vector2(82, 64)
	hint_button.add_theme_font_size_override("font_size", 21)
	hint_button.pressed.connect(_on_hint)
	feedback_row.add_child(hint_button)
	var commands := HBoxContainer.new()
	commands.add_theme_constant_override("separation", 12)
	play_panel.add_child(commands)
	undo_button = _button("UNDO", "undo", UI.BLUE)
	undo_button.pressed.connect(_on_undo)
	restart_button = _button("RESTART", "restart", Color("#e1eaf0"))
	restart_button.pressed.connect(_on_restart)
	levels_button = _button("LEVELS", "levels", Color("#e1eaf0"))
	levels_button.pressed.connect(_show_menu)
	for command in [undo_button, restart_button, levels_button]:
		command.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		commands.add_child(command)
	var hint := UI.label("Tap a destination to walk. Tap a rescuer to switch.", 21, false, UI.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play_panel.add_child(hint)

func _build_hero_popup() -> void:
	hero_popup = PanelContainer.new()
	hero_popup.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hero_popup.offset_left = 12
	hero_popup.offset_right = -12
	hero_popup.offset_top = -160
	hero_popup.offset_bottom = -12
	hero_popup.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.ORANGE, 18, 14))
	board.add_child(hero_popup)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	hero_popup.add_child(row)
	hero_popup_portrait = UI.picture(UI.portrait(level.FIREFIGHTER))
	hero_popup_portrait.custom_minimum_size = Vector2(72, 72)
	hero_popup_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(hero_popup_portrait)
	hero_popup_text = UI.label("", 25)
	hero_popup_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_popup_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_popup_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(hero_popup_text)
	_ignore_mouse(hero_popup)
	hero_popup.hide()
	hero_popup_timer = Timer.new()
	hero_popup_timer.one_shot = true
	hero_popup_timer.wait_time = 4.5
	hero_popup_timer.timeout.connect(hero_popup.hide)
	add_child(hero_popup_timer)

func _show_blocked_popup() -> void:
	hero_popup.offset_top = -160
	hero_popup_text.add_theme_font_size_override("font_size", 25)
	var line: String = hero_lines.next_line(level.blocked_reason)
	if line.is_empty():
		return
	hero_popup.offset_top = -190
	hero_popup_text.text = Crew.HEROES[level.selected]["name"] + ": " + hero_lines.next_reaction(level.selected) + "\n" + line
	hero_popup_portrait.texture = UI.portrait(level.selected)
	status_label.text = line
	audio.play_hero_reaction(level.selected)
	hero_popup.show()
	hero_popup_timer.start(4.5)

func _hide_hero_popup() -> void:
	hero_popup.hide()
	hero_popup_timer.stop()

func _role_button(role: String, row: HBoxContainer) -> Button:
	var button := _button("")
	button.custom_minimum_size.y = 108
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = Crew.HEROES[role]["name"] + " — " + role.capitalize() + ": " + Crew.HEROES[role]["bio"]
	button.pressed.connect(_on_role.bind(role))
	row.add_child(button)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 4
	content.offset_right = -4
	content.offset_top = 2
	content.offset_bottom = -2
	content.add_theme_constant_override("separation", 0)
	button.add_child(content)
	var portrait := UI.picture(UI.portrait(role))
	portrait.custom_minimum_size.y = 48
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(portrait)
	_add_insignia(portrait)
	var text := UI.label(Crew.HEROES[role]["name"].to_upper() + "\n" + role.to_upper(), 18, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(text)
	_ignore_mouse(content)
	return button

func _build_victory(shell: VBoxContainer) -> void:
	victory_scroll = MissionScroll.new()
	victory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	victory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	victory_scroll.follow_focus = true
	shell.add_child(victory_scroll)
	victory_panel = VBoxContainer.new()
	victory_panel.add_theme_constant_override("separation", 14)
	victory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	victory_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	victory_scroll.add_child(victory_panel)
	victory_illustration = UI.picture(UI.VICTORY, 280)
	victory_illustration.size_flags_vertical = Control.SIZE_EXPAND_FILL
	victory_panel.add_child(victory_illustration)
	victory_message = UI.label("Everyone is safe.", 43, true)
	victory_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_panel.add_child(victory_message)
	victory_quote = UI.label("", 23)
	victory_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_panel.add_child(victory_quote)
	var results := PanelContainer.new()
	results.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.LINE, 16, 16))
	victory_panel.add_child(results)
	var scores := HBoxContainer.new()
	results.add_child(scores)
	victory_moves = _score_column("Moves", scores)
	victory_stars = _score_column("Stars", scores)
	victory_best = _score_column("Best", scores)
	var upcoming := PanelContainer.new()
	upcoming.add_theme_stylebox_override("panel", UI.box(Color("#e6efdf"), Color("#adc7a6"), 14, 16))
	victory_panel.add_child(upcoming)
	victory_next = UI.label("", 27, true)
	victory_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upcoming.add_child(victory_next)
	next_button = _button("NEXT MISSION", "play", UI.TEAL)
	next_button.pressed.connect(_next_level)
	victory_panel.add_child(next_button)
	var replay := _button("REPLAY", "restart")
	replay.pressed.connect(_on_restart)
	victory_panel.add_child(replay)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	victory_panel.add_child(bottom)
	victory_undo = _button("UNDO RESCUE", "undo")
	victory_undo.pressed.connect(_on_undo)
	victory_undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(victory_undo)
	var levels := _button("LEVELS", "levels")
	levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels.pressed.connect(_show_menu)
	bottom.add_child(levels)

func _score_column(caption: String, row: HBoxContainer) -> Label:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var name_label := UI.label(caption, 24)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var number := UI.label("—", 51, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(number)
	return number

func _button(text: String, icon: String = "", color: Color = UI.PAPER) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 96
	if not icon.is_empty():
		result.icon = ICONS[icon]
	UI.button(result, color)
	return result

func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)

func _update_safe_area() -> void:
	if not is_instance_valid(_safe_margin):
		return
	var insets := Vector4(12, 12, 12, 16)
	if OS.get_name() == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var window := DisplayServer.window_get_size()
		if window.x > 0 and window.y > 0 and safe.has_area():
			var scale := size / Vector2(window)
			insets.x += maxf(0, safe.position.x) * scale.x
			insets.y += maxf(0, safe.position.y) * scale.y
			insets.z += maxf(0, window.x - safe.end.x) * scale.x
			insets.w += maxf(0, window.y - safe.end.y) * scale.y
	for i in range(4):
		_safe_margin.add_theme_constant_override("margin_" + ["left", "top", "right", "bottom"][i], int(insets[i]))
	if is_instance_valid(_hero):
		_hero.custom_minimum_size.y = 220

func _show_screen(next_screen: String) -> void:
	_hide_hero_popup()
	screen = next_screen
	if screen != "menu":
		menu_scroll.stop_scrolling()
	menu_panel.visible = screen == "menu"
	play_panel.visible = screen == "play"
	victory_panel.visible = screen == "victory"
	victory_scroll.visible = screen == "victory"
	if screen == "victory":
		victory_scroll.reset_scroll()
		victory_illustration.modulate.a = 0.0
		create_tween().tween_property(victory_illustration, "modulate:a", 1.0, 0.28)
	back_button.visible = screen != "menu"
	moves_card.visible = screen == "play"
	if screen == "menu":
		title_label.text = "RESCUE TEAM"
	elif screen == "victory":
		title_label.text = "MISSION COMPLETE"
	else:
		title_label.text = "%s  %s" % [level.level_id, level.title.to_upper()]

func _show_menu() -> void:
	if moving:
		return
	_show_screen("menu")
	var completed := 0
	var location: Dictionary = catalog.LOCATIONS[location_index]
	audio.set_location_music(location["id"])
	district_label.text = location["title"].to_upper()
	district_view.configure(progress, location)
	_refresh_crew()
	_hero.texture = UI.OLD_TOWN if location_index == 1 else UI.HARBOR
	for i in range(location_buttons.size()):
		location_buttons[i].text = ["COAST\n01–10", "OLD TOWN\n11–20", "FLOODWORKS\n21–23"][i]
		UI.button(location_buttons[i], UI.NAVY if i == location_index else UI.PAPER, i == location_index)
		location_buttons[i].add_theme_font_size_override("font_size", 22)
	var first_available := -1
	for index in range(catalog.count()):
		var data: Dictionary = catalog.load_level(index)
		var button := level_buttons[index]
		button.visible = catalog.location_for(index) == location_index
		var complete: bool = progress.is_complete(data["id"])
		button.disabled = not progress.unlocked(index, catalog)
		if complete and button.visible:
			completed += 1
		elif button.visible and not button.disabled and first_available < 0:
			first_available = index
		UI.button(button, Color("#ffedc3") if index == first_available and not complete else UI.PAPER, index == first_available and not complete)
		var badge: TextureRect = button.find_child("MissionState", true, false)
		badge.texture = ICONS["check" if complete else ("lock" if button.disabled else "play")]
		badge.modulate = UI.GREEN if complete else (UI.MUTED if button.disabled else UI.ORANGE)
		var name_label: Label = button.find_child("MissionTitle", true, false)
		name_label.modulate = Color("#7d8888") if button.disabled else Color.WHITE
	var location_stars := 0
	for i in range(location["first"], location["first"] + location["count"]):
		var item: Dictionary = catalog.load_level(i)
		location_stars += progress.earned_stars(item["id"])
	completion_label.text = "%d / %d complete  •  ★ %d / %d" % [completed, location["count"], location_stars, location["count"] * 3]
	var xp: int = progress.total_xp()
	profile_rank.text = progress.rescuer_rank().to_upper()
	profile_xp.text = "Level %d · %d XP · %d to next" % [progress.rescuer_level(), xp, 100 - xp % 100]
	profile_bar.value = xp % 100
	var badges: Array[String] = progress.earned_badges()
	profile_badges.text = "Badges: " + (", ".join(badges) if not badges.is_empty() else "Complete a rescue to earn your first badge")
	pending_resume = session.restore(catalog)
	resume_button.visible = not pending_resume.is_empty() and progress.unlocked(pending_resume["index"], catalog)
	if resume_button.visible:
		resume_button.text = "RESUME %s • %s" % [pending_resume["level"].level_id, pending_resume["level"].title.to_upper()]
		resume_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if location_index == 2 and not progress.unlocked(20, catalog):
		completion_label.text += " • Complete Coastal mission 05 to enter"
	if location_index == 1 and not progress.unlocked(10, catalog):
		completion_label.text += " • Complete Coastal mission 10 to enter"

func _start_level(index: int) -> void:
	if moving or not progress.unlocked(index, catalog):
		return
	var data: Dictionary = catalog.load_level(index)
	if data.is_empty():
		return
	commands = []
	hint_stage = 0
	guidance_key = ""
	training_prompt_key = ""
	current_index = index
	var next_location: int = catalog.location_for(index)
	if next_location != location_index:
		menu_scroll.reset_scroll()
	location_index = next_location
	audio.set_location_music(String(data.get("location", "coast")))
	_victory_saved = false
	_unlocks_before = Crew.unlocked(progress)
	audio.play_cue("ui")
	_best_before_mission = int(progress.best.get(data["id"], -1))
	_victory_new_best = false
	level = RescueLevel.new(data)
	board.level = level
	board.route_preview.clear()
	board.clear_animation()
	_show_screen("play")
	_refresh()
	_checkpoint()

func _on_role(role: String) -> void:
	if moving:
		return
	_hide_hero_popup()
	if role != level.selected:
		audio.play_cue("select")
	level.select_role(role)
	board.route_preview.clear()
	_refresh()
	status_label.text = Crew.HEROES[role]["name"] + ": " + crew.line(role, "select")
	_checkpoint()

func _on_cell_tapped(cell: Vector2i) -> void:
	if moving or level.rescued:
		return
	for role in level.positions:
		if level.positions[role] == cell:
			_on_role(role)
			return
	_hide_hero_popup()
	var route: Array[Vector2i] = level.plan_route(cell)
	if route.is_empty():
		board.route_preview.clear()
		_refresh()
		_show_blocked_popup()
		return
	board.route_preview = route.duplicate()
	moving = true
	_refresh()
	_follow_route(route)

func _follow_route(route: Array[Vector2i]) -> void:
	var batch := {"role": level.selected, "cells": []}
	commands.append(batch)
	var undo_from: int = level.history.size()
	for cell in route:
		var role: String = level.selected
		var from: Vector2i = level.positions[role]
		var fire_action: bool = level.has_fire and cell == level.fire_pos and not level.fire_cleared
		var crate_action: bool = level.has_crate and cell == level.crate_pos
		var crate_before: Vector2i = level.crate_pos
		var infected_action: bool = level.infected.has(cell)
		var pickup_action: bool = cell == level.civilian_pos and level.carrying_role.is_empty()
		var before: Dictionary = RescueAudio.snapshot(level)
		if not level.act(cell):
			break
		batch["cells"].append([cell.x, cell.y])
		audio.play_action(before, level)
		_refresh()
		_checkpoint()
		if cell == level.valve_pos or (cell == level.bridge_pos and before["bridge"] != level.bridge_built):
			await board.animate_valve(role, cell)
		elif fire_action:
			await board.animate_spray(role, cell)
		elif crate_action:
			await board.animate_push(role, from, crate_before, level.crate_pos)
		elif infected_action:
			await board.animate_stun(role, cell)
		elif pickup_action:
			await board.animate_pickup(role, from, cell)
		else:
			await board.animate_step(role, from, level.positions[role])
		if not board.route_preview.is_empty():
			board.route_preview.pop_front()
	if batch["cells"].is_empty():
		commands.pop_back()
	var was_blocked: bool = not level.blocked_reason.is_empty()
	level.collapse_history(undo_from)
	board.route_preview.clear()
	if level.rescued:
		await board.animate_victory(level.carrying_role)
		_victory_saved = progress.record_victory(level.level_id, level.actions)
		_victory_new_best = _victory_saved and (_best_before_mission < 0 or level.actions < _best_before_mission)
		if not _victory_saved:
			level.message = "Rescue complete, but saving progress failed. Replay to try again."
		var unlocked_now := Crew.unlocked(progress)
		var new_rewards: Array[String] = []
		for style in unlocked_now:
			if style not in _unlocks_before: new_rewards.append(Crew.LABELS[style])
		victory_quote.text = Crew.HEROES[level.carrying_role]["name"] + ": " + crew.line(level.carrying_role, "victory")
		if not new_rewards.is_empty(): victory_quote.text += "\nNew crew gear: " + ", ".join(new_rewards)
		resume_saved = session.clear()
		_show_screen("victory")
	moving = false
	_refresh()
	if was_blocked:
		_show_blocked_popup()

func _on_undo() -> void:
	if moving:
		return
	if level.undo():
		if not commands.is_empty():
			commands.pop_back()
		audio.play_cue("undo")
	board.route_preview.clear()
	_show_screen("play")
	_refresh()
	_checkpoint()

func _on_restart() -> void:
	if moving:
		return
	audio.play_cue("restart")
	commands = []
	hint_stage = 0
	guidance_key = ""
	training_prompt_key = ""
	level.reset()
	board.route_preview.clear()
	_show_screen("play")
	_refresh()
	_checkpoint()

func _next_level() -> void:
	if moving:
		return
	if current_index not in [19, 22] and current_index + 1 < catalog.count() and progress.unlocked(current_index + 1, catalog):
		_start_level(current_index + 1)
	else:
		_show_menu()

func _refresh() -> void:
	for role in [level.FIREFIGHTER, level.ENGINEER, level.RANGER]:
		var role_button: Button = {level.FIREFIGHTER: firefighter_button, level.ENGINEER: engineer_button, level.RANGER: ranger_button}[role]
		role_button.visible = level.positions.has(role)
		if not role_button.visible:
			continue
		var selected: bool = level.selected == role
		var color: Color = ({level.FIREFIGHTER: UI.ORANGE, level.ENGINEER: UI.BLUE, level.RANGER: UI.VIOLET}[role]) if selected else Color("#e0e8e7")
		UI.button(role_button, color, selected)
		# Disable repeated taps during motion without hiding the active specialist.
		role_button.add_theme_stylebox_override("disabled", UI.box(color, UI.ORANGE if selected else UI.LINE, 15, 12))
		var caption: Label = role_button.get_child(0).get_child(1)
		caption.add_theme_color_override("font_color", Color.WHITE if selected and role != level.FIREFIGHTER else UI.INK)
		role_button.disabled = moving or level.rescued
	undo_button.disabled = moving or level.history.is_empty()
	restart_button.disabled = moving
	levels_button.disabled = moving
	back_button.disabled = moving
	moves_label.text = "Moves\n%02d" % level.actions
	objective_label.text = "Bring the civilian to the exit" if level.carrying_role.is_empty() else "Civilian on board. Reach the green exit."
	var goal: Dictionary = Guidance.goal(level)
	if guidance_key != goal["key"]:
		guidance_key = goal["key"]
		hint_stage = 0
	var training := current_index < 5 and not progress.is_complete(level.level_id)
	var automatic_target := training and current_index < 2
	board.hint_target = goal["target"] if automatic_target or hint_stage >= 2 else Vector2i(-1, -1)
	hint_button.text = "HINT" if hint_stage == 0 else ("SHOW" if hint_stage == 1 else "REPEAT")
	hint_button.disabled = moving or level.rescued
	if training:
		objective_label.text = "Training: " + goal["nudge"]
		objective_label.add_theme_font_size_override("font_size", 22)
	else:
		objective_label.add_theme_font_size_override("font_size", 26)
	status_label.text = level.message
	if not resume_saved:
		status_label.text += " Resume could not be saved."
	status_portrait.texture = UI.portrait(level.selected)
	if screen == "victory":
		victory_illustration.texture = UI.OLD_TOWN if location_index == 1 else UI.VICTORY
		victory_moves.text = str(level.actions)
		victory_best.text = str(progress.best.get(level.level_id, "—"))
		var tier: int = progress.earned_stars(level.level_id) if _victory_saved else 0
		victory_stars.text = ("★".repeat(tier) + "☆".repeat(3 - tier)) if _victory_saved else "—"
		var saved: bool = _victory_saved
		victory_message.text = ("New personal best!" if _victory_new_best else ("Three-star Rescue!" if progress.earned_stars(level.level_id) == 3 else "Everyone is safe.")) if saved else level.message
		var has_next: bool = current_index not in [19, 22] and current_index + 1 < catalog.count()
		if saved and has_next:
			var next: Dictionary = catalog.load_level(current_index + 1)
			if catalog.location_for(current_index + 1) != location_index:
				victory_next.text = "OLD TOWN QUARANTINE\nNew location unlocked • Continue with the full crew"
			else:
				victory_next.text = "%s  %s\nNext mission available" % [next["id"], next["title"].to_upper()]
		elif saved:
			victory_next.text = "CHAPTER COMPLETE\nReturn to missions or improve a best score." if location_index == 2 else "CHAPTER COMPLETE\nTry optional Floodworks trials or replay for more stars."
		else:
			victory_next.text = "Progress could not be saved. Please replay to try again."
		if saved and progress.earned_stars(level.level_id) < 3:
			victory_next.text += "\nThree stars: %d moves or fewer" % progress.star_targets[level.level_id]["three"]
		next_button.text = ("NEXT LOCATION" if catalog.location_for(current_index + 1) != location_index else "NEXT MISSION") if has_next else "ALL MISSIONS"
		next_button.disabled = not saved
		victory_undo.disabled = level.history.is_empty()
	if training and current_index < 3 and training_prompt_key != goal["key"]:
		training_prompt_key = goal["key"]
		call_deferred("_show_training_prompt", goal)
	board.queue_redraw()

func _show_training_prompt(goal: Dictionary) -> void:
	if screen != "play" or level.rescued or guidance_key != goal["key"]:
		return
	hero_popup.offset_top = -minf(220, board.size.y - 24)
	hero_popup_text.add_theme_font_size_override("font_size", 22)
	hero_popup_text.text = "Training: " + goal["detail"]
	hero_popup_portrait.texture = UI.portrait(goal["role"])
	hero_popup.show()
	hero_popup_timer.start(5.5)

func _checkpoint() -> void:
	# Isolated UI fixtures do not replace a real catalog mission's checkpoint.
	if catalog.load_level(current_index)["id"] != level.level_id or level.rescued:
		return
	resume_saved = session.save_session(level, commands, hint_stage)
	if not resume_saved:
		status_label.text = level.message + " Resume could not be saved."

func _resume_mission() -> void:
	if moving:
		return
	var restored: Dictionary = session.restore(catalog)
	if restored.is_empty() or not progress.unlocked(restored["index"], catalog):
		_show_menu()
		return
	current_index = restored["index"]
	location_index = catalog.location_for(current_index)
	audio.set_location_music(String(catalog.LOCATIONS[location_index]["id"]))
	level = restored["level"]
	commands = restored["commands"]
	hint_stage = restored["hint_stage"]
	guidance_key = Guidance.goal(level)["key"]
	resume_saved = true
	_best_before_mission = int(progress.best.get(level.level_id, -1))
	_victory_saved = false
	_victory_new_best = false
	_unlocks_before = Crew.unlocked(progress)
	board.level = level
	board.clear_animation()
	board.route_preview.clear()
	_show_screen("play")
	_refresh()
	audio.play_cue("ui")

func _on_hint() -> void:
	if moving or level.rescued:
		return
	var goal: Dictionary = Guidance.goal(level)
	hint_stage = mini(2, hint_stage + 1)
	_refresh()
	hero_popup.offset_top = -minf(220, board.size.y - 24)
	hero_popup_text.add_theme_font_size_override("font_size", 22)
	hero_popup_text.text = ("Hint: " if hint_stage == 1 else "Try this: ") + goal["nudge" if hint_stage == 1 else "detail"]
	hero_popup_portrait.texture = UI.portrait(goal["role"])
	hero_popup.show()
	hero_popup_timer.start(7.5)
	audio.play_cue("ui")
	_checkpoint()

func _add_insignia(portrait: TextureRect) -> void:
	var badge := Insignia.new()
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -26
	badge.offset_top = -26
	portrait.add_child(badge)
	_insignias.append(badge)

func _build_crew(parent: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color("#e6eff0"), UI.LINE, 16, 12))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UI.label("MEET YOUR CREW", 27, true))
	for role in Crew.HEROES:
		var row := HBoxContainer.new()
		column.add_child(row)
		var portrait := UI.picture(UI.portrait(role))
		portrait.custom_minimum_size = Vector2(66, 66)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(portrait)
		_add_insignia(portrait)
		var bio := UI.label(Crew.HEROES[role]["name"] + " · " + role.capitalize() + "\n" + Crew.HEROES[role]["bio"], 21)
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bio)
	crew_picker = OptionButton.new()
	crew_picker.custom_minimum_size.y = 64
	UI.button(crew_picker, UI.PAPER)
	crew_picker.add_theme_font_size_override("font_size", 22)
	for style in Crew.STYLES: crew_picker.add_item(Crew.LABELS[style])
	crew_picker.item_selected.connect(_equip_crew)
	column.add_child(crew_picker)
	crew_notice = UI.label("", 20)
	crew_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(crew_notice)
	# Bios/art let the surrounding mission list own drag gestures.
	for child in column.get_children():
		if child is HBoxContainer: _ignore_mouse(child)

func _refresh_crew() -> void:
	crew.validate_equipped(progress)
	var available := Crew.unlocked(progress)
	for i in range(Crew.STYLES.size()):
		var style: String = Crew.STYLES[i]
		crew_picker.set_item_disabled(i, style not in available)
		crew_picker.set_item_text(i, Crew.LABELS[style] + (" · " + Crew.REQUIREMENTS[style] if style not in available else ""))
	crew_picker.select(Crew.STYLES.find(crew.equipped))
	crew_notice.text = ("Crew insignia: " + Crew.LABELS[crew.equipped] + ". Cosmetic only.") if crew.settings_saved else "Crew appearance could not be saved. It is active for this session."
	for badge in _insignias: badge.style_id = crew.equipped
	if is_instance_valid(board):
		board.equipped_style = crew.equipped
		board.queue_redraw()

func _equip_crew(index: int) -> void:
	if index < 0 or index >= Crew.STYLES.size(): return
	crew.equip(Crew.STYLES[index], progress)
	_refresh_crew()
	audio.play_cue("ui")
