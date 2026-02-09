class_name TerminalTheme
extends RefCounted


const TERMINAL_FONT := preload("res://assets/fonts/JetBrainsMono-Regular.ttf")


static func create_theme() -> Theme:
	var theme := Theme.new()

	# Font
	theme.set_font("font", "Label", TERMINAL_FONT)
	theme.set_font("font", "Button", TERMINAL_FONT)
	theme.set_font("font", "LineEdit", TERMINAL_FONT)
	theme.set_font("font", "RichTextLabel", TERMINAL_FONT)
	theme.set_font("font", "OptionButton", TERMINAL_FONT)
	theme.set_font("font", "PopupMenu", TERMINAL_FONT)

	# Font colors
	theme.set_color("font_color", "Label", TerminalColors.UI_TEXT)
	theme.set_color("font_color", "Button", TerminalColors.UI_TEXT)
	theme.set_color("font_hover_color", "Button", TerminalColors.PHOSPHOR_BRIGHT)
	theme.set_color("font_pressed_color", "Button", TerminalColors.PHOSPHOR_BRIGHT)
	theme.set_color("font_disabled_color", "Button", TerminalColors.PHOSPHOR_FAINT)

	# Button styles
	theme.set_stylebox("normal", "Button", _create_button_style(TerminalColors.UI_PANEL_BG, TerminalColors.UI_BORDER))
	theme.set_stylebox("hover", "Button", _create_button_style(TerminalColors.BACKGROUND_MID, TerminalColors.PHOSPHOR_DIM))
	theme.set_stylebox("pressed", "Button", _create_button_style(TerminalColors.PHOSPHOR_FAINT, TerminalColors.PHOSPHOR_NORMAL))
	theme.set_stylebox("disabled", "Button", _create_button_style(TerminalColors.BACKGROUND_DARK, TerminalColors.PHOSPHOR_FAINT))

	# Panel styles
	theme.set_stylebox("panel", "Panel", _create_panel_style())
	theme.set_stylebox("panel", "PanelContainer", _create_panel_style())

	# LineEdit styles
	theme.set_stylebox("normal", "LineEdit", _create_input_style())
	theme.set_stylebox("focus", "LineEdit", _create_input_style_focus())
	theme.set_color("font_color", "LineEdit", TerminalColors.UI_TEXT)
	theme.set_color("caret_color", "LineEdit", TerminalColors.PHOSPHOR_BRIGHT)

	# HSlider styles
	theme.set_stylebox("slider", "HSlider", _create_slider_bg_style())
	theme.set_stylebox("grabber_area", "HSlider", _create_slider_fill_style())
	theme.set_stylebox("grabber_area_highlight", "HSlider", _create_slider_fill_style())

	# VScrollBar styles
	theme.set_stylebox("scroll", "VScrollBar", _create_scrollbar_track_style())
	theme.set_stylebox("grabber", "VScrollBar", _create_scrollbar_grabber_style(TerminalColors.PHOSPHOR_FAINT, TerminalColors.UI_BORDER))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _create_scrollbar_grabber_style(TerminalColors.PHOSPHOR_DIM, TerminalColors.PHOSPHOR_DIM))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _create_scrollbar_grabber_style(TerminalColors.PHOSPHOR_NORMAL, TerminalColors.PHOSPHOR_NORMAL))
	theme.set_constant("minimum_grabber_size", "VScrollBar", 24)

	return theme


static func _create_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(8)
	return style


static func _create_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.UI_PANEL_BG
	style.border_color = TerminalColors.UI_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(12)
	return style


static func _create_input_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.BACKGROUND_DARK
	style.border_color = TerminalColors.UI_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(4)
	return style


static func _create_input_style_focus() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.BACKGROUND_DARK
	style.border_color = TerminalColors.PHOSPHOR_DIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(4)
	return style


static func _create_slider_bg_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.BACKGROUND_MID
	style.set_corner_radius_all(2)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func _create_slider_fill_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.PHOSPHOR_DIM
	style.set_corner_radius_all(2)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func _create_scrollbar_track_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TerminalColors.BACKGROUND_DARK
	style.border_color = TerminalColors.UI_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(4)
	return style


static func _create_scrollbar_grabber_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(4)
	return style
