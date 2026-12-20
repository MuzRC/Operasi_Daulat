extends Control

# Skrin Armory 3D & Kedai Naik Taraf Senjata — Operasi Daulat (Fasa 5)
# Menampilkan model senjata low-poly berlapis (ProceduralWeaponBuilder tanpa tangan)
# di atas pedestal 3D berpusing (SubViewport terasing), lengkap dengan:
#   - Pilihan 6 senjata (Buka Kunci dengan Kredit / Pasang Primer-Sekunder)
#   - 5 Naik Taraf Statistik (Tier 0 -> 5)
#   - 4 Slot Aksesori langsung (Optic, Muzzle, Underbarrel, Magazine)
#   - Butang UJI TEMBAK (dengar bunyi sebenar senjata + suppressor & flash muncung)

const COL_BG: Color = Color(0.05, 0.08, 0.07, 1.0)
const COL_PANEL: Color = Color(0.08, 0.12, 0.11, 0.94)
const COL_ROW: Color = Color(0.11, 0.16, 0.14, 0.88)
const COL_BORDER: Color = Color(0.24, 0.36, 0.31, 0.85)
const COL_GOLD: Color = Color(0.94, 0.75, 0.30, 1.0)
const COL_TEAL: Color = Color(0.23, 0.66, 0.54, 1.0)
const COL_TEXT: Color = Color(0.92, 0.95, 0.93, 1.0)
const COL_DIM: Color = Color(0.62, 0.70, 0.67, 1.0)
const COL_LOCK: Color = Color(0.84, 0.34, 0.30, 1.0)

var _weapon_builder: RefCounted
var _selected_weapon_id: String = "ar_daulat"
var _active_right_tab: int = 0  # 0 = Upgrades, 1 = Attachments
var _auto_rotate: bool = true
var _dragging_3d: bool = false
var _orbit_yaw: float = -0.65
var _orbit_pitch: float = 0.18
var _kick_z: float = 0.0
var _flash_timer: float = 0.0
var _toast_timer: float = 0.0

# 3D Showcase Nodes
var _vp_container: SubViewportContainer
var _viewport_3d: SubViewport
var _turntable: Node3D
var _weapon_mount: Node3D
var _showcase_flash: OmniLight3D
var _showcase_flash_mesh: MeshInstance3D

# UI Nodes
var _credits_lbl: Label
var _weapon_list_vbox: VBoxContainer
var _selected_name_lbl: Label
var _selected_meta_lbl: Label
var _primary_action_btn: Button
var _tab_upg_btn: Button
var _tab_att_btn: Button
var _btn_spin: Button
var _right_content_vbox: VBoxContainer
var _status_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weapon_builder = (load("res://scripts/fps/ProceduralWeaponBuilder.gd") as GDScript).new() as RefCounted
	_selected_weapon_id = SaveManager.get_equipped_primary()
	if WeaponDatabase.get_weapon_by_id(_selected_weapon_id).is_empty():
		_selected_weapon_id = "ar_daulat"
	_build_layout()
	_refresh_all()
	AudioManager.start_menu_ambient()

func _process(delta: float) -> void:
	if _turntable != null:
		if _auto_rotate and not _dragging_3d:
			_orbit_yaw += delta * 0.42
		_turntable.rotation.y = _orbit_yaw
		_turntable.rotation.x = _orbit_pitch
	if _weapon_mount != null:
		_kick_z = lerpf(_kick_z, 0.0, minf(1.0, delta * 14.0))
		_weapon_mount.position.x = _kick_z
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			if _showcase_flash != null:
				_showcase_flash.visible = false
			if _showcase_flash_mesh != null:
				_showcase_flash_mesh.visible = false
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _status_lbl != null:
			_status_lbl.text = Localization.t("arm_drag_hint")
			_status_lbl.add_theme_color_override("font_color", COL_DIM)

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
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root_vb.add_child(header)

	var btn_back: Button = _make_btn("<- " + Localization.t("btn_back"), false, false)
	btn_back.custom_minimum_size = Vector2(130, 44)
	btn_back.pressed.connect(_on_back_pressed)
	header.add_child(btn_back)

	var title_lbl: Label = Label.new()
	title_lbl.text = Localization.t("arm_title")
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", COL_GOLD)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title_lbl)

	_credits_lbl = Label.new()
	_credits_lbl.add_theme_font_size_override("font_size", 16)
	_credits_lbl.add_theme_color_override("font_color", COL_TEAL)
	_credits_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_credits_lbl)

	# BODY 3 LAJUR (Senarai Senjata | Paparan 3D | Upgrade & Aksesori)
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(body_hb)

	# LAJUR KIRI: Senarai 6 senjata
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(228, 0)
	left_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER))
	body_hb.add_child(left_panel)

	var lm: MarginContainer = _make_margin(left_panel, 10, 10)
	var lscroll: ScrollContainer = ScrollContainer.new()
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lm.add_child(lscroll)

	_weapon_list_vbox = VBoxContainer.new()
	_weapon_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapon_list_vbox.add_theme_constant_override("separation", 8)
	lscroll.add_child(_weapon_list_vbox)

	# LAJUR TENGAH: Pedestal 3D Berpusing + Tindakan
	var mid_vb: VBoxContainer = VBoxContainer.new()
	mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_vb.size_flags_stretch_ratio = 1.25
	mid_vb.add_theme_constant_override("separation", 8)
	body_hb.add_child(mid_vb)

	var vp_panel: PanelContainer = PanelContainer.new()
	vp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_panel.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.05, 0.05, 1.0), COL_GOLD))
	mid_vb.add_child(vp_panel)

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vp_container.gui_input.connect(_on_3d_gui_input)
	vp_panel.add_child(_vp_container)

	_setup_3d_viewport()

	var info_row: HBoxContainer = HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 10)
	mid_vb.add_child(info_row)

	var name_vb: VBoxContainer = VBoxContainer.new()
	name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(name_vb)

	_selected_name_lbl = Label.new()
	_selected_name_lbl.add_theme_font_size_override("font_size", 20)
	_selected_name_lbl.add_theme_color_override("font_color", COL_GOLD)
	name_vb.add_child(_selected_name_lbl)

	_selected_meta_lbl = Label.new()
	_selected_meta_lbl.add_theme_font_size_override("font_size", 13)
	_selected_meta_lbl.add_theme_color_override("font_color", COL_DIM)
	name_vb.add_child(_selected_meta_lbl)

	_btn_spin = _make_btn(Localization.t("arm_btn_spin"), _auto_rotate, false)
	_btn_spin.custom_minimum_size = Vector2(96, 42)
	_btn_spin.add_theme_font_size_override("font_size", 12)
	_btn_spin.pressed.connect(_on_toggle_spin)
	info_row.add_child(_btn_spin)

	var btn_test: Button = _make_btn(Localization.t("arm_btn_test_fire"), false, false)
	btn_test.custom_minimum_size = Vector2(118, 42)
	btn_test.add_theme_font_size_override("font_size", 12)
	btn_test.pressed.connect(_on_test_fire)
	info_row.add_child(btn_test)

	_primary_action_btn = _make_btn("", true, false)
	_primary_action_btn.custom_minimum_size = Vector2(0, 46)
	_primary_action_btn.pressed.connect(_on_primary_action)
	mid_vb.add_child(_primary_action_btn)

	# LAJUR KANAN: Tab Naik Taraf & Aksesori
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER))
	body_hb.add_child(right_panel)

	var rm: MarginContainer = _make_margin(right_panel, 12, 12)
	var r_vb: VBoxContainer = VBoxContainer.new()
	r_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_theme_constant_override("separation", 10)
	rm.add_child(r_vb)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	r_vb.add_child(tab_row)

	_tab_upg_btn = _make_btn(Localization.t("arm_tab_upgrades"), true, false)
	_tab_upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_upg_btn.custom_minimum_size = Vector2(0, 40)
	_tab_upg_btn.add_theme_font_size_override("font_size", 14)
	_tab_upg_btn.pressed.connect(_on_select_tab.bind(0))
	tab_row.add_child(_tab_upg_btn)

	_tab_att_btn = _make_btn(Localization.t("arm_tab_attachments"), false, false)
	_tab_att_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_att_btn.custom_minimum_size = Vector2(0, 40)
	_tab_att_btn.add_theme_font_size_override("font_size", 14)
	_tab_att_btn.pressed.connect(_on_select_tab.bind(1))
	tab_row.add_child(_tab_att_btn)

	var rscroll: ScrollContainer = ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r_vb.add_child(rscroll)

	_right_content_vbox = VBoxContainer.new()
	_right_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_content_vbox.add_theme_constant_override("separation", 8)
	rscroll.add_child(_right_content_vbox)

	# FOOTER
	_status_lbl = Label.new()
	_status_lbl.text = Localization.t("arm_drag_hint")
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", COL_DIM)
	root_vb.add_child(_status_lbl)

func _setup_3d_viewport() -> void:
	_viewport_3d = SubViewport.new()
	_viewport_3d.own_world_3d = true
	_viewport_3d.msaa_3d = Viewport.MSAA_DISABLED
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport_3d)

	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.08, 0.08, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.65, 0.62, 1.0)
	env.ambient_light_energy = 0.72
	env_node.environment = env
	_viewport_3d.add_child(env_node)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 38.0
	_viewport_3d.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 0.24, 1.44), Vector3(0.0, 0.02, 0.0), Vector3.UP)

	# Pencahayaan studio 3 titik
	var key_lt: DirectionalLight3D = DirectionalLight3D.new()
	key_lt.rotation_degrees = Vector3(-35.0, -32.0, 0.0)
	key_lt.light_color = Color(1.0, 0.96, 0.88, 1.0)
	key_lt.light_energy = 1.45
	_viewport_3d.add_child(key_lt)

	var rim_lt: OmniLight3D = OmniLight3D.new()
	rim_lt.light_color = Color(0.32, 0.88, 0.72, 1.0)
	rim_lt.light_energy = 2.6
	rim_lt.omni_range = 6.0
	rim_lt.position = Vector3(-1.4, 0.9, -1.2)
	_viewport_3d.add_child(rim_lt)

	# Pedestal pameran bulat
	var ped: MeshInstance3D = MeshInstance3D.new()
	var pcm: CylinderMesh = CylinderMesh.new()
	pcm.top_radius = 0.62
	pcm.bottom_radius = 0.70
	pcm.height = 0.08
	pcm.radial_segments = 28
	ped.mesh = pcm
	var pm: StandardMaterial3D = StandardMaterial3D.new()
	pm.albedo_color = Color(0.11, 0.15, 0.15, 1.0)
	pm.roughness = 0.45
	pm.metallic = 0.65
	ped.material_override = pm
	ped.position = Vector3(0.0, -0.34, 0.0)
	_viewport_3d.add_child(ped)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var rtor: TorusMesh = TorusMesh.new()
	rtor.inner_radius = 0.60
	rtor.outer_radius = 0.63
	rtor.rings = 28
	ring.mesh = rtor
	var rm: StandardMaterial3D = StandardMaterial3D.new()
	rm.albedo_color = COL_GOLD
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.position = Vector3(0.0, -0.295, 0.0)
	_viewport_3d.add_child(ring)

	_turntable = Node3D.new()
	_viewport_3d.add_child(_turntable)

	_weapon_mount = Node3D.new()
	_weapon_mount.position = Vector3(0.0, 0.02, 0.0)
	_turntable.add_child(_weapon_mount)

	_showcase_flash = OmniLight3D.new()
	_showcase_flash.light_color = Color(1.0, 0.80, 0.35, 1.0)
	_showcase_flash.light_energy = 4.2
	_showcase_flash.omni_range = 3.0
	_showcase_flash.visible = false
	_weapon_mount.add_child(_showcase_flash)

	_showcase_flash_mesh = MeshInstance3D.new()
	var fbm: BoxMesh = BoxMesh.new()
	fbm.size = Vector3(0.11, 0.11, 0.18)
	var fm: StandardMaterial3D = StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.86, 0.36, 1.0)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_showcase_flash_mesh.mesh = fbm
	_showcase_flash_mesh.material_override = fm
	_showcase_flash_mesh.visible = false
	_weapon_mount.add_child(_showcase_flash_mesh)

func _on_3d_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device != InputEvent.DEVICE_ID_EMULATION and mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_3d = mb.pressed
	elif event is InputEventMouseMotion and _dragging_3d:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.device != InputEvent.DEVICE_ID_EMULATION:
			_orbit_yaw += mm.relative.x * 0.012
			_orbit_pitch = clampf(_orbit_pitch + mm.relative.y * 0.008, -0.45, 0.55)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		_dragging_3d = st.pressed
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_orbit_yaw += sd.relative.x * 0.012
		_orbit_pitch = clampf(_orbit_pitch + sd.relative.y * 0.008, -0.45, 0.55)

func _refresh_all() -> void:
	_credits_lbl.text = Localization.t("arm_balance_fmt") % [SaveManager.get_credits(), SaveManager.get_xp()]
	_rebuild_weapon_list()
	_rebuild_showcase_model()
	_refresh_weapon_header()
	_rebuild_right_panel()

func _rebuild_weapon_list() -> void:
	for c: Node in _weapon_list_vbox.get_children():
		c.queue_free()
	var is_en: bool = (Localization.get_language() == "en")
	var eq_p: String = SaveManager.get_equipped_primary()
	var eq_s: String = SaveManager.get_equipped_secondary()

	for w: Dictionary in WeaponDatabase.get_all_weapons():
		var wid: String = str(w.get("id", ""))
		var wname: String = str(w.get("name_en" if is_en else "name_ms", wid))
		var unlocked: bool = SaveManager.is_weapon_unlocked(wid)
		var is_eq: bool = (wid == eq_p or wid == eq_s)
		var badge: String = ""
		if is_eq:
			badge = " [%s]" % Localization.t("arm_badge_eq")
		elif not unlocked:
			badge = " (%d CR)" % int(w.get("cost", 0))
		var btn: Button = _make_btn(wname + badge, wid == _selected_weapon_id, not unlocked and wid != _selected_weapon_id)
		btn.custom_minimum_size = Vector2(0, 50)
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_on_weapon_selected.bind(wid))
		_weapon_list_vbox.add_child(btn)

func _rebuild_showcase_model() -> void:
	for c: Node in _weapon_mount.get_children():
		if c != _showcase_flash and c != _showcase_flash_mesh:
			c.queue_free()
	var att: Dictionary = SaveManager.get_weapon_attachments(_selected_weapon_id)
	var built: Dictionary = _weapon_builder.call("build_weapon", _selected_weapon_id, att, false) as Dictionary
	var w_root: Node3D = built["root"] as Node3D
	var cat_v: String = str(built.get("category", "assault_rifle"))
	var sc_v: float = 1.65 if cat_v == "sidearm" else (0.76 if cat_v == "dmr" else (1.18 if cat_v == "smg" else 0.96))
	w_root.scale = Vector3.ONE * sc_v
	w_root.rotation.y = PI * 0.5
	# Pusatkan sedikit ke kanan supaya hujung laras & stok seimbang di tengah pedestal
	var cx_off: float = -0.18 * sc_v if cat_v == "dmr" else (-0.08 * sc_v if cat_v != "sidearm" else 0.0)
	w_root.position = Vector3(-cx_off, 0.0, 0.0)
	_weapon_mount.add_child(w_root)
	var mz: Vector3 = built.get("muzzle_offset", Vector3(0.0, 0.02, -0.55)) as Vector3
	var rot_mz: Vector3 = Vector3(mz.z * sc_v - cx_off, mz.y * sc_v, -mz.x * sc_v)
	if _showcase_flash != null:
		_showcase_flash.position = rot_mz
	if _showcase_flash_mesh != null:
		_showcase_flash_mesh.position = rot_mz

func _refresh_weapon_header() -> void:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(_selected_weapon_id)
	var is_en: bool = (Localization.get_language() == "en")
	_selected_name_lbl.text = str(def.get("name_en" if is_en else "name_ms", _selected_weapon_id))
	var cat: String = str(def.get("category", "assault_rifle"))
	var unlocked: bool = SaveManager.is_weapon_unlocked(_selected_weapon_id)
	var slot_txt: String = Localization.t("arm_slot_secondary") if cat == "sidearm" else Localization.t("arm_slot_primary")
	_selected_meta_lbl.text = "%s  |  %s" % [cat.to_upper().replace("_", " "), slot_txt]

	var eq_p: String = SaveManager.get_equipped_primary()
	var eq_s: String = SaveManager.get_equipped_secondary()
	var is_eq: bool = (_selected_weapon_id == eq_p or _selected_weapon_id == eq_s)
	if not unlocked:
		var cost: int = int(def.get("cost", 0))
		_primary_action_btn.text = Localization.t("arm_btn_unlock_fmt") % cost
		_style_btn(_primary_action_btn, true, false)
	elif is_eq:
		_primary_action_btn.text = Localization.t("arm_btn_equipped")
		_style_btn(_primary_action_btn, false, false)
	else:
		_primary_action_btn.text = Localization.t("arm_btn_equip")
		_style_btn(_primary_action_btn, true, false)

func _rebuild_right_panel() -> void:
	for c: Node in _right_content_vbox.get_children():
		c.queue_free()
	_style_btn(_tab_upg_btn, _active_right_tab == 0, false)
	_style_btn(_tab_att_btn, _active_right_tab == 1, false)

	if _active_right_tab == 0:
		_build_upgrades_tab()
	else:
		_build_attachments_tab()

func _build_upgrades_tab() -> void:
	var up_map: Dictionary = SaveManager.get_weapon_upgrades(_selected_weapon_id)
	var eff: Dictionary = WeaponDatabase.compute_effective_stats(_selected_weapon_id, up_map)
	var unlocked: bool = SaveManager.is_weapon_unlocked(_selected_weapon_id)

	for stat_key: String in WeaponDatabase.UPGRADE_STATS:
		var cur_tier: int = int(up_map.get(stat_key, 0))
		var next_up: Dictionary = up_map.duplicate(true)
		next_up[stat_key] = mini(5, cur_tier + 1)
		var nxt_eff: Dictionary = WeaponDatabase.compute_effective_stats(_selected_weapon_id, next_up)
		var cost: int = WeaponDatabase.get_upgrade_cost(_selected_weapon_id, stat_key, cur_tier)

		var row_p: PanelContainer = PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_style(COL_ROW, COL_BORDER))
		_right_content_vbox.add_child(row_p)

		var rm: MarginContainer = _make_margin(row_p, 10, 8)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		rm.add_child(hb)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_vb)

		var lbl_s: Label = Label.new()
		lbl_s.text = "%s  (T%d/5)" % [Localization.t("stat_" + stat_key), cur_tier]
		lbl_s.add_theme_font_size_override("font_size", 14)
		lbl_s.add_theme_color_override("font_color", COL_TEXT)
		info_vb.add_child(lbl_s)

		var val_txt: String = _format_stat_compare(stat_key, eff, nxt_eff, cur_tier >= 5)
		var lbl_v: Label = Label.new()
		lbl_v.text = val_txt
		lbl_v.add_theme_font_size_override("font_size", 12)
		lbl_v.add_theme_color_override("font_color", COL_TEAL if cur_tier >= 5 else COL_DIM)
		info_vb.add_child(lbl_v)

		var btn_u: Button = _make_btn(
			Localization.t("arm_max") if cur_tier >= 5 else ("%d CR" % cost),
			unlocked and cur_tier < 5,
			false
		)
		btn_u.custom_minimum_size = Vector2(96, 40)
		btn_u.add_theme_font_size_override("font_size", 13)
		btn_u.disabled = (not unlocked or cur_tier >= 5)
		btn_u.pressed.connect(_on_buy_upgrade.bind(stat_key, cur_tier, cost))
		hb.add_child(btn_u)

func _build_attachments_tab() -> void:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(_selected_weapon_id)
	var cat: String = str(def.get("category", "assault_rifle"))
	var equipped_att: Dictionary = SaveManager.get_weapon_attachments(_selected_weapon_id)
	var clean_att: Dictionary = _weapon_builder.call("sanitize_attachments", cat, equipped_att) as Dictionary
	var w_unlocked: bool = SaveManager.is_weapon_unlocked(_selected_weapon_id)

	for slot_name: String in WeaponDatabase.ATTACHMENT_SLOTS:
		var hdr: Label = Label.new()
		hdr.text = Localization.t("slot_" + slot_name)
		hdr.add_theme_font_size_override("font_size", 14)
		hdr.add_theme_color_override("font_color", COL_GOLD)
		_right_content_vbox.add_child(hdr)

		var allowed: Array[String] = _weapon_builder.call("get_allowed_attachments", cat, slot_name) as Array[String]
		var cur_eq: String = str(clean_att.get(slot_name, ""))
		for att_id: String in allowed:
			var row_p: PanelContainer = PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", _make_style(COL_ROW, COL_GOLD if att_id == cur_eq else COL_BORDER))
			_right_content_vbox.add_child(row_p)

			var rm: MarginContainer = _make_margin(row_p, 10, 6)
			var hb: HBoxContainer = HBoxContainer.new()
			rm.add_child(hb)

			var lbl_a: Label = Label.new()
			lbl_a.text = Localization.t("att_" + att_id)
			lbl_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_a.add_theme_font_size_override("font_size", 13)
			lbl_a.add_theme_color_override("font_color", COL_TEXT)
			hb.add_child(lbl_a)

			var owned: bool = SaveManager.is_attachment_unlocked(_selected_weapon_id, slot_name, att_id)
			var cost: int = WeaponDatabase.get_attachment_cost(slot_name, att_id)
			var txt: String = Localization.t("arm_btn_equipped") if (owned and att_id == cur_eq) else (Localization.t("arm_btn_equip") if owned else ("%d CR" % cost))
			var btn_a: Button = _make_btn(txt, (w_unlocked and att_id != cur_eq), false)
			btn_a.custom_minimum_size = Vector2(104, 34)
			btn_a.add_theme_font_size_override("font_size", 12)
			btn_a.disabled = (not w_unlocked or (owned and att_id == cur_eq))
			btn_a.pressed.connect(_on_attachment_pressed.bind(slot_name, att_id, owned, cost))
			hb.add_child(btn_a)

func _format_stat_compare(stat_key: String, cur: Dictionary, nxt: Dictionary, is_max: bool) -> String:
	if stat_key == "damage":
		return "%.0f" % float(cur["damage"]) if is_max else "%.0f -> %.0f" % [float(cur["damage"]), float(nxt["damage"])]
	elif stat_key == "fire_rate":
		return "%.1f/s" % float(cur["fire_rate"]) if is_max else "%.1f -> %.1f/s" % [float(cur["fire_rate"]), float(nxt["fire_rate"])]
	elif stat_key == "mag_size":
		return "%d" % int(cur["mag_size"]) if is_max else "%d -> %d" % [int(cur["mag_size"]), int(nxt["mag_size"])]
	elif stat_key == "recoil_control":
		return "%.2f" % float(cur["recoil"]) if is_max else "%.2f -> %.2f" % [float(cur["recoil"]), float(nxt["recoil"])]
	return "%.2fs" % float(cur["reload_time"]) if is_max else "%.2f -> %.2fs" % [float(cur["reload_time"]), float(nxt["reload_time"])]

func _on_weapon_selected(wid: String) -> void:
	AudioManager.play_ui_click()
	_selected_weapon_id = wid
	_refresh_all()

func _on_select_tab(idx: int) -> void:
	AudioManager.play_ui_click()
	_active_right_tab = idx
	_rebuild_right_panel()

func _on_toggle_spin() -> void:
	AudioManager.play_ui_click()
	_auto_rotate = not _auto_rotate
	if _btn_spin != null:
		_style_btn(_btn_spin, _auto_rotate, false)

func _on_test_fire() -> void:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(_selected_weapon_id)
	var cat: String = str(def.get("category", "assault_rifle"))
	var att: Dictionary = SaveManager.get_weapon_attachments(_selected_weapon_id)
	var suppressed: bool = (str(att.get("muzzle", "none")) == "suppressor")
	AudioManager.play_weapon_shot(cat, suppressed, -2.0)
	AudioManager.trigger_haptic(14 if suppressed else 22)
	_kick_z = 0.08
	_flash_timer = 0.06
	if not suppressed:
		if _showcase_flash != null:
			_showcase_flash.visible = true
		if _showcase_flash_mesh != null:
			_showcase_flash_mesh.visible = true

func _on_primary_action() -> void:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(_selected_weapon_id)
	var unlocked: bool = SaveManager.is_weapon_unlocked(_selected_weapon_id)
	if not unlocked:
		var cost: int = int(def.get("cost", 0))
		if SaveManager.get_credits() < cost:
			AudioManager.play_ui_error()
			_flash_status(Localization.t("arm_no_credits"), COL_LOCK)
			return
		SaveManager.add_credits(-cost)
		SaveManager.unlock_weapon(_selected_weapon_id)
		AudioManager.play_purchase()
		_flash_status(Localization.t("arm_unlocked_ok"), COL_TEAL)
		_refresh_all()
		return

	var is_sec: bool = (str(def.get("category", "assault_rifle")) == "sidearm")
	SaveManager.set_equipped_weapon(_selected_weapon_id, is_sec)
	AudioManager.play_ui_confirm()
	_flash_status(Localization.t("arm_equipped_ok"), COL_TEAL)
	_refresh_all()

func _on_buy_upgrade(stat_key: String, cur_tier: int, cost: int) -> void:
	if not SaveManager.is_weapon_unlocked(_selected_weapon_id) or cur_tier >= 5:
		return
	if SaveManager.get_credits() < cost:
		AudioManager.play_ui_error()
		_flash_status(Localization.t("arm_no_credits"), COL_LOCK)
		return
	SaveManager.add_credits(-cost)
	SaveManager.set_weapon_upgrade_tier(_selected_weapon_id, stat_key, cur_tier + 1)
	AudioManager.play_purchase()
	_flash_status(Localization.t("arm_upgraded_ok"), COL_TEAL)
	_refresh_all()

func _on_attachment_pressed(slot_name: String, att_id: String, owned: bool, cost: int) -> void:
	if not SaveManager.is_weapon_unlocked(_selected_weapon_id):
		return
	if not owned:
		if SaveManager.get_credits() < cost:
			AudioManager.play_ui_error()
			_flash_status(Localization.t("arm_no_credits"), COL_LOCK)
			return
		SaveManager.add_credits(-cost)
		SaveManager.unlock_attachment(_selected_weapon_id, slot_name, att_id)
		AudioManager.play_purchase()
		_flash_status(Localization.t("arm_att_bought"), COL_TEAL)
	else:
		AudioManager.play_ui_confirm()
	SaveManager.set_weapon_attachment(_selected_weapon_id, slot_name, att_id)
	_refresh_all()

func _flash_status(msg: String, col: Color) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", col)
	_toast_timer = 2.6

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
		bg_n = Color(0.16, 0.13, 0.13, 0.85)
		bd = COL_LOCK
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
