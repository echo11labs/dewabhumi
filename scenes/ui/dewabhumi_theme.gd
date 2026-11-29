class_name DewabhumiTheme
extends RefCounted

const PRIMARY_PANEL := Color("#20271f")
const SECONDARY_PANEL := Color("#343e31")
const SELECTED := Color("#596747")
const ACCENT := Color("#d7c9a6")
const TEXT_PRIMARY := Color("#ece6d7")
const TEXT_SECONDARY := Color("#aab29f")
const WARNING := Color("#c4a064")
const ERROR := Color("#b96c58")
const SUCCESS := Color("#819c68")
const BORDER := Color("#545f4b")


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 15

	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(PRIMARY_PANEL,0.95)
	panel.border_color = BORDER
	panel.set_border_width_all(1)
	panel.set_content_margin_all(10)
	theme.set_stylebox("panel","PanelContainer",panel)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = SECONDARY_PANEL
	btn_normal.border_color = BORDER
	btn_normal.set_border_width_all(1)
	btn_normal.set_content_margin_all(6)
	btn_normal.content_margin_left = 10
	btn_normal.content_margin_right = 10

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = SELECTED
	btn_hover.border_color = ACCENT

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = SELECTED.darkened(0.1)
	btn_pressed.border_color = ACCENT

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(PRIMARY_PANEL,0.6)
	btn_disabled.border_color = Color(BORDER,0.4)

	for cls: String in ["Button","OptionButton","MenuButton"]:
		theme.set_stylebox("normal",cls,btn_normal)
		theme.set_stylebox("hover",cls,btn_hover)
		theme.set_stylebox("pressed",cls,btn_pressed)
		theme.set_stylebox("focus",cls,btn_hover)
		theme.set_stylebox("disabled",cls,btn_disabled)
		theme.set_color("font_color",cls,TEXT_PRIMARY)
		theme.set_color("font_hover_color",cls,ACCENT)
		theme.set_color("font_pressed_color",cls,ACCENT)
		theme.set_color("font_disabled_color",cls,TEXT_SECONDARY)

	theme.set_color("font_color","Label",TEXT_PRIMARY)
	theme.set_color("font_color","CheckButton",TEXT_PRIMARY)
	theme.set_color("font_color","LineEdit",TEXT_PRIMARY)
	theme.set_stylebox("normal","LineEdit",btn_normal)

	var tab_panel := panel.duplicate()
	theme.set_stylebox("panel","TabContainer",tab_panel)
	theme.set_stylebox("tab_selected","TabContainer",btn_hover)
	theme.set_stylebox("tab_unselected","TabContainer",btn_normal)
	theme.set_color("font_selected_color","TabContainer",ACCENT)
	theme.set_color("font_unselected_color","TabContainer",TEXT_SECONDARY)

	# Named variations for HUD components. Base types keep inheriting the styles above.
	theme.set_type_variation("HudPanel","PanelContainer")
	var hud_panel := panel.duplicate()
	hud_panel.bg_color = Color(PRIMARY_PANEL,0.92)
	theme.set_stylebox("panel","HudPanel",hud_panel)

	theme.set_type_variation("HudPanelFlat","PanelContainer")
	var hud_panel_flat := panel.duplicate()
	hud_panel_flat.bg_color = Color(SECONDARY_PANEL,0.55)
	hud_panel_flat.set_content_margin_all(6)
	theme.set_stylebox("panel","HudPanelFlat",hud_panel_flat)

	theme.set_type_variation("HudButton","Button")
	theme.set_stylebox("normal","HudButton",btn_normal)
	theme.set_stylebox("hover","HudButton",btn_hover)
	theme.set_stylebox("pressed","HudButton",btn_pressed)
	theme.set_stylebox("focus","HudButton",btn_hover)
	theme.set_stylebox("disabled","HudButton",btn_disabled)
	theme.set_color("font_color","HudButton",TEXT_PRIMARY)
	theme.set_color("font_hover_color","HudButton",ACCENT)
	theme.set_color("font_disabled_color","HudButton",TEXT_SECONDARY)

	theme.set_type_variation("DangerButton","Button")
	var danger := btn_normal.duplicate()
	danger.bg_color = Color(ERROR,0.22)
	danger.border_color = ERROR
	theme.set_stylebox("normal","DangerButton",danger)
	var danger_hover := btn_hover.duplicate()
	danger_hover.bg_color = Color(ERROR,0.38)
	danger_hover.border_color = ERROR
	theme.set_stylebox("hover","DangerButton",danger_hover)
	theme.set_stylebox("pressed","DangerButton",danger_hover)
	theme.set_color("font_color","DangerButton",TEXT_PRIMARY)

	theme.set_type_variation("StatChip","PanelContainer")
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color(SECONDARY_PANEL,0.72)
	chip.border_color = Color(BORDER,0.7)
	chip.set_border_width_all(1)
	chip.set_corner_radius_all(2)
	chip.content_margin_left = 8
	chip.content_margin_right = 8
	chip.content_margin_top = 2
	chip.content_margin_bottom = 2
	theme.set_stylebox("panel","StatChip",chip)

	theme.set_type_variation("SectionTitle","Label")
	theme.set_font_size("font_size","SectionTitle",13)
	theme.set_color("font_color","SectionTitle",TEXT_SECONDARY)

	theme.set_type_variation("SerifTitle","Label")
	theme.set_font_size("font_size","SerifTitle",20)
	theme.set_color("font_color","SerifTitle",ACCENT)
	return theme
