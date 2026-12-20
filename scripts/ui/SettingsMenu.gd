extends Control

# Skrin Tetapan Penuh — Operasi Daulat (Fasa 1B)
# 4 Tab: KAWALAN, GRAFIK, AUDIO, PAPARAN (responsif skrin telefon + pratonton crosshair)

const COL_BG: Color = Color(0.06, 0.09, 0.08, 1.0)
const COL_PANEL: Color = Color(0.09, 0.13, 0.12, 0.94)
const COL_ROW: Color = Color(0.11, 0.16, 0.14, 0.85)
const COL_BORDER: Color = Color(0.24, 0.36, 0.31, 0.85)
const COL_GOLD: Color = Color(0.94, 0.75, 0.30, 1.0)
const COL_TEAL: Color = Color(0.23, 0.66, 0.54, 1.0)
const COL_TEXT: Color = Color(0.92, 0.95, 0.93, 1.0)
const COL_DIM: Color = Color(0.62, 0.70, 0.67, 1.0)
const COL_DANGER: Color = Color(0.86, 0.33, 0.30, 1.0)

var _active_tab: int = 0
var _content_vbox: VBoxContainer
var _title_lbl: Label
var _status_lbl: Label
var _btn_back: Button
var _btn_reset_settings: Button
var _btn_reset_data: Button
var _tab_buttons: Array[Button] = []
var _xhair_preview: Control
var _toast_timer: float = 0.0
var _save_dirty_timer: float = 0.0

var _modal_backdrop: ColorRect
var _modal_title_lbl: Label
var _modal_body_lbl: Label
var _modal_confirm_btn: Button
var _modal_cancel_btn: Button
var _pending_confirm_action: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_build_layout()
	_build_modal()
	_refresh_headers()
	_rebuild_tab_content()
	queue_redraw()

func _process(delta: float) -> void:
	if _save_dirty_timer > 0.0:
		_save_dirty_timer -= delta
		if _save_dirty_timer <= 0.0:
			SaveManager.save_all()
			_flash_saved(Localization.t("set_saved_toast"))
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _status_lbl != null:
			_status_lbl.text = Localization.t("opt_note_save")
			_status_lbl.add_theme_color_override("font_color", COL_DIM)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_BG, true)
	var grid_col: Color = Color(0.16, 0.25, 0.22, 0.22)
	var step: float = 56.0
	var x: float = 0.0
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid_col, 1.0)
		x += step
	var y: float = 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), grid_col, 1.0)
		y += step
	draw_rect(Rect2(0.0, 0.0, size.x, 4.0), COL_GOLD, true)

func _build_layout() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# Baris atas
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root_vbox.add_child(header)

	_btn_back = _make_button("", false, false)
	_btn_back.custom_minimum_size = Vector2(140, 48)
	_btn_back.pressed.connect(_on_back_pressed)
	header.add_child(_btn_back)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 26)
	_title_lbl.add_theme_color_override("font_color", COL_GOLD)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title_lbl)

	var ver_badge: Label = Label.new()
	ver_badge.text = "v%s" % GameConfig.get_app_version()
	ver_badge.add_theme_font_size_override("font_size", 16)
	ver_badge.add_theme_color_override("font_color", COL_TEAL)
	header.add_child(ver_badge)

	# Baris tab
	var tabs_hbox: HBoxContainer = HBoxContainer.new()
	tabs_hbox.add_theme_constant_override("separation", 10)
	root_vbox.add_child(tabs_hbox)

	_tab_buttons.clear()
	for i: int in range(4):
		var tb: Button = _make_button("", false, false)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 46)
		tb.pressed.connect(_on_tab_selected.bind(i))
		tabs_hbox.add_child(tb)
		_tab_buttons.append(tb)

	# Panel kandungan boleh skrol
	var body_panel: PanelContainer = PanelContainer.new()
	body_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER))
	root_vbox.add_child(body_panel)

	var inner_margin: MarginContainer = MarginContainer.new()
	inner_margin.add_theme_constant_override("margin_left", 18)
	inner_margin.add_theme_constant_override("margin_right", 18)
	inner_margin.add_theme_constant_override("margin_top", 14)
	inner_margin.add_theme_constant_override("margin_bottom", 14)
	body_panel.add_child(inner_margin)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner_margin.add_child(scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_vbox)

	# Baris bawah: status + reset
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root_vbox.add_child(footer)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", COL_DIM)
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_status_lbl)

	_btn_reset_settings = _make_button("", false, false)
	_btn_reset_settings.custom_minimum_size = Vector2(210, 44)
	_btn_reset_settings.add_theme_font_size_override("font_size", 14)
	_btn_reset_settings.pressed.connect(_on_ask_reset_settings)
	footer.add_child(_btn_reset_settings)

	_btn_reset_data = _make_button("", false, true)
	_btn_reset_data.custom_minimum_size = Vector2(210, 44)
	_btn_reset_data.add_theme_font_size_override("font_size", 14)
	_btn_reset_data.pressed.connect(_on_ask_reset_data)
	footer.add_child(_btn_reset_data)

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
	panel.custom_minimum_size = Vector2(520, 220)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.11, 0.98), COL_GOLD))
	center.add_child(panel)

	var pm: MarginContainer = MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 24)
	pm.add_theme_constant_override("margin_right", 24)
	pm.add_theme_constant_override("margin_top", 20)
	pm.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(pm)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	pm.add_child(pv)

	_modal_title_lbl = Label.new()
	_modal_title_lbl.add_theme_font_size_override("font_size", 22)
	_modal_title_lbl.add_theme_color_override("font_color", COL_GOLD)
	pv.add_child(_modal_title_lbl)

	_modal_body_lbl = Label.new()
	_modal_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_body_lbl.add_theme_font_size_override("font_size", 15)
	_modal_body_lbl.add_theme_color_override("font_color", COL_TEXT)
	pv.add_child(_modal_body_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	pv.add_child(row)

	_modal_cancel_btn = _make_button("", false, false)
	_modal_cancel_btn.custom_minimum_size = Vector2(130, 46)
	_modal_cancel_btn.pressed.connect(_on_modal_cancel)
	row.add_child(_modal_cancel_btn)

	_modal_confirm_btn = _make_button("", false, true)
	_modal_confirm_btn.custom_minimum_size = Vector2(140, 46)
	_modal_confirm_btn.pressed.connect(_on_modal_confirm)
	row.add_child(_modal_confirm_btn)

func _refresh_headers() -> void:
	_title_lbl.text = Localization.t("set_title")
	_btn_back.text = "← " + Localization.t("btn_back")
	_btn_reset_settings.text = Localization.t("set_reset_btn")
	_btn_reset_data.text = Localization.t("set_reset_data_btn")
	_status_lbl.text = Localization.t("opt_note_save")
	_status_lbl.add_theme_color_override("font_color", COL_DIM)

	var tab_keys: Array[String] = ["set_tab_controls", "set_tab_graphics", "set_tab_audio", "set_tab_display"]
	for i: int in range(_tab_buttons.size()):
		var tb: Button = _tab_buttons[i]
		tb.text = Localization.t(tab_keys[i])
		var is_sel: bool = (i == _active_tab)
		_style_button(tb, is_sel, false)

func _on_tab_selected(tab_idx: int) -> void:
	AudioManager.play_ui_click()
	_active_tab = tab_idx
	_refresh_headers()
	_rebuild_tab_content()

func _rebuild_tab_content() -> void:
	for c: Node in _content_vbox.get_children():
		c.queue_free()
	_xhair_preview = null

	if _active_tab == 0:
		_add_slider_row("opt_sens_x", "sens_x", 0.2, 3.0, 0.05, "%.2fx")
		_add_slider_row("opt_sens_y", "sens_y", 0.2, 3.0, 0.05, "%.2fx")
		_add_slider_row("opt_ads_sens", "ads_sens_mult", 0.2, 1.5, 0.05, "%.2fx")
		_add_toggle_row("opt_invert_y", "invert_y")
		_add_slider_row("opt_touch_scale", "touch_btn_scale", 0.7, 1.5, 0.05, "%.0f%%", 100.0)
		_add_slider_row("opt_touch_opacity", "touch_btn_opacity", 0.3, 1.0, 0.05, "%.0f%%", 100.0)
		_add_option_row("opt_auto_aim", "auto_aim_level", [
			{"label": Localization.t("opt_auto_aim_off"), "val": 0},
			{"label": Localization.t("opt_auto_aim_low"), "val": 1},
			{"label": Localization.t("opt_auto_aim_high"), "val": 2}
		])
		_add_toggle_row("opt_auto_fire", "auto_fire")
		_add_toggle_row("opt_gyro_aim", "gyro_aim")
		_add_slider_row("opt_gyro_sens", "gyro_sens", 0.2, 3.0, 0.05, "%.2fx")
		_add_option_row("opt_ads_mode", "ads_mode", [
			{"label": Localization.t("opt_mode_hold"), "val": 0},
			{"label": Localization.t("opt_mode_toggle"), "val": 1}
		])
		_add_option_row("opt_sprint_mode", "sprint_mode", [
			{"label": Localization.t("opt_mode_hold"), "val": 0},
			{"label": Localization.t("opt_mode_toggle"), "val": 1}
		])
		_add_toggle_row("opt_left_handed", "left_handed_hud")
	elif _active_tab == 1:
		_add_option_row("opt_quality", "graphics_quality", [
			{"label": Localization.t("opt_qual_low"), "val": 0},
			{"label": Localization.t("opt_qual_med"), "val": 1},
			{"label": Localization.t("opt_qual_high"), "val": 2}
		])
		_add_option_row("opt_fps_limit", "fps_limit", [
			{"label": "30 FPS", "val": 30},
			{"label": "45 FPS", "val": 45},
			{"label": "60 FPS", "val": 60}
		])
		_add_toggle_row("opt_shadows", "shadows_enabled")
		_add_slider_row("opt_fov", "fov", 60.0, 95.0, 1.0, "%.0f°")
		_add_slider_row("opt_render_scale", "render_scale", 0.65, 1.0, 0.05, "%.0f%%", 100.0)
		_add_toggle_row("opt_particles", "particles_enabled")
	elif _active_tab == 2:
		_add_slider_row("opt_vol_master", "vol_master", 0.0, 1.0, 0.05, "%.0f%%", 100.0)
		_add_slider_row("opt_vol_sfx", "vol_sfx", 0.0, 1.0, 0.05, "%.0f%%", 100.0)
		_add_slider_row("opt_vol_music", "vol_music", 0.0, 1.0, 0.05, "%.0f%%", 100.0)
		_add_slider_row("opt_vol_radio", "vol_radio", 0.0, 1.0, 0.05, "%.0f%%", 100.0)
		_add_toggle_row("opt_haptics", "haptics_enabled")
	else:
		_add_language_row()
		_add_toggle_row("opt_show_fps", "show_fps")
		_add_option_row("opt_crosshair_style", "crosshair_style", [
			{"label": Localization.t("opt_xhair_classic"), "val": 0},
			{"label": Localization.t("opt_xhair_dot"), "val": 1},
			{"label": Localization.t("opt_xhair_tactical"), "val": 2}
		])
		_add_slider_row("opt_crosshair_size", "crosshair_size", 0.6, 1.8, 0.05, "%.2fx")
		_add_option_row("opt_crosshair_color", "crosshair_color", [
			{"label": Localization.t("opt_col_white"), "val": 0},
			{"label": Localization.t("opt_col_green"), "val": 1},
			{"label": Localization.t("opt_col_gold"), "val": 2},
			{"label": Localization.t("opt_col_red"), "val": 3}
		])
		_add_toggle_row("opt_hit_marker", "hit_marker_enabled")
		_add_toggle_row("opt_damage_numbers", "damage_numbers")
		_add_crosshair_preview_row()

func _make_row_panel() -> HBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(COL_ROW, Color(0.20, 0.30, 0.26, 0.65)))
	_content_vbox.add_child(panel)

	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(m)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.custom_minimum_size = Vector2(0, 38)
	m.add_child(hb)
	return hb

func _add_slider_row(label_key: String, setting_key: String, min_v: float, max_v: float, step_v: float, fmt: String, display_mult: float = 1.0) -> void:
	var hb: HBoxContainer = _make_row_panel()

	var lbl: Label = Label.new()
	lbl.text = Localization.t(label_key)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = SaveManager.get_setting_float(setting_key, min_v)
	slider.custom_minimum_size = Vector2(240, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(slider)

	var val_lbl: Label = Label.new()
	val_lbl.text = fmt % (slider.value * display_mult)
	val_lbl.custom_minimum_size = Vector2(78, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 16)
	val_lbl.add_theme_color_override("font_color", COL_GOLD)
	hb.add_child(val_lbl)

	slider.value_changed.connect(_on_slider_changed.bind(setting_key, val_lbl, fmt, display_mult))

func _on_slider_changed(new_val: float, setting_key: String, val_lbl: Label, fmt: String, display_mult: float) -> void:
	val_lbl.text = fmt % (new_val * display_mult)
	SaveManager.set_setting(setting_key, new_val, false)
	_save_dirty_timer = 0.35
	if _xhair_preview != null:
		_xhair_preview.queue_redraw()

func _add_toggle_row(label_key: String, setting_key: String) -> void:
	var hb: HBoxContainer = _make_row_panel()

	var lbl: Label = Label.new()
	lbl.text = Localization.t(label_key)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var cur_val: bool = SaveManager.get_setting_bool(setting_key, false)
	var btn: Button = _make_button(Localization.t("opt_on") if cur_val else Localization.t("opt_off"), cur_val, false)
	btn.custom_minimum_size = Vector2(128, 38)
	btn.add_theme_font_size_override("font_size", 15)
	btn.pressed.connect(_on_toggle_pressed.bind(setting_key, btn))
	hb.add_child(btn)

func _on_toggle_pressed(setting_key: String, btn: Button) -> void:
	AudioManager.play_ui_click()
	var next_val: bool = not SaveManager.get_setting_bool(setting_key, false)
	SaveManager.set_setting(setting_key, next_val, true)
	btn.text = Localization.t("opt_on") if next_val else Localization.t("opt_off")
	_style_button(btn, next_val, false)
	_flash_saved(Localization.t("set_saved_toast"))

func _add_option_row(label_key: String, setting_key: String, options: Array[Dictionary]) -> void:
	var hb: HBoxContainer = _make_row_panel()

	var lbl: Label = Label.new()
	lbl.text = Localization.t(label_key)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var opt_btn: OptionButton = OptionButton.new()
	opt_btn.custom_minimum_size = Vector2(220, 40)
	opt_btn.add_theme_font_size_override("font_size", 15)
	var cur_val: int = SaveManager.get_setting_int(setting_key, 0)
	var sel_idx: int = 0
	for i: int in range(options.size()):
		var entry: Dictionary = options[i]
		var entry_val: int = int(entry.get("val", i))
		opt_btn.add_item(str(entry.get("label", "")), entry_val)
		if entry_val == cur_val:
			sel_idx = i
	opt_btn.select(sel_idx)
	opt_btn.item_selected.connect(_on_option_selected.bind(setting_key, opt_btn))
	hb.add_child(opt_btn)

func _on_option_selected(idx: int, setting_key: String, opt_btn: OptionButton) -> void:
	AudioManager.play_ui_click()
	var selected_val: int = opt_btn.get_item_id(idx)
	SaveManager.set_setting(setting_key, selected_val, true)
	_flash_saved(Localization.t("set_saved_toast"))
	if _xhair_preview != null:
		_xhair_preview.queue_redraw()

func _add_language_row() -> void:
	var hb: HBoxContainer = _make_row_panel()

	var lbl: Label = Label.new()
	lbl.text = Localization.t("opt_language")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var cur_lang: String = SaveManager.get_setting_string("language", "ms")
	var btn_ms: Button = _make_button(Localization.t("opt_lang_ms"), cur_lang == "ms", false)
	btn_ms.custom_minimum_size = Vector2(150, 38)
	btn_ms.add_theme_font_size_override("font_size", 14)
	btn_ms.pressed.connect(_on_language_selected.bind("ms"))
	hb.add_child(btn_ms)

	var btn_en: Button = _make_button(Localization.t("opt_lang_en"), cur_lang == "en", false)
	btn_en.custom_minimum_size = Vector2(130, 38)
	btn_en.add_theme_font_size_override("font_size", 14)
	btn_en.pressed.connect(_on_language_selected.bind("en"))
	hb.add_child(btn_en)

func _on_language_selected(lang_code: String) -> void:
	AudioManager.play_ui_click()
	SaveManager.set_setting("language", lang_code, true)
	_refresh_headers()
	_rebuild_tab_content()
	_flash_saved(Localization.t("set_saved_toast"))

func _add_crosshair_preview_row() -> void:
	var hb: HBoxContainer = _make_row_panel()

	var lbl: Label = Label.new()
	lbl.text = Localization.t("opt_xhair_preview")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", COL_GOLD)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(180, 64)
	box.draw.connect(_draw_crosshair_preview.bind(box))
	hb.add_child(box)
	_xhair_preview = box

func _draw_crosshair_preview(ctrl: Control) -> void:
	ctrl.draw_rect(Rect2(Vector2.ZERO, ctrl.size), Color(0.04, 0.06, 0.06, 1.0), true)
	ctrl.draw_rect(Rect2(Vector2.ZERO, ctrl.size), COL_BORDER, false, 1.5)
	var c: Vector2 = ctrl.size * 0.5
	var style_id: int = SaveManager.get_setting_int("crosshair_style", 0)
	var sz: float = SaveManager.get_setting_float("crosshair_size", 1.0)
	var col_id: int = SaveManager.get_setting_int("crosshair_color", 1)
	var col: Color = Color(0.95, 0.95, 0.95, 1.0)
	if col_id == 1:
		col = Color(0.28, 0.95, 0.55, 1.0)
	elif col_id == 2:
		col = Color(0.98, 0.78, 0.25, 1.0)
	elif col_id == 3:
		col = Color(0.96, 0.30, 0.30, 1.0)

	if style_id == 1:
		ctrl.draw_circle(c, 3.5 * sz, col)
	elif style_id == 2:
		var gap: float = 10.0 * sz
		var ln: float = 7.0 * sz
		ctrl.draw_line(c + Vector2(-gap, -ln), c + Vector2(-gap, ln), col, 2.0)
		ctrl.draw_line(c + Vector2(gap, -ln), c + Vector2(gap, ln), col, 2.0)
		ctrl.draw_circle(c, 2.0, col)
	else:
		var g: float = 5.0 * sz
		var l: float = 13.0 * sz
		ctrl.draw_line(c + Vector2(-l, 0.0), c + Vector2(-g, 0.0), col, 2.0)
		ctrl.draw_line(c + Vector2(g, 0.0), c + Vector2(l, 0.0), col, 2.0)
		ctrl.draw_line(c + Vector2(0.0, -l), c + Vector2(0.0, -g), col, 2.0)
		ctrl.draw_line(c + Vector2(0.0, g), c + Vector2(0.0, l), col, 2.0)

func _flash_saved(msg: String) -> void:
	_status_lbl.text = "✓ " + msg
	_status_lbl.add_theme_color_override("font_color", COL_TEAL)
	_toast_timer = 2.2

func _make_button(text_val: String, is_active: bool, is_danger: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 16)
	_style_button(btn, is_active, is_danger)
	return btn

func _style_button(btn: Button, is_active: bool, is_danger: bool) -> void:
	var bg_n: Color = Color(0.14, 0.22, 0.19, 0.94)
	var bg_h: Color = Color(0.19, 0.30, 0.26, 1.0)
	var b_col: Color = COL_BORDER
	var f_col: Color = COL_TEXT

	if is_active:
		bg_n = Color(0.76, 0.56, 0.18, 1.0)
		bg_h = Color(0.88, 0.67, 0.24, 1.0)
		b_col = COL_GOLD
		f_col = Color(0.06, 0.08, 0.07, 1.0)
	elif is_danger:
		bg_n = Color(0.28, 0.11, 0.11, 0.94)
		bg_h = Color(0.42, 0.15, 0.15, 1.0)
		b_col = COL_DANGER

	btn.add_theme_color_override("font_color", f_col)
	btn.add_theme_color_override("font_hover_color", f_col)
	btn.add_theme_color_override("font_pressed_color", f_col)
	btn.add_theme_stylebox_override("normal", _make_style(bg_n, b_col))
	btn.add_theme_stylebox_override("hover", _make_style(bg_h, COL_GOLD))
	btn.add_theme_stylebox_override("pressed", _make_style(bg_h.darkened(0.14), COL_GOLD))
	btn.add_theme_stylebox_override("focus", _make_style(bg_h, COL_TEAL))

func _make_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb

func _on_ask_reset_settings() -> void:
	AudioManager.play_ui_click()
	_pending_confirm_action = "reset_settings"
	_modal_title_lbl.text = Localization.t("set_reset_confirm_title")
	_modal_body_lbl.text = Localization.t("set_reset_confirm_body")
	_modal_cancel_btn.text = Localization.t("btn_cancel")
	_modal_confirm_btn.text = Localization.t("btn_confirm")
	_modal_backdrop.visible = true

func _on_ask_reset_data() -> void:
	AudioManager.play_ui_click()
	_pending_confirm_action = "reset_data"
	_modal_title_lbl.text = Localization.t("set_reset_data_title")
	_modal_body_lbl.text = Localization.t("set_reset_data_body")
	_modal_cancel_btn.text = Localization.t("btn_cancel")
	_modal_confirm_btn.text = Localization.t("btn_confirm")
	_modal_backdrop.visible = true

func _on_modal_cancel() -> void:
	AudioManager.play_ui_click()
	_pending_confirm_action = ""
	_modal_backdrop.visible = false

func _on_modal_confirm() -> void:
	AudioManager.play_ui_click()
	if _pending_confirm_action == "reset_settings":
		SaveManager.reset_settings_to_default()
		_refresh_headers()
		_rebuild_tab_content()
		_flash_saved(Localization.t("set_done_reset"))
	elif _pending_confirm_action == "reset_data":
		SaveManager.reset_campaign_progress()
		_flash_saved(Localization.t("set_done_reset_data"))
	_pending_confirm_action = ""
	_modal_backdrop.visible = false

func _on_back_pressed() -> void:
	AudioManager.play_ui_click()
	_save_dirty_timer = 0.0
	SaveManager.save_all()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _modal_backdrop != null and _modal_backdrop.visible:
			_on_modal_cancel()
		else:
			_on_back_pressed()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
			if _modal_backdrop != null and _modal_backdrop.visible:
				_on_modal_cancel()
			else:
				_on_back_pressed()
			get_viewport().set_input_as_handled()
