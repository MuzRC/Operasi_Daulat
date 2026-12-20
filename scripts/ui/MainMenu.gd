extends Control

# Menu Utama Awal — Operasi Daulat (Fasa 1A)
# Dibina secara programatik supaya ringan, responsif pada semua nisbah skrin telefon,
# dan mudah diperluaskan apabila Fasa 1B–8B masuk.

const COL_BG_TOP: Color = Color(0.06, 0.09, 0.08, 1.0)
const COL_BG_PANEL: Color = Color(0.09, 0.13, 0.12, 0.90)
const COL_BORDER: Color = Color(0.24, 0.36, 0.31, 0.85)
const COL_ACCENT_GOLD: Color = Color(0.94, 0.75, 0.30, 1.0)
const COL_ACCENT_TEAL: Color = Color(0.23, 0.66, 0.54, 1.0)
const COL_TEXT_MAIN: Color = Color(0.92, 0.95, 0.93, 1.0)
const COL_TEXT_DIM: Color = Color(0.62, 0.70, 0.67, 1.0)
const COL_DANGER: Color = Color(0.86, 0.33, 0.30, 1.0)

var _modal_backdrop: ColorRect
var _modal_title_lbl: Label
var _modal_body_lbl: Label
var _modal_action_btn: Button
var _modal_is_quit: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_build_ui()
	_build_modal()
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Latar taktikal asas
	draw_rect(Rect2(Vector2.ZERO, size), COL_BG_TOP, true)

	# Grid koordinat taktikal halus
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

	# Corak radar halus di sebelah kanan
	var center: Vector2 = Vector2(w * 0.74, h * 0.50)
	var max_r: float = minf(w, h) * 0.42
	var ring_col: Color = Color(0.23, 0.66, 0.54, 0.16)
	for i: int in range(1, 5):
		var rad: float = max_r * (float(i) / 4.0)
		draw_arc(center, rad, 0.0, TAU, 72, ring_col, 1.5, true)

	draw_line(Vector2(center.x - max_r * 1.12, center.y), Vector2(center.x + max_r * 1.12, center.y), ring_col, 1.0)
	draw_line(Vector2(center.x, center.y - max_r * 1.12), Vector2(center.x, center.y + max_r * 1.12), ring_col, 1.0)
	draw_circle(center, 5.0, Color(0.94, 0.75, 0.30, 0.65))

	# Jalur emas nipis di bahagian atas & bawah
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

	# Baris atas: tajuk + lencana versi
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(top_bar)

	var badge_lbl: Label = Label.new()
	badge_lbl.text = "● %s  |  %s" % [GameConfig.PHASE_TAG, GameConfig.REPO_SLUG]
	badge_lbl.add_theme_font_size_override("font_size", 16)
	badge_lbl.add_theme_color_override("font_color", COL_ACCENT_TEAL)
	badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(badge_lbl)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "v%s" % GameConfig.get_app_version()
	ver_lbl.add_theme_font_size_override("font_size", 18)
	ver_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	top_bar.add_child(ver_lbl)

	# Kandungan utama dua lajur (kiri: menu, kanan: kad status)
	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 36)
	root_vbox.add_child(body_hbox)

	# Lajur kiri: Tajuk besar & butang navigasi
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.15
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 10)
	body_hbox.add_child(left_col)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = GameConfig.APP_SUBTITLE
	sub_lbl.add_theme_font_size_override("font_size", 17)
	sub_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	left_col.add_child(sub_lbl)

	var title_lbl: Label = Label.new()
	title_lbl.text = GameConfig.APP_NAME
	title_lbl.add_theme_font_size_override("font_size", 50)
	title_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	left_col.add_child(title_lbl)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	left_col.add_child(spacer)

	var btn_play: Button = _create_tactical_button("MULAKAN MISI", true)
	btn_play.pressed.connect(_on_play_pressed)
	left_col.add_child(btn_play)

	var btn_armory: Button = _create_tactical_button("ARMORY & UPGRADE", false)
	btn_armory.pressed.connect(_on_armory_pressed)
	left_col.add_child(btn_armory)

	var btn_last_stand: Button = _create_tactical_button("MOD LAST STAND", false)
	btn_last_stand.pressed.connect(_on_last_stand_pressed)
	left_col.add_child(btn_last_stand)

	var row_util: HBoxContainer = HBoxContainer.new()
	row_util.add_theme_constant_override("separation", 10)
	left_col.add_child(row_util)

	var btn_settings: Button = _create_tactical_button("TETAPAN", false)
	btn_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_settings.pressed.connect(_on_settings_pressed)
	row_util.add_child(btn_settings)

	var btn_update: Button = _create_tactical_button("SEMAK KEMAS KINI", false)
	btn_update.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_update.pressed.connect(_on_update_pressed)
	row_util.add_child(btn_update)

	var btn_quit: Button = _create_tactical_button("KELUAR", false, true)
	btn_quit.pressed.connect(_on_quit_pressed)
	left_col.add_child(btn_quit)

	# Lajur kanan: Kad status binaan & diagnostik peranti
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

	var card_title: Label = Label.new()
	card_title.text = "RINGKASAN BINAAN"
	card_title.add_theme_font_size_override("font_size", 18)
	card_title.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	card_vbox.add_child(card_title)

	var card_info: Label = Label.new()
	card_info.text = (
		"• Kempen: %d Zon × %d Misi (%d misi unik)\n" % [
			GameConfig.TOTAL_ZONES,
			GameConfig.MISSIONS_PER_ZONE,
			GameConfig.TOTAL_HANDCRAFTED_MISSIONS
		]
		+ "• Pecahan: %d Cerita + %d Kontrak / Zon\n" % [
			GameConfig.STORY_MISSIONS_PER_ZONE,
			GameConfig.CONTRACT_MISSIONS_PER_ZONE
		]
		+ "• Grafik: Low-Poly Taktikal Berdetil\n"
		+ "• Enjin: Godot 4.6 (%s)\n" % GameConfig.get_renderer_name()
		+ "• Auto-Update: Dijadual di Fasa 2\n"
		+ "• Status: Ujian Boot APK Pertama"
	)
	card_info.add_theme_font_size_override("font_size", 15)
	card_info.add_theme_color_override("font_color", COL_TEXT_MAIN)
	card_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_vbox.add_child(card_info)

	var btn_diag: Button = _create_tactical_button("INFO PERANTI & DIAGNOSTIK", false)
	btn_diag.custom_minimum_size = Vector2(0, 44)
	btn_diag.add_theme_font_size_override("font_size", 15)
	btn_diag.pressed.connect(_on_diag_pressed)
	card_vbox.add_child(btn_diag)

	# Baris bawah
	var foot_lbl: Label = Label.new()
	foot_lbl.text = "Fasa 1A aktif • Kod permainan FPS belum dimuatkan lagi — binaan pengesahan CI/CD & skrin asas."
	foot_lbl.add_theme_font_size_override("font_size", 13)
	foot_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	root_vbox.add_child(foot_lbl)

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
	panel.custom_minimum_size = Vector2(560, 260)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.11, 0.98), COL_ACCENT_GOLD))
	center.add_child(panel)

	var pm: MarginContainer = MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 26)
	pm.add_theme_constant_override("margin_right", 26)
	pm.add_theme_constant_override("margin_top", 22)
	pm.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(pm)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	pm.add_child(pv)

	_modal_title_lbl = Label.new()
	_modal_title_lbl.add_theme_font_size_override("font_size", 24)
	_modal_title_lbl.add_theme_color_override("font_color", COL_ACCENT_GOLD)
	pv.add_child(_modal_title_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 130)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(scroll)

	_modal_body_lbl = Label.new()
	_modal_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body_lbl.add_theme_font_size_override("font_size", 16)
	_modal_body_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	scroll.add_child(_modal_body_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	pv.add_child(btn_row)

	_modal_action_btn = _create_tactical_button("TUTUP", true)
	_modal_action_btn.custom_minimum_size = Vector2(150, 48)
	_modal_action_btn.pressed.connect(_on_modal_action_pressed)
	btn_row.add_child(_modal_action_btn)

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

func _show_modal(title_text: String, body_text: String, action_label: String = "TUTUP", is_quit_mode: bool = false) -> void:
	_modal_title_lbl.text = title_text
	_modal_body_lbl.text = body_text
	_modal_action_btn.text = action_label
	_modal_is_quit = is_quit_mode
	_modal_backdrop.visible = true

func _on_modal_action_pressed() -> void:
	if _modal_is_quit:
		get_tree().quit()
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
	_show_modal(
		"KEMPEN — OPERASI DAULAT",
		"Enjin FPS, AI musuh & peta zon sedang dijadualkan.\n\n"
		+ "• Fasa 3A–3B: Kawalan FPS, sentuhan & senjata low-poly berdetil\n"
		+ "• Fasa 4A–4B: MapBuilder modular, 5 jenis AI & CampaignManager\n"
		+ "• Fasa 6A: Zon 1 (Pesisir & Jeti — 7 misi handcrafted pertama)"
	)

func _on_armory_pressed() -> void:
	_show_modal(
		"ARMORY & UPGRADE SENJATA",
		"Paparan 3D senjata berpusing, buka kunci senjata baharu (SMG, Shotgun, DMR/Sniper, Battle Rifle) "
		+ "dan naik taraf aksesori dijadualkan pada Fasa 5."
	)

func _on_last_stand_pressed() -> void:
	_show_modal(
		"MOD LAST STAND",
		"Mod bertahan gelombang musuh berasingan untuk menguji senjata tahap maksimum "
		+ "dijadualkan pada Fasa 8B selepas Zon 10 & bos akhir Komander Daris."
	)

func _on_settings_pressed() -> void:
	_show_modal(
		"TETAPAN PENUH",
		"Semua pilihan kawalan (sensitiviti, invert Y, saiz/ketelusan butang sentuh, auto-aim, auto-fire, gyro), "
		+ "grafik (kualiti, had FPS, FOV, render scale), audio, haptics & pilihan bahasa (BM/EN) akan dibina pada Fasa 1B."
	)

func _on_update_pressed() -> void:
	_show_modal(
		"SEMAK KEMAS KINI (STATUS FASA 1A)",
		"Butang semak kemas kini manual telah disediakan dalam Menu Utama.\n\n"
		+ "• Fasa 1A: Skema version.json & workflow CI/CD sudah aktif.\n"
		+ "• Fasa 1B: Pembacaan version.json dalam app & dialog notis kemas kini.\n"
		+ "• Fasa 2 : Plugin Android native (DownloadManager skrin off, FileProvider & auto-install anti-freeze)."
	)

func _on_diag_pressed() -> void:
	_show_modal("INFO PERANTI & DIAGNOSTIK", GameConfig.get_runtime_summary())

func _on_quit_pressed() -> void:
	_show_modal(
		"KELUAR DARI PERMAINAN?",
		"Tekan KELUAR untuk menutup Operasi Daulat.",
		"KELUAR",
		true
	)
