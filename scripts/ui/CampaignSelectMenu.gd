extends Control

# Skrin Pilihan Kempen & Misi — Operasi Daulat (Fasa 6A)
# Memaparkan semua 10 Zon (Babak 1–3) serta 7 misi setiap zon (4 Cerita + 3 Kontrak Unik),
# lengkap dengan status selesai/senyap, taklimat misi, butang lancar terus & pintasan sandbox.

const COL_BG: Color = Color(0.05, 0.08, 0.07, 1.0)
const COL_PANEL: Color = Color(0.08, 0.12, 0.11, 0.94)
const COL_CARD: Color = Color(0.11, 0.16, 0.14, 0.92)
const COL_BORDER: Color = Color(0.24, 0.36, 0.31, 0.85)
const COL_GOLD: Color = Color(0.94, 0.75, 0.30, 1.0)
const COL_TEAL: Color = Color(0.23, 0.66, 0.54, 1.0)
const COL_TEXT: Color = Color(0.92, 0.95, 0.93, 1.0)
const COL_DIM: Color = Color(0.62, 0.70, 0.67, 1.0)
const COL_LOCK: Color = Color(0.76, 0.32, 0.28, 1.0)

var _selected_zone_id: int = 1
var _selected_mission_id: String = ""

var _balance_lbl: Label
var _zones_vbox: VBoxContainer
var _zone_title_lbl: Label
var _zone_meta_lbl: Label
var _missions_vbox: VBoxContainer
var _brief_title_lbl: Label
var _brief_body_lbl: Label
var _deploy_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected_zone_id = clampi(MissionDatabase.selected_zone_id, 1, GameConfig.TOTAL_ZONES)
	_selected_mission_id = MissionDatabase.selected_mission_id
	var cur_meta: Dictionary = MissionDatabase.get_mission_by_id(_selected_mission_id)
	if cur_meta.is_empty() or int(cur_meta.get("zone_id", -1)) != _selected_zone_id:
		var zl: Array[Dictionary] = MissionDatabase.get_missions_for_zone(_selected_zone_id)
		if zl.size() > 0:
			_selected_mission_id = str(zl[0].get("id", ""))
			MissionDatabase.selected_mission_id = _selected_mission_id
	_build_layout()
	_refresh_all()
	AudioManager.start_menu_ambient()

func _build_layout() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	# HEADER
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_vb.add_child(hdr)

	var btn_back: Button = _make_btn("<- " + Localization.t("btn_back"), false, false)
	btn_back.custom_minimum_size = Vector2(124, 42)
	btn_back.pressed.connect(_on_back_pressed)
	hdr.add_child(btn_back)

	var title_lbl: Label = Label.new()
	title_lbl.text = Localization.t("camp_title")
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", COL_GOLD)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(title_lbl)

	_balance_lbl = Label.new()
	_balance_lbl.add_theme_font_size_override("font_size", 15)
	_balance_lbl.add_theme_color_override("font_color", COL_TEAL)
	_balance_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(_balance_lbl)

	var btn_armory: Button = _make_btn(Localization.t("menu_armory"), false, false)
	btn_armory.custom_minimum_size = Vector2(160, 42)
	btn_armory.add_theme_font_size_override("font_size", 13)
	btn_armory.pressed.connect(_on_armory_pressed)
	hdr.add_child(btn_armory)

	# BODY 2 LAJUR (Senarai 10 Zon | Senarai 7 Misi + Taklimat)
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(body_hb)

	# KIRI: 10 Zon
	var left_p: PanelContainer = PanelContainer.new()
	left_p.custom_minimum_size = Vector2(278, 0)
	left_p.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER))
	body_hb.add_child(left_p)

	var lm: MarginContainer = _make_margin(left_p, 10, 10)
	var lscroll: ScrollContainer = ScrollContainer.new()
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lm.add_child(lscroll)

	_zones_vbox = VBoxContainer.new()
	_zones_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zones_vbox.add_theme_constant_override("separation", 7)
	lscroll.add_child(_zones_vbox)

	# KANAN: 7 Misi + Panel Taklimat Bawah
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 10)
	body_hb.add_child(right_vb)

	var mp: PanelContainer = PanelContainer.new()
	mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mp.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER))
	right_vb.add_child(mp)

	var mm: MarginContainer = _make_margin(mp, 14, 12)
	var m_inner: VBoxContainer = VBoxContainer.new()
	m_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_inner.add_theme_constant_override("separation", 8)
	mm.add_child(m_inner)

	var zh: HBoxContainer = HBoxContainer.new()
	m_inner.add_child(zh)

	_zone_title_lbl = Label.new()
	_zone_title_lbl.add_theme_font_size_override("font_size", 20)
	_zone_title_lbl.add_theme_color_override("font_color", COL_GOLD)
	_zone_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zh.add_child(_zone_title_lbl)

	_zone_meta_lbl = Label.new()
	_zone_meta_lbl.add_theme_font_size_override("font_size", 13)
	_zone_meta_lbl.add_theme_color_override("font_color", COL_TEAL)
	zh.add_child(_zone_meta_lbl)

	var mscroll: ScrollContainer = ScrollContainer.new()
	mscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m_inner.add_child(mscroll)

	_missions_vbox = VBoxContainer.new()
	_missions_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_vbox.add_theme_constant_override("separation", 7)
	mscroll.add_child(_missions_vbox)

	# KAD TAKLIMAT & LANCAR MISI
	var bp: PanelContainer = PanelContainer.new()
	bp.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.11, 0.10, 0.96), COL_GOLD))
	right_vb.add_child(bp)

	var bm: MarginContainer = _make_margin(bp, 14, 10)
	var bhb: HBoxContainer = HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 14)
	bm.add_child(bhb)

	var b_left: VBoxContainer = VBoxContainer.new()
	b_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left.add_theme_constant_override("separation", 4)
	bhb.add_child(b_left)

	_brief_title_lbl = Label.new()
	_brief_title_lbl.add_theme_font_size_override("font_size", 16)
	_brief_title_lbl.add_theme_color_override("font_color", COL_GOLD)
	b_left.add_child(_brief_title_lbl)

	_brief_body_lbl = Label.new()
	_brief_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief_body_lbl.add_theme_font_size_override("font_size", 13)
	_brief_body_lbl.add_theme_color_override("font_color", COL_TEXT)
	b_left.add_child(_brief_body_lbl)

	_deploy_btn = _make_btn(Localization.t("camp_btn_deploy"), true, false)
	_deploy_btn.custom_minimum_size = Vector2(180, 56)
	_deploy_btn.add_theme_font_size_override("font_size", 16)
	_deploy_btn.pressed.connect(_on_deploy_pressed)
	bhb.add_child(_deploy_btn)

	# BARIS BAWAH: Pintasan Ujian Sandbox (Fasa 3A–4B kekal boleh diakses)
	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(foot_hb)

	var sb_lbl: Label = Label.new()
	sb_lbl.text = Localization.t("camp_sandbox_row")
	sb_lbl.add_theme_font_size_override("font_size", 12)
	sb_lbl.add_theme_color_override("font_color", COL_DIM)
	sb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot_hb.add_child(sb_lbl)

	for entry: Dictionary in [
		{"key": "btn_open_combat_sandbox", "scene": "res://scenes/combat_sandbox.tscn"},
		{"key": "btn_open_world_sandbox", "scene": "res://scenes/world_sandbox.tscn"},
		{"key": "btn_open_sandbox", "scene": "res://scenes/fps_sandbox.tscn"}
	]:
		var btn_s: Button = _make_btn(Localization.t(str(entry["key"])), false, false)
		btn_s.custom_minimum_size = Vector2(142, 34)
		btn_s.add_theme_font_size_override("font_size", 12)
		btn_s.pressed.connect(_on_open_scene.bind(str(entry["scene"])))
		foot_hb.add_child(btn_s)

func _refresh_all() -> void:
	_balance_lbl.text = Localization.t("arm_balance_fmt") % [SaveManager.get_credits(), SaveManager.get_xp()]
	_rebuild_zone_list()
	_rebuild_mission_list()
	_refresh_briefing_panel()

func _rebuild_zone_list() -> void:
	for c: Node in _zones_vbox.get_children():
		c.queue_free()
	var is_en: bool = (Localization.get_language() == "en")
	var last_act: int = -1
	for z: Dictionary in MissionDatabase.get_zones():
		var act_n: int = int(z.get("act", 1))
		if act_n != last_act:
			last_act = act_n
			var ah: Label = Label.new()
			ah.text = Localization.t("camp_act_fmt") % act_n
			ah.add_theme_font_size_override("font_size", 12)
			ah.add_theme_color_override("font_color", COL_GOLD)
			_zones_vbox.add_child(ah)

		var zid: int = int(z.get("id", 1))
		var zname: String = str(z.get("name_en" if is_en else "name_ms", "Zone %d" % zid))
		var built: bool = MissionDatabase.is_zone_implemented(zid)
		var done_n: int = SaveManager.get_zone_completed_count(zid)
		var tag: String = ("[%d/7]" % done_n) if built else ("[%s]" % str(z.get("phase", "6B")))
		var txt: String = "Z%02d %s  %s" % [zid, zname, tag]
		var b: Button = _make_btn(txt, zid == _selected_zone_id, not built and zid != _selected_zone_id)
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_zone_selected.bind(zid))
		_zones_vbox.add_child(b)

func _rebuild_mission_list() -> void:
	for c: Node in _missions_vbox.get_children():
		c.queue_free()
	var is_en: bool = (Localization.get_language() == "en")
	var z_meta: Dictionary = MissionDatabase.get_zone_by_id(_selected_zone_id)
	var zname: String = str(z_meta.get("name_en" if is_en else "name_ms", ""))
	_zone_title_lbl.text = "Z%02d — %s" % [_selected_zone_id, zname.to_upper()]
	var done_n: int = SaveManager.get_zone_completed_count(_selected_zone_id)
	_zone_meta_lbl.text = Localization.t("camp_zone_progress_fmt") % [done_n, 7]

	var m_list: Array[Dictionary] = MissionDatabase.get_missions_for_zone(_selected_zone_id)
	var has_selected_here: bool = false
	var first_valid: String = ""
	var cur_section: String = ""

	for m: Dictionary in m_list:
		var mid: String = str(m.get("id", ""))
		var mtype: String = str(m.get("type", "story"))
		if mtype != cur_section:
			cur_section = mtype
			var sh: Label = Label.new()
			sh.text = Localization.t("camp_sec_story") if mtype == "story" else Localization.t("camp_sec_contract")
			sh.add_theme_font_size_override("font_size", 13)
			sh.add_theme_color_override("font_color", COL_TEAL)
			_missions_vbox.add_child(sh)

		var impl: bool = bool(m.get("implemented", false))
		var unlocked: bool = MissionDatabase.is_mission_unlocked(mid)
		var done: bool = SaveManager.is_mission_completed(mid)
		if first_valid.is_empty():
			first_valid = mid
		if mid == _selected_mission_id:
			has_selected_here = true

		var title_k: String = str(m.get("title_key", ""))
		var m_title: String = Localization.t(title_k) if not title_k.is_empty() else str(m.get("label_en" if is_en else "label_ms", mid))
		var badge: String = ""
		if done:
			var rec: Dictionary = SaveManager.get_mission_record(mid)
			badge = Localization.t("camp_badge_stealth_ok") if bool(rec.get("stealth_cleared", false)) else Localization.t("camp_badge_done")
		elif not impl:
			badge = Localization.t("camp_badge_soon_fmt") % str(m.get("phase", "6B"))
		elif not unlocked:
			badge = Localization.t("camp_badge_locked")
		else:
			badge = Localization.t("camp_badge_ready")

		var w_id: String = str(m.get("weather", ""))
		var w_txt: String = ("  |  " + Localization.t("w_" + w_id, w_id)) if not w_id.is_empty() else ""
		var row_txt: String = "%s  —  %s%s" % [m_title, badge, w_txt]
		var btn: Button = _make_btn(row_txt, mid == _selected_mission_id, (not impl or not unlocked) and mid != _selected_mission_id)
		btn.custom_minimum_size = Vector2(0, 48)
		btn.add_theme_font_size_override("font_size", 13)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_on_mission_selected.bind(mid))
		_missions_vbox.add_child(btn)

	if not has_selected_here and not first_valid.is_empty():
		_selected_mission_id = first_valid

func _refresh_briefing_panel() -> void:
	var meta: Dictionary = MissionDatabase.get_mission_by_id(_selected_mission_id)
	if meta.is_empty():
		_brief_title_lbl.text = "-"
		_brief_body_lbl.text = ""
		_deploy_btn.disabled = true
		return
	var is_en: bool = (Localization.get_language() == "en")
	var impl: bool = bool(meta.get("implemented", false))
	var unlocked: bool = MissionDatabase.is_mission_unlocked(_selected_mission_id)
	var title_k: String = str(meta.get("title_key", ""))
	var m_title: String = Localization.t(title_k) if not title_k.is_empty() else str(meta.get("label_en" if is_en else "label_ms", _selected_mission_id))
	_brief_title_lbl.text = m_title

	if not impl:
		_brief_body_lbl.text = Localization.t("camp_soon_desc_fmt") % str(meta.get("phase", "6B"))
		_deploy_btn.text = Localization.t("camp_btn_soon")
		_deploy_btn.disabled = true
		_style_btn(_deploy_btn, false, true)
		return

	var bk: String = str(meta.get("brief_key", ""))
	var tag_k: String = str(meta.get("tag_key", ""))
	var body_s: String = Localization.t(bk) if not bk.is_empty() else ""
	if not tag_k.is_empty():
		body_s += "\n[" + Localization.t(tag_k) + "]"
	if not unlocked:
		body_s += "\n" + Localization.t("camp_unlock_hint")
	_brief_body_lbl.text = body_s
	_deploy_btn.text = Localization.t("camp_btn_deploy") if unlocked else Localization.t("camp_badge_locked")
	_deploy_btn.disabled = not unlocked
	_style_btn(_deploy_btn, unlocked, not unlocked)

func _on_zone_selected(zid: int) -> void:
	AudioManager.play_ui_click()
	_selected_zone_id = zid
	MissionDatabase.selected_zone_id = zid
	var zm_list: Array[Dictionary] = MissionDatabase.get_missions_for_zone(zid)
	if zm_list.size() > 0:
		_selected_mission_id = str(zm_list[0].get("id", ""))
		MissionDatabase.selected_mission_id = _selected_mission_id
	else:
		_selected_mission_id = ""
	_rebuild_zone_list()
	_rebuild_mission_list()
	_refresh_briefing_panel()

func _on_mission_selected(mid: String) -> void:
	AudioManager.play_ui_click()
	_selected_mission_id = mid
	MissionDatabase.selected_mission_id = mid
	_rebuild_mission_list()
	_refresh_briefing_panel()

func _on_deploy_pressed() -> void:
	if not MissionDatabase.is_mission_unlocked(_selected_mission_id):
		AudioManager.play_ui_error()
		return
	AudioManager.play_ui_confirm()
	MissionDatabase.selected_zone_id = _selected_zone_id
	MissionDatabase.selected_mission_id = _selected_mission_id
	get_tree().change_scene_to_file("res://scenes/mission_runner.tscn")

func _on_armory_pressed() -> void:
	AudioManager.play_ui_confirm()
	get_tree().change_scene_to_file("res://scenes/armory_menu.tscn")

func _on_open_scene(scene_path: String) -> void:
	AudioManager.play_ui_click()
	get_tree().change_scene_to_file(scene_path)

func _on_back_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_pressed()

func _make_margin(parent: Control, mx: int, my: int) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", mx)
	m.add_theme_constant_override("margin_right", mx)
	m.add_theme_constant_override("margin_top", my)
	m.add_theme_constant_override("margin_bottom", my)
	parent.add_child(m)
	return m

func _make_btn(txt: String, is_active: bool, is_muted: bool) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_ALL
	_style_btn(b, is_active, is_muted)
	return b

func _style_btn(b: Button, is_active: bool, is_muted: bool) -> void:
	var bg_n: Color = Color(0.14, 0.22, 0.19, 0.94)
	var bg_h: Color = Color(0.19, 0.30, 0.26, 1.0)
	var bd: Color = COL_BORDER
	var fc: Color = COL_TEXT
	if is_active:
		bg_n = Color(0.76, 0.56, 0.18, 1.0)
		bg_h = Color(0.88, 0.67, 0.24, 1.0)
		bd = COL_GOLD
		fc = Color(0.06, 0.08, 0.07, 1.0)
	elif is_muted:
		bg_n = Color(0.14, 0.13, 0.13, 0.85)
		bd = Color(0.38, 0.22, 0.20, 0.78)
		fc = COL_DIM
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_pressed_color", fc)
	b.add_theme_stylebox_override("normal", _make_style(bg_n, bd))
	b.add_theme_stylebox_override("hover", _make_style(bg_h, COL_GOLD))
	b.add_theme_stylebox_override("pressed", _make_style(bg_h.darkened(0.15), COL_GOLD))
	b.add_theme_stylebox_override("focus", _make_style(bg_h, COL_TEAL))

func _make_style(bg_c: Color, bd_c: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = bd_c
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb
