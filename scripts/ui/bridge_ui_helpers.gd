class_name BridgeUIHelpers
extends RefCounted

# Shared widget factory and formatting utilities for BridgeUI and station panels.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")


static func make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, accent: Color) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", BridgeThemeRef.COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override(
		"normal",
		make_style(Color(0.045, 0.085, 0.13), BridgeThemeRef.COLOR_PANEL_EDGE, 6, 7)
	)
	button.add_theme_stylebox_override(
		"hover",
		make_style(Color(0.075, 0.13, 0.19), accent, 6, 7)
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_style(Color(0.10, 0.17, 0.23), accent, 6, 7)
	)
	button.add_theme_stylebox_override(
		"focus",
		make_style(Color.TRANSPARENT, accent, 6, 7)
	)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


static func make_style(
	fill: Color,
	border: Color,
	radius: int,
	padding: int
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


static func init_station_box(box: VBoxContainer) -> void:
	box.add_theme_constant_override("separation", 7)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.visible = false
