extends Control

const AMBIENT_MENU := preload("res://assets/audio/retro_sci_fi_horror_loop_ambient.ogg")

var settings_menu: SettingsMenu
var how_to_play_menu: HowToPlayMenu
var credits_menu: CreditsMenu
var research_terminal: ResearchTerminal
var meta_progression: MetaProgression
var preset_dropdown: OptionButton
var available_presets: Array[String] = []


func _ready() -> void:
	meta_progression = MetaProgression.new()
	meta_progression.load_from_disk()
	if not AudioManager.is_ambient_playing():
		AudioManager.play_ambient(AMBIENT_MENU)
	TerminalColors.recalculate(SettingsBus.color_palette)

	theme = TerminalTheme.create_theme()
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	_setup_crt_effect()

	SettingsBus.palette_changed.connect(_on_palette_changed)

	var play_button := $VBoxContainer/PlayContainer/PlayButton
	play_button.pressed.connect(_on_play_pressed)
	$VBoxContainer/SettingsButton.pressed.connect(_on_settings_pressed)
	$VBoxContainer/ResearchButton.pressed.connect(_on_research_pressed)
	$VBoxContainer/HowToPlayButton.pressed.connect(_on_how_to_play_pressed)
	$VBoxContainer/TutorialButton.pressed.connect(_on_tutorial_pressed)
	$VBoxContainer/CreditsButton.pressed.connect(_on_credits_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	UISounds.connect_button(play_button)
	_setup_preset_picker()
	UISounds.connect_button($VBoxContainer/SettingsButton)
	UISounds.connect_button($VBoxContainer/ResearchButton)
	UISounds.connect_button($VBoxContainer/HowToPlayButton)
	UISounds.connect_button($VBoxContainer/TutorialButton)
	UISounds.connect_button($VBoxContainer/CreditsButton)
	UISounds.connect_button($VBoxContainer/QuitButton)

	_check_first_launch()

	settings_menu = preload("res://components/ui/settings_menu.tscn").instantiate()
	settings_menu.visible = false
	settings_menu.closed.connect(_on_settings_closed)
	add_child(settings_menu)

	how_to_play_menu = preload("res://components/ui/how_to_play_menu.tscn").instantiate()
	how_to_play_menu.visible = false
	how_to_play_menu.closed.connect(_on_how_to_play_closed)
	add_child(how_to_play_menu)

	research_terminal = preload("res://components/ui/research_terminal.tscn").instantiate()
	research_terminal.visible = false
	research_terminal.closed.connect(_on_research_closed)
	add_child(research_terminal)

	credits_menu = preload("res://components/ui/credits_menu.tscn").instantiate()
	credits_menu.visible = false
	credits_menu.closed.connect(_on_credits_closed)
	add_child(credits_menu)


func _on_play_pressed() -> void:
	if preset_dropdown and preset_dropdown.selected >= 0:
		var selected_preset: String = available_presets[preset_dropdown.selected]
		meta_progression.next_preset = selected_preset
		meta_progression.save_to_disk()
	get_tree().change_scene_to_file("res://levels/game/main.tscn")


func _setup_preset_picker() -> void:
	if not meta_progression.is_unlocked("map_selection"):
		return

	available_presets = ["RANDOM", "dense_cluster", "corridor", "open_field"]
	if meta_progression.is_unlocked("advanced_cartography"):
		available_presets.append_array(["islands", "sprawl", "linear"])
	if meta_progression.is_unlocked("dense_nebula"):
		available_presets.append("dense_nebula")

	preset_dropdown = OptionButton.new()
	preset_dropdown.custom_minimum_size = Vector2(140, 40)
	for preset_name: String in available_presets:
		var display_name: String = preset_name.replace("_", " ").capitalize()
		preset_dropdown.add_item(display_name)

	var play_container := $VBoxContainer/PlayContainer
	play_container.add_child(preset_dropdown)
	UISounds.connect_button(preset_dropdown)


func _on_settings_pressed() -> void:
	settings_menu.visible = true


func _on_settings_closed() -> void:
	settings_menu.visible = false
	_refresh_theme()


func _on_how_to_play_pressed() -> void:
	how_to_play_menu.visible = true


func _on_how_to_play_closed() -> void:
	how_to_play_menu.visible = false


func _on_credits_pressed() -> void:
	credits_menu.visible = true


func _on_credits_closed() -> void:
	credits_menu.visible = false


func _on_tutorial_pressed() -> void:
	SettingsBus.tutorial_requested = true
	get_tree().change_scene_to_file("res://levels/game/main.tscn")


func _check_first_launch() -> void:
	if meta_progression.tutorial_completed:
		return

	_show_tutorial_prompt()


func _show_tutorial_prompt() -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.8)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(vbox)

	var title := Label.new()
	title.text = "WELCOME, COMMANDER"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var spacer1 := Control.new()
	spacer1.custom_minimum_size = Vector2(0, 16)
	vbox.add_child(spacer1)

	var message := Label.new()
	message.text = "Would you like to play the tutorial?"
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_NORMAL)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(message)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(spacer2)

	var button_container := HBoxContainer.new()
	button_container.alignment = BoxContainer.ALIGNMENT_CENTER
	button_container.add_theme_constant_override("separation", 16)
	vbox.add_child(button_container)

	var yes_button := Button.new()
	yes_button.text = "YES, TEACH ME"
	yes_button.custom_minimum_size = Vector2(150, 40)
	yes_button.pressed.connect(func() -> void:
		overlay.queue_free()
		_on_tutorial_pressed()
	)
	UISounds.connect_button(yes_button)
	button_container.add_child(yes_button)

	var no_button := Button.new()
	no_button.text = "NO, I KNOW THIS"
	no_button.custom_minimum_size = Vector2(150, 40)
	no_button.pressed.connect(func() -> void:
		overlay.queue_free()
		meta_progression.tutorial_completed = true
		meta_progression.save_to_disk()
	)
	UISounds.connect_button(no_button)
	button_container.add_child(no_button)

	add_child(overlay)


func _on_research_pressed() -> void:
	var progression := MetaProgression.new()
	progression.load_from_disk()
	research_terminal.populate(progression)
	research_terminal.visible = true


func _on_research_closed() -> void:
	research_terminal.visible = false
	meta_progression.load_from_disk()
	_refresh_preset_picker()


func _refresh_preset_picker() -> void:
	if preset_dropdown:
		preset_dropdown.queue_free()
		preset_dropdown = null
	_setup_preset_picker()


func _refresh_theme() -> void:
	theme = TerminalTheme.create_theme()
	$VBoxContainer/TitleLabel.add_theme_color_override("font_color", TerminalColors.PHOSPHOR_BRIGHT)
	queue_redraw()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_palette_changed(_palette: String) -> void:
	_refresh_theme()


func _setup_crt_effect() -> void:
	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 100
	var crt_rect := ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var crt_material: ShaderMaterial = preload("res://components/shaders/crt_material.tres").duplicate()
	crt_rect.material = crt_material
	crt_layer.add_child(crt_rect)
	add_child(crt_layer)

	var crt_controller := CRTMenuController.new(crt_material)
	add_child(crt_controller)


func _draw() -> void:
	var screen_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, screen_size), TerminalColors.BACKGROUND_DARK)

	var bright := TerminalColors.PHOSPHOR_BRIGHT
	var dim := TerminalColors.PHOSPHOR_DIM
	var inset := 24.0
	var bracket_len := 40.0

	var tl := Vector2(inset, inset)
	var tr := Vector2(screen_size.x - inset, inset)
	var br := Vector2(screen_size.x - inset, screen_size.y - inset)
	var bl := Vector2(inset, screen_size.y - inset)

	# Full rectangle (dim, thin - gives structure)
	draw_polyline(PackedVector2Array([tl, tr, br, bl, tl]), Color(dim, 0.4), 1.0, true)

	# Corner brackets (bright, thick - terminal character)
	var corners: Array = [
		[tl, Vector2(1, 0), Vector2(0, 1)],
		[tr, Vector2(-1, 0), Vector2(0, 1)],
		[br, Vector2(-1, 0), Vector2(0, -1)],
		[bl, Vector2(1, 0), Vector2(0, -1)],
	]
	for entry: Array in corners:
		var c: Vector2 = entry[0]
		draw_line(c, c + (entry[1] as Vector2) * bracket_len, bright, 2.5, true)
		draw_line(c, c + (entry[2] as Vector2) * bracket_len, bright, 2.5, true)
