extends Control

# Menu Utama — Operasi Daulat (Fasa 2)
# Integrasi penuh UpdateChecker / Plugin Native Android (DownloadManager skrin off,
# progress bar langsung, suis auto-install, pengurusan izin pasang APK & patch .pck).

const COL_BG_TOP: Color = Color(0.06, 0.09, 0.08, 1.0)
const COL_BG_PANEL: Color = Color(0.09, 0.13, 0.12, 0.90)
const COL_BORDER: Color = Color(0.24, 0.36, 0.31, 0.85)
const COL_ACCENT_GOLD: Color = Color(0.94, 0.75, 0.30, 1.0)
const COL_ACCENT_TEAL: Color = Color(0.23, 0.66, 0.54, 1.0)
const COL_TEXT_MAIN: Color = Color(0.92, 0.95, 0.93, 1.0)
const COL_TEXT_DIM: Color = Color(0.62, 0.70, 0.67, 1.0)
const COL_DANGER: Color = Color(0.86, 0.33, 0.30, 1.0)

var _badge_lbl: Label
var _ver_lbl: Label
var _sub_lbl: Label
var _title_lbl: Label
var _btn_play: Button
var _btn_armory: Button
var _btn_last_stand: Button
var _btn_settings: Button
var _btn_update: Button
var _btn_quit: Button
var _card_title_lbl: Label
var _card_info_lbl: Label
var _btn_diag: Button
var _foot_lbl: Label

var _modal_backdrop: ColorRect
var _modal_title_lbl: Label
var _modal_body_lbl: Label
var _modal_progress_box: VBoxContainer
var _modal_progress_bar: ProgressBar
var _modal_progress_lbl: Label
var _modal_auto_btn: Button
var _modal_extra_btn: Button
var _modal_extra2_btn: Button
var _modal_cancel_btn: Button
var _modal_action_btn: Button
var _modal_mode: String = "close"
var _modal_url: String = ""
var _pending_update_info: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	Localization.language_changed.connect(_on_language_changed)
	UpdateChecker.check_started.connect(_on_update_check_started)
	UpdateChecker.check_finished.connect(_on_update_check_finished)
	UpdateChecker.download_progress.connect(_on_download_progress)
	UpdateChecker.download_state_changed.connect(_on_download_state_changed)
	_build_ui()
	_build_modal()
	_apply_translations()
	queue_redraw()

func _exit_tree() -> void:
	if Localization.language_changed.is_connected(_on_language_changed):
		Localization.language_changed.disconnect(_on_language_changed)
	if UpdateChecker.check_started.is_connected(_on_update_check_started):
		UpdateChecker.check_started.disconnect(_on_update_check_started)
	if UpdateChecker.check_finished.is_connected(_on_update_check_finished):
		UpdateChecker.check_finished.disconnect(_on_update_check_finished)
	if UpdateChecker.download_progress.is_connected(_on_download_progress):
		UpdateChecker.download_progress.disconnect(_on_download_progress)
	if UpdateChecker.download_state_changed.is_connected(_on_download_state_changed):
		UpdateChecker.download_state_changed.disconnect(_on_download_state_changed)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	draw_rect(Rect2(Vector2.ZERO, size), COL_BG_TOP, true)

	var grid_col: Color = Color(0.16, 0.25, 0.22, 0.32)
	var step: float = 56.0
	var x: float = 0.0
	while x < w:
		draw_line(Vector2(x, 0.0), Vector2(x, h), grid_col, 1.0)
		x += step
	var y: float = 0.0
	while y < h:
		draw_line(Vector2(0.0, y), Vector2(w, y), grid_col, 1.0)
		y += step

	var center: Vector2 = Vector2(w * 0.74, h * 0.50)
	var max_r: float = minf(w, h) * 0.42
	var ring_col: Color = Color(0.23, 0.66, 0.54, 0.16)
	for i: int in range(1, 5):
		var rad: float = max_r * (float(i) / 4.0)
		draw_arc(center, rad, 0.0, TAU, 72, ring_col, 1.5, true)

	draw_line(Vector2(center.x - max_r * 1.12, center.y), Vector2(center.x + max_r * 1.12, center.y), ring_col, 1.0)
	draw_line(Vector2(center.x, center.y - max_r * 1.12), Vector2(center.x, center.y + max_r * 1.12), ring_col, 1.0)
	draw_circle(center, 5.0, Color(0.94, 0.75, 0.30, 0.65))

	draw_rect(Rect2(0.0, 0.0, w, 4.0), COL_ACCENT_GOLD, true)
	draw_rect(Rect2(0.0, h - 3.0, w, 3.0), Color(0.23, 0.66, 0.54, 0.55), true)

func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 18)
	margin.add_child(root_vbox)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(top_bar)

	_badge_lbl = Label.new()
	_badge_lbl.add_theme_font_size_override("font_size", 16)
	_badge_lbl.add_theme_color_override("font_color", COL_ACCENT_TEAL)
	_badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_badge_lbl)

	_ver_lbl = Label.new()
	_ver_lbl.add_theme_font_size_override("font_size", 18)
	_ver_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	top_bar.add_child(_ver_lbl)

	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 36)
	root_vbox.add_child(body_hbox)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.15
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 10)
	body_hbox.add_child(left_col)

	_sub_lbl = Label.new()
	_sub_lbl.add_theme_font_size_override("font_size", 17)
	_sub_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	left_col.add_child(_sub_lbl)

	_title_lbl = Label.new()
	_title_lbl.text = GameConfig.APP_NAME
	_title_lbl.add_theme_font_size_override("font_size", 50)
	_title_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	left_col.add_child(_title_lbl)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	left_col.add_child(spacer)

	_btn_play = _create_tactical_button("", true)
	_btn_play.pressed.connect(_on_play_pressed)
	left_col.add_child(_btn_play)

	_btn_armory = _create_tactical_button("", false)
	_btn_armory.pressed.connect(_on_armory_pressed)
	left_col.add_child(_btn_armory)

	_btn_last_stand = _create_tactical_button("", false)
	_btn_last_stand.pressed.connect(_on_last_stand_pressed)
	left_col.add_child(_btn_last_stand)

	var row_util: HBoxContainer = HBoxContainer.new()
	row_util.add_theme_constant_override("separation", 10)
	left_col.add_child(row_util)

	_btn_settings = _create_tactical_button("", false)
	_btn_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_settings.pressed.connect(_on_settings_pressed)
	row_util.add_child(_btn_settings)

	_btn_update = _create_tactical_button("", false)
	_btn_update.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_update.pressed.connect(_on_update_pressed)
	row_util.add_child(_btn_update)

	_btn_quit = _create_tactical_button("", false, true)
	_btn_quit.pressed.connect(_on_quit_pressed)
	left_col.add_child(_btn_quit)

	var right_wrap: CenterContainer = CenterContainer.new()
	right_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_stretch_ratio = 0.85
	body_hbox.add_child(right_wrap)

	var info_card: PanelContainer = PanelContainer.new()
	info_card.custom_minimum_size = Vector2(360, 0)
	info_card.add_theme_stylebox_override("panel", _make_panel_style(COL_BG_PANEL, COL_BORDER))
	right_wrap.add_child(info_card)

	var card_margin: MarginContainer = MarginContainer.new()
	card_margin.add_theme_constant_override("margin_left", 22)
	card_margin.add_theme_constant_override("margin_right", 22)
	card_margin.add_theme_constant_override("margin_top", 20)
	card_margin.add_theme_constant_override("margin_bottom", 20)
	info_card.add_child(card_margin)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 10)
	card_margin.add_child(card_vbox)

	_card_title_lbl = Label.new()
	_card_title_lbl.add_theme_font_size_override("font_size", 18)
	_card_title_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	card_vbox.add_child(_card_title_lbl)

	_card_info_lbl = Label.new()
	_card_info_lbl.add_theme_font_size_override("font_size", 15)
	_card_info_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	_card_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_vbox.add_child(_card_info_lbl)

	_btn_diag = _create_tactical_button("", false)
	_btn_diag.custom_minimum_size = Vector2(0, 44)
	_btn_diag.add_theme_font_size_override("font_size", 15)
	_btn_diag.pressed.connect(_on_diag_pressed)
	card_vbox.add_child(_btn_diag)

	_foot_lbl = Label.new()
	_foot_lbl.add_theme_font_size_override("font_size", 13)
	_foot_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	_foot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(_foot_lbl)

func _build_modal() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 330)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.11, 0.98), COL_ACCENT_GOLD))
	center.add_child(panel)

	var pm: MarginContainer = MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 26)
	pm.add_theme_constant_override("margin_right", 26)
	pm.add_theme_constant_override("margin_top", 22)
	pm.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(pm)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pm.add_child(pv)

	_modal_title_lbl = Label.new()
	_modal_title_lbl.add_theme_font_size_override("font_size", 22)
	_modal_title_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	_modal_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(_modal_title_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 150)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(scroll)

	_modal_body_lbl = Label.new()
	_modal_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body_lbl.add_theme_font_size_override("font_size", 15)
	_modal_body_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	scroll.add_child(_modal_body_lbl)

	_modal_progress_box = VBoxContainer.new()
	_modal_progress_box.add_theme_constant_override("separation", 6)
	_modal_progress_box.visible = false
	pv.add_child(_modal_progress_box)

	_modal_progress_bar = ProgressBar.new()
	_modal_progress_bar.min_value = 0.0
	_modal_progress_bar.max_value = 100.0
	_modal_progress_bar.value = 0.0
	_modal_progress_bar.custom_minimum_size = Vector2(0, 22)
	_modal_progress_box.add_child(_modal_progress_bar)

	_modal_progress_lbl = Label.new()
	_modal_progress_lbl.add_theme_font_size_override("font_size", 13)
	_modal_progress_lbl.add_theme_color_override("font_color", COL_ACCENT_TEAL)
	_modal_progress_box.add_child(_modal_progress_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	pv.add_child(btn_row)

	_modal_auto_btn = _create_tactical_button("", false)
	_modal_auto_btn.custom_minimum_size = Vector2(185, 46)
	_modal_auto_btn.add_theme_font_size_override("font_size", 14)
	_modal_auto_btn.visible = false
	_modal_auto_btn.pressed.connect(_on_toggle_auto_install)
	btn_row.add_child(_modal_auto_btn)

	_modal_extra2_btn = _create_tactical_button("", false)
	_modal_extra2_btn.custom_minimum_size = Vector2(142, 46)
	_modal_extra2_btn.add_theme_font_size_override("font_size", 13)
	_modal_extra2_btn.visible = false
	_modal_extra2_btn.pressed.connect(_on_modal_extra2_pressed)
	btn_row.add_child(_modal_extra2_btn)

	_modal_extra_btn = _create_tactical_button("", false)
	_modal_extra_btn.custom_minimum_size = Vector2(142, 46)
	_modal_extra_btn.add_theme_font_size_override("font_size", 13)
	_modal_extra_btn.visible = false
	_modal_extra_btn.pressed.connect(_on_modal_extra_pressed)
	btn_row.add_child(_modal_extra_btn)

	_modal_cancel_btn = _create_tactical_button("", false)
	_modal_cancel_btn.custom_minimum_size = Vector2(130, 46)
	_modal_cancel_btn.add_theme_font_size_override("font_size", 15)
	_modal_cancel_btn.visible = false
	_modal_cancel_btn.pressed.connect(_on_modal_cancel_pressed)
	btn_row.add_child(_modal_cancel_btn)

	_modal_action_btn = _create_tactical_button("", true)
	_modal_action_btn.custom_minimum_size = Vector2(190, 46)
	_modal_action_btn.add_theme_font_size_override("font_size", 15)
	_modal_action_btn.pressed.connect(_on_modal_action_pressed)
	btn_row.add_child(_modal_action_btn)

func _apply_translations() -> void:
	_badge_lbl.text = "● %s  |  %s" % [GameConfig.PHASE_TAG, GameConfig.REPO_SLUG]
	var patch_num: int = GameConfig.get_mounted_patch_version()
	if patch_num > 0:
		_ver_lbl.text = "v%s (P%d)" % [GameConfig.get_app_version(), patch_num]
	else:
		_ver_lbl.text = "v%s" % GameConfig.get_app_version()
	_sub_lbl.text = Localization.t("app_subtitle")
	_btn_play.text = Localization.t("menu_play")
	_btn_armory.text = Localization.t("menu_armory")
	_btn_last_stand.text = Localization.t("menu_last_stand")
	_btn_settings.text = Localization.t("menu_settings")
	_btn_update.text = Localization.t("menu_check_update")
	_btn_quit.text = Localization.t("menu_quit")
	_card_title_lbl.text = Localization.t("menu_card_title")
	_btn_diag.text = Localization.t("menu_diag")
	_foot_lbl.text = Localization.t("menu_footer")

	var mc: Dictionary = MissionDatabase.get_mission_counts()
	_card_info_lbl.text = Localization.t("menu_card_body") % [
		int(mc.get("zones", GameConfig.TOTAL_ZONES)),
		GameConfig.MISSIONS_PER_ZONE,
		int(mc.get("total", GameConfig.TOTAL_HANDCRAFTED_MISSIONS)),
		GameConfig.STORY_MISSIONS_PER_ZONE,
		GameConfig.CONTRACT_MISSIONS_PER_ZONE,
		WeaponDatabase.get_weapon_count(),
		GameConfig.get_renderer_name()
	]
	_refresh_auto_install_btn()

func _refresh_auto_install_btn() -> void:
	if _modal_auto_btn == null:
		return
	var enabled: bool = UpdateChecker.get_auto_install_enabled()
	_modal_auto_btn.text = Localization.t("upd_auto_install_on") if enabled else Localization.t("upd_auto_install_off")

func _on_language_changed(_lang_code: String) -> void:
	_apply_translations()

func _create_tactical_button(label_text: String, is_primary: bool, is_danger: bool = false) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 52)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 18)

	var bg_norm: Color = Color(0.14, 0.22, 0.19, 0.94)
	var bg_hover: Color = Color(0.19, 0.30, 0.26, 1.0)
	var border_col: Color = COL_BORDER
	var font_col: Color = COL_TEXT_MAIN

	if is_primary:
		bg_norm = Color(0.76, 0.56, 0.18, 1.0)
		bg_hover = Color(0.88, 0.67, 0.24, 1.0)
		border_col = COL_ACCENT_GOLD
		font_col = Color(0.06, 0.08, 0.07, 1.0)
	elif is_danger:
		bg_norm = Color(0.28, 0.11, 0.11, 0.92)
		bg_hover = Color(0.42, 0.15, 0.15, 1.0)
		border_col = COL_DANGER

	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg_norm, border_col))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg_hover, COL_ACCENT_GOLD))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg_hover.darkened(0.15), COL_ACCENT_GOLD))
	btn.add_theme_stylebox_override("focus", _make_panel_style(bg_hover, COL_ACCENT_TEAL))
	return btn

func _make_panel_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb

func _show_modal(
	title_text: String,
	body_text: String,
	action_label: String = "",
	mode: String = "close",
	url: String = "",
	show_cancel: bool = false,
	show_progress: bool = false,
	show_auto_toggle: bool = false,
	extra_label: String = "",
	extra2_label: String = ""
) -> void:
	_modal_title_lbl.text = title_text
	_modal_body_lbl.text = body_text
	_modal_action_btn.text = Localization.t("btn_close") if action_label.is_empty() else action_label
	_modal_cancel_btn.text = Localization.t("btn_cancel") if show_progress else Localization.t("btn_close")
	_modal_cancel_btn.visible = show_cancel
	_modal_progress_box.visible = show_progress
	_modal_auto_btn.visible = show_auto_toggle
	_modal_extra_btn.text = extra_label
	_modal_extra_btn.visible = not extra_label.is_empty()
	_modal_extra2_btn.text = extra2_label
	_modal_extra2_btn.visible = not extra2_label.is_empty()
	_refresh_auto_install_btn()
	_modal_mode = mode
	_modal_url = url
	_modal_backdrop.visible = true

func _on_modal_extra_pressed() -> void:
	AudioManager.play_ui_click()
	if _modal_mode == "open_combat_sandbox":
		get_tree().change_scene_to_file("res://scenes/world_sandbox.tscn")
	elif _modal_mode == "open_combat_sandbox":
		get_tree().change_scene_to_file("res://scenes/combat_sandbox.tscn")
	elif _modal_mode == "open_world_sandbox":
		get_tree().change_scene_to_file("res://scenes/fps_sandbox.tscn")

func _on_modal_extra2_pressed() -> void:
	AudioManager.play_ui_click()
	if _modal_mode == "open_combat_sandbox":
		get_tree().change_scene_to_file("res://scenes/fps_sandbox.tscn")

func _on_toggle_auto_install() -> void:
	AudioManager.play_ui_click()
	UpdateChecker.set_auto_install_enabled(not UpdateChecker.get_auto_install_enabled())
	_refresh_auto_install_btn()

func _on_modal_cancel_pressed() -> void:
	AudioManager.play_ui_click()
	if _modal_mode == "downloading":
		UpdateChecker.cancel_download()
	else:
		_modal_backdrop.visible = false

func _on_modal_action_pressed() -> void:
	AudioManager.play_ui_click()
	if _modal_mode == "quit" or _modal_mode == "restart_patch":
		get_tree().quit()
	elif _modal_mode == "open_url" and not _modal_url.is_empty():
		OS.shell_open(_modal_url)
		_modal_backdrop.visible = false
	elif _modal_mode == "start_download":
		UpdateChecker.start_update_download(_pending_update_info)
	elif _modal_mode == "grant_perm":
		UpdateChecker.open_install_permission_settings()
	elif _modal_mode == "install_now":
		UpdateChecker.trigger_install_pending()
	elif _modal_mode == "open_world_sandbox":
		get_tree().change_scene_to_file("res://scenes/world_sandbox.tscn")
	elif _modal_mode == "open_sandbox":
		get_tree().change_scene_to_file("res://scenes/fps_sandbox.tscn")
	elif _modal_mode == "retry_update":
		_on_update_pressed()
	elif _modal_mode == "downloading":
		_modal_backdrop.visible = false
	else:
		_modal_backdrop.visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _modal_backdrop != null and _modal_backdrop.visible:
			_modal_backdrop.visible = false
		else:
			_on_quit_pressed()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
			if _modal_backdrop != null and _modal_backdrop.visible:
				_modal_backdrop.visible = false
				get_viewport().set_input_as_handled()

func _on_play_pressed() -> void:
	AudioManager.play_ui_click()
	var mc: Dictionary = MissionDatabase.get_mission_counts()
	var body_txt: String = Localization.t("modal_play_body") % [
		int(mc.get("zones", GameConfig.TOTAL_ZONES)),
		GameConfig.MISSIONS_PER_ZONE,
		int(mc.get("story", 0)),
		int(mc.get("contract", 0))
	]
	_show_modal(Localization.t("modal_play_title"), body_txt, Localization.t("btn_open_combat_sandbox"), "open_combat_sandbox", "", true, false, false, Localization.t("btn_open_world_sandbox"), Localization.t("btn_open_sandbox"))

func _on_armory_pressed() -> void:
	AudioManager.play_ui_click()
	var body_txt: String = Localization.t("modal_armory_body") % WeaponDatabase.get_weapon_count()
	_show_modal(Localization.t("modal_armory_title"), body_txt)

func _on_last_stand_pressed() -> void:
	AudioManager.play_ui_click()
	_show_modal(Localization.t("modal_last_stand_title"), Localization.t("modal_last_stand_body"))

func _on_settings_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")

func _on_update_pressed() -> void:
	AudioManager.play_ui_click()
	if UpdateChecker.is_downloading():
		_show_downloading_modal("apk")
		return
	if UpdateChecker.is_checking():
		return
	UpdateChecker.check_for_updates()

func _show_downloading_modal(kind: String) -> void:
	var hint_txt: String = Localization.t("upd_downloading_pck_hint") if kind == "pck" else Localization.t("upd_downloading_apk_hint")
	_show_modal(
		Localization.t("upd_downloading_title"),
		hint_txt,
		Localization.t("btn_close"),
		"downloading",
		"",
		true,
		true,
		true
	)

func _on_update_check_started() -> void:
	_show_modal(Localization.t("upd_checking_title"), Localization.t("upd_checking_body"))

func _on_update_check_finished(res: Dictionary) -> void:
	_pending_update_info = res
	var status: String = str(res.get("status", "error"))
	var dl_url: String = str(res.get("download_url", ""))
	var mode_badge: String = (
		Localization.t("upd_native_active_badge")
		if UpdateChecker.is_native_updater_active()
		else Localization.t("upd_native_fallback_badge")
	)
	if status == "up_to_date":
		var body_ok: String = Localization.t("upd_up_to_date_body") % [
			str(res.get("local_ver", GameConfig.get_app_version())),
			int(res.get("local_code", 0)),
			str(res.get("notes", "-"))
		]
		_show_modal(Localization.t("upd_up_to_date_title"), body_ok + "\n\n[" + mode_badge + "]")
	elif status == "apk_available":
		var rem_v: String = str(res.get("remote_ver", "1.0.0"))
		var title_apk: String = Localization.t("upd_available_apk_title") % rem_v
		var body_apk: String = Localization.t("upd_available_apk_body") % [
			str(res.get("local_ver", "1.0.0")),
			int(res.get("local_code", 0)),
			rem_v,
			int(res.get("remote_code", 0)),
			str(res.get("size_text", "-")),
			str(res.get("updated_at", "-")),
			str(res.get("notes", "-"))
		]
		if UpdateChecker.is_native_updater_active():
			_show_modal(title_apk, body_apk + "\n\n[" + mode_badge + "]", Localization.t("upd_btn_download_install"), "start_download", dl_url, true, false, true)
		else:
			_show_modal(title_apk, body_apk + "\n\n[" + mode_badge + "]", Localization.t("btn_open_link"), "open_url", dl_url, true, false, false)
	elif status == "pck_available":
		var rem_pv: String = str(res.get("remote_ver", "1.0.0"))
		var title_pck: String = Localization.t("upd_available_pck_title") % rem_pv
		var body_pck: String = Localization.t("upd_available_pck_body") % [
			str(res.get("local_ver", "1.0.0")),
			int(res.get("remote_code", 0)),
			str(res.get("size_text", "-")),
			str(res.get("updated_at", "-")),
			str(res.get("notes", "-"))
		]
		_show_modal(title_pck, body_pck, Localization.t("upd_btn_download_pck"), "start_download", dl_url, true, false, false)
	elif status == "windows_available":
		var rem_wv: String = str(res.get("remote_ver", "0.1.0"))
		var title_w: String = Localization.t("upd_available_win_title") % rem_wv
		var body_w: String = Localization.t("upd_available_win_body") % [
			rem_wv,
			int(res.get("remote_code", 0)),
			str(res.get("size_text", "-")),
			str(res.get("updated_at", "-")),
			str(res.get("notes", "-"))
		]
		_show_modal(title_w, body_w, Localization.t("btn_open_link"), "open_url", dl_url, true)
	elif status == "no_release":
		var body_nr: String = Localization.t("upd_no_release_body") % [
			str(res.get("remote_ver", "1.0.0")),
			int(res.get("remote_code", 0))
		]
		_show_modal(Localization.t("upd_no_release_title"), body_nr + "\n\n[" + mode_badge + "]")
	else:
		var body_err: String = Localization.t("upd_error_body") % str(res.get("error_message", "Unknown error"))
		_show_modal(Localization.t("upd_error_title"), body_err, Localization.t("btn_retry"), "retry_update", "", true)

func _on_download_progress(info: Dictionary) -> void:
	var kind: String = str(info.get("kind", "apk"))
	if not _modal_backdrop.visible or _modal_mode != "downloading":
		_show_downloading_modal(kind)
	var pct: int = clampi(int(info.get("percent", 0)), 0, 100)
	var dl_bytes: int = int(info.get("bytes_downloaded", 0))
	var tot_bytes: int = int(info.get("bytes_total", 0))
	var phase: String = str(info.get("phase", "running"))
	var phase_lbl: String = Localization.t("upd_phase_running")
	if phase == "queued":
		phase_lbl = Localization.t("upd_phase_queued")
	elif phase == "pending":
		phase_lbl = Localization.t("upd_phase_pending")
	elif phase.begins_with("paused"):
		phase_lbl = Localization.t("upd_phase_paused")
	elif phase == "verifying":
		phase_lbl = Localization.t("upd_phase_verifying")
	_modal_progress_bar.value = float(pct)
	_modal_progress_lbl.text = Localization.t("upd_progress_status") % [
		phase_lbl,
		UpdateChecker.format_bytes(dl_bytes),
		UpdateChecker.format_bytes(tot_bytes),
		pct
	]

func _on_download_state_changed(info: Dictionary) -> void:
	var state: String = str(info.get("state", ""))
	if state == "downloading":
		_show_downloading_modal(str(info.get("kind", "apk")))
	elif state == "install_permission_needed":
		_show_modal(
			Localization.t("upd_perm_title"),
			Localization.t("upd_perm_body"),
			Localization.t("upd_btn_grant_perm"),
			"grant_perm",
			"",
			true
		)
	elif state == "ready_apk":
		var b_ready: String = Localization.t("upd_ready_apk_body") % str(info.get("size_text", "-"))
		_show_modal(
			Localization.t("upd_ready_apk_title"),
			b_ready,
			Localization.t("upd_btn_install_now"),
			"install_now",
			"",
			true
		)
	elif state == "installer_launched":
		_show_modal(
			Localization.t("upd_launched_title"),
			Localization.t("upd_launched_body"),
			Localization.t("upd_btn_install_now"),
			"install_now",
			"",
			true
		)
	elif state == "pck_installed":
		var p_ver: int = int(info.get("patch_version", 0))
		var b_pck: String = Localization.t("upd_pck_installed_body") % [p_ver, str(info.get("size_text", "-"))]
		_show_modal(
			Localization.t("upd_pck_installed_title"),
			b_pck,
			Localization.t("upd_btn_restart_patch"),
			"restart_patch",
			"",
			true
		)
	elif state == "cancelled":
		_show_modal(Localization.t("upd_cancelled_title"), Localization.t("upd_cancelled_body"))
	elif state == "error":
		var err_msg: String = str(info.get("message", "Unknown error"))
		var dl_u: String = str(info.get("download_url", ""))
		var b_err: String = Localization.t("upd_error_dl_body") % err_msg
		if not dl_u.is_empty():
			_show_modal(Localization.t("upd_error_dl_title"), b_err, Localization.t("btn_open_link"), "open_url", dl_u, true)
		else:
			_show_modal(Localization.t("upd_error_dl_title"), b_err, Localization.t("btn_retry"), "retry_update", "", true)

func _on_diag_pressed() -> void:
	AudioManager.play_ui_click()
	_show_modal(Localization.t("modal_diag_title"), GameConfig.get_runtime_summary())

func _on_quit_pressed() -> void:
	AudioManager.play_ui_click()
	_show_modal(
		Localization.t("modal_quit_title"),
		Localization.t("modal_quit_body"),
		Localization.t("btn_quit"),
		"quit",
		"",
		true
	)
