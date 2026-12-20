extends Control

# HUD Sentuh Multitouch & Overlay FPS — Operasi Daulat (Fasa 3A)
# Membaca semua tetapan pemain dari SaveManager: saiz/ketelusan butang sentuh,
# susun atur kidal, gaya/saiz/warna crosshair, hit marker & nombor kerosakan.

signal restart_requested
signal toggle_time_requested
signal return_menu_requested
signal cycle_weather_requested
signal toggle_gate_requested(gate_id: String)
signal checkpoint_requested
signal interact_requested
signal next_mission_requested

var _player: CharacterBody3D = null
var _is_paused: bool = false
var _is_desktop: bool = false

# Status visual overlay
var _spread_px: float = 10.0
var _hit_timer: float = 0.0
var _hit_is_head: bool = false
var _hit_is_kill: bool = false
var _nvg_active: bool = false
var _flashlight_active: bool = false
var _ads_active: bool = false
var _is_night: bool = false
var _kills_count: int = 0
var _sandbox_mode: bool = false
var _world_sandbox_mode: bool = false
var _weather_label: String = ""
var _gate_a_open: bool = false
var _gate_b_open: bool = false
var _mission_mode: bool = false
var _obj_text: String = ""
var _obj_progress: float = 0.0
var _enemies_left: int = 0
var _stealth_intact: bool = true
var _radio_sender: String = ""
var _radio_text: String = ""
var _laser_warning: bool = false
var _damage_flash_alpha: float = 0.0
var _prev_hp: float = 100.0
var _interact_visible: bool = false
var _interact_label: String = ""
var _interact_progress: float = 0.0
var _result_backdrop: ColorRect
var _result_title: Label
var _result_body: Label
var _result_primary_btn: Button
var _result_secondary_btn: Button
var _result_menu_btn: Button
var _result_is_victory: bool = false
var _has_next_mission: bool = false
var _scope_active: bool = false
var _flash_blind_alpha: float = 0.0
var _throw_kind: String = "grenade"
var _throw_count: int = 3
var _att_summary: String = "STD"
var _throw_finger_idx: int = -1
var _dmg_popups: Array[Dictionary] = []

# Keadaan sentuhan multitouch
var _joy_finger_idx: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 72.0
var _joy_knob: Vector2 = Vector2.ZERO

var _look_finger_idx: int = -1
var _look_last_pos: Vector2 = Vector2.ZERO
var _has_look_last_pos: bool = false
var _fire_finger_idx: int = -1
var _ads_finger_idx: int = -1
var _sprint_finger_idx: int = -1
var _other_btn_fingers: Dictionary = {}

# Kawasan kawalan (disimpan dalam Rect2 supaya senang semak multitouch & kidal)
var _rect_joy_zone: Rect2 = Rect2()
var _rect_fire: Rect2 = Rect2()
var _rect_ads: Rect2 = Rect2()
var _rect_reload: Rect2 = Rect2()
var _rect_jump: Rect2 = Rect2()
var _rect_crouch: Rect2 = Rect2()
var _rect_sprint: Rect2 = Rect2()
var _rect_switch: Rect2 = Rect2()
var _rect_flash: Rect2 = Rect2()
var _rect_nvg: Rect2 = Rect2()
var _rect_time: Rect2 = Rect2()
var _rect_pause: Rect2 = Rect2()
var _rect_throw: Rect2 = Rect2()
var _rect_throw_cycle: Rect2 = Rect2()
var _rect_sb_weapon: Rect2 = Rect2()
var _rect_sb_att: Rect2 = Rect2()
var _rect_wb_weather: Rect2 = Rect2()
var _rect_wb_gate_a: Rect2 = Rect2()
var _rect_wb_gate_b: Rect2 = Rect2()
var _rect_interact: Rect2 = Rect2()

var _ammo_text: String = "30 / 180"
var _weapon_text: String = "AR-16 Daulat"
var _reloading_flag: bool = false
var _hp_val: float = 100.0
var _hp_max: float = 100.0
var _armor_val: float = 50.0
var _armor_max: float = 50.0

# Widget Pause Menu
var _pause_backdrop: ColorRect
var _pause_title: Label
var _pause_sub: Label
var _btn_resume: Button
var _btn_restart: Button
var _btn_time: Button
var _btn_menu: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_desktop = (OS.get_name() != "Android" and OS.get_name() != "iOS")
	resized.connect(_recompute_layout)
	SaveManager.settings_changed.connect(_recompute_layout)
	_build_pause_menu()
	_build_result_overlay()
	_recompute_layout()

func _exit_tree() -> void:
	if SaveManager.settings_changed.is_connected(_recompute_layout):
		SaveManager.settings_changed.disconnect(_recompute_layout)

func bind_player(p_node: CharacterBody3D) -> void:
	_player = p_node
	_player.connect("ammo_changed", _on_ammo_changed)
	_player.connect("vitals_changed", _on_vitals_changed)
	_player.connect("hit_occurred", _on_hit_occurred)
	_player.connect("crosshair_spread_changed", _on_spread_changed)
	_player.connect("ads_changed", _on_ads_changed)
	_player.connect("flashlight_changed", _on_flashlight_changed)
	_player.connect("nvg_changed", _on_nvg_changed)
	_player.connect("throwable_changed", _on_throwable_changed)
	_player.connect("optic_scope_changed", _on_optic_scope_changed)
	_player.connect("flash_blind_triggered", _on_flash_blind_triggered)
	_player.connect("weapon_info_changed", _on_weapon_info_changed)
	_player.connect("pause_requested", _on_pause_pressed)

func set_night_state(night_flag: bool) -> void:
	_is_night = night_flag
	if _btn_time != null:
		_btn_time.text = Localization.t("hud_btn_day") if _is_night else Localization.t("hud_btn_night")
	queue_redraw()

func set_sandbox_mode(enabled: bool) -> void:
	_sandbox_mode = enabled
	_recompute_layout()

func set_world_sandbox_mode(enabled: bool) -> void:
	_world_sandbox_mode = enabled
	_recompute_layout()

func set_world_status(w_label: String, ga_open: bool, gb_open: bool) -> void:
	_weather_label = w_label
	_gate_a_open = ga_open
	_gate_b_open = gb_open
	queue_redraw()

func set_mission_mode(enabled: bool) -> void:
	_mission_mode = enabled
	_recompute_layout()

func set_objective_status(obj_text: String, progress_01: float, enemies_left: int, stealth_intact: bool) -> void:
	_obj_text = obj_text
	_obj_progress = clampf(progress_01, 0.0, 1.0)
	_enemies_left = maxi(0, enemies_left)
	_stealth_intact = stealth_intact
	queue_redraw()

func show_radio_message(sender: String, msg: String) -> void:
	_radio_sender = sender
	_radio_text = msg
	queue_redraw()

func clear_radio_message() -> void:
	_radio_sender = ""
	_radio_text = ""
	queue_redraw()

func set_laser_warning(active: bool) -> void:
	_laser_warning = active
	queue_redraw()

func set_interact_prompt(visible_flag: bool, label_txt: String, progress_01: float) -> void:
	_interact_visible = visible_flag
	_interact_label = label_txt
	_interact_progress = clampf(progress_01, 0.0, 1.0)
	queue_redraw()

func set_has_next_mission(flag: bool) -> void:
	_has_next_mission = flag

func show_result_overlay(is_victory: bool, summary: Dictionary) -> void:
	_result_is_victory = is_victory
	_is_paused = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_all_touches()
	if is_victory:
		_result_title.text = Localization.t("res_victory_title")
		_result_title.add_theme_color_override("font_color", Color(0.94, 0.75, 0.30, 1.0))
		var st_lbl: String = Localization.t("badge_stealth") if bool(summary.get("stealth_intact", false)) else Localization.t("badge_alarm")
		_result_body.text = Localization.t("res_victory_body") % [
			int(summary.get("kills", 0)),
			int(summary.get("headshots", 0)),
			int(summary.get("elapsed_sec", 0)),
			st_lbl,
			int(summary.get("credits", 0)),
			int(summary.get("xp", 0))
		]
		if _has_next_mission:
			_result_primary_btn.text = Localization.t("res_btn_next")
			_result_secondary_btn.text = Localization.t("res_btn_replay")
			_result_secondary_btn.visible = true
		else:
			_result_primary_btn.text = Localization.t("res_btn_replay")
			_result_secondary_btn.visible = false
	else:
		_result_title.text = Localization.t("res_failed_title")
		_result_title.add_theme_color_override("font_color", Color(0.96, 0.32, 0.28, 1.0))
		_result_body.text = Localization.t("res_failed_body")
		_result_primary_btn.text = Localization.t("res_btn_checkpoint")
		_result_secondary_btn.text = Localization.t("res_btn_replay")
		_result_secondary_btn.visible = true
	_result_menu_btn.text = Localization.t("pause_main_menu")
	_result_backdrop.visible = true

func show_last_stand_over(stats: Dictionary) -> void:
	_result_is_victory = false
	_is_paused = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_all_touches()
	_result_title.text = Localization.t("ls_over_title")
	_result_title.add_theme_color_override("font_color", Color(0.94, 0.75, 0.30, 1.0))
	var rec_tag: String = Localization.t("ls_new_record") if bool(stats.get("is_record", false)) else ""
	_result_body.text = Localization.t("ls_over_body") % [
		int(stats.get("wave", 1)),
		int(stats.get("best_wave", 0)),
		rec_tag,
		int(stats.get("kills", 0)),
		int(stats.get("headshots", 0)),
		int(stats.get("credits", 0)),
		int(stats.get("xp", 0))
	]
	_result_primary_btn.text = Localization.t("ls_btn_retry")
	_result_secondary_btn.visible = false
	_result_menu_btn.text = Localization.t("pause_main_menu")
	_result_backdrop.visible = true

func hide_result_overlay() -> void:
	_result_backdrop.visible = false
	_is_paused = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func reset_score() -> void:
	_kills_count = 0
	_dmg_popups.clear()

func _recompute_layout() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return
	var sc: float = clampf(SaveManager.get_setting_float("touch_btn_scale", 1.0), 0.7, 1.45)
	var left_hand: bool = SaveManager.get_setting_bool("left_handed_hud", false)
	var pad: float = 24.0

	# Saiz asas butang sentuh
	var fire_sz: float = 104.0 * sc
	var act_sz: float = 64.0 * sc
	var sm_w: float = 96.0 * sc
	var sm_h: float = 44.0 * sc
	_joy_radius = 74.0 * sc

	var joy_zone_half: float = _joy_radius * 1.85
	if not left_hand:
		_joy_center = Vector2(pad + _joy_radius + 30.0, h - pad - _joy_radius - 20.0)
		var jz_x_end: float = minf(w * 0.38, _joy_center.x + joy_zone_half)
		var jz_y_start: float = maxf(h * 0.34, _joy_center.y - joy_zone_half)
		_rect_joy_zone = Rect2(0.0, jz_y_start, jz_x_end, maxf(1.0, h - jz_y_start))
		_rect_sprint = Rect2(_joy_center.x - 42.0 * sc, _joy_center.y - _joy_radius - 68.0 * sc, 84.0 * sc, 44.0 * sc)

		var rx: float = w - pad - fire_sz
		var ry: float = h - pad - fire_sz - 14.0
		_rect_fire = Rect2(rx, ry, fire_sz, fire_sz)
		_rect_ads = Rect2(rx - act_sz - 22.0, ry + 16.0, act_sz, act_sz)
		_rect_jump = Rect2(rx + (fire_sz - act_sz) * 0.5, ry - act_sz - 18.0, act_sz, act_sz)
		_rect_crouch = Rect2(rx - act_sz - 22.0, ry - act_sz - 4.0, act_sz, act_sz)
		_rect_reload = Rect2(rx - act_sz * 2.0 - 40.0, ry + 18.0, act_sz, act_sz)
		_rect_switch = Rect2(w - pad - 170.0 * sc, h - pad - fire_sz - act_sz - 98.0 * sc, 170.0 * sc, 46.0 * sc)
		_rect_throw = Rect2(_rect_reload.position.x, _rect_crouch.position.y, act_sz, act_sz)
		_rect_throw_cycle = Rect2(_rect_switch.position.x - 108.0 * sc - 10.0, _rect_switch.position.y, 108.0 * sc, 46.0 * sc)
	else:
		_joy_center = Vector2(w - pad - _joy_radius - 30.0, h - pad - _joy_radius - 20.0)
		var jz_x_start: float = maxf(w * 0.62, _joy_center.x - joy_zone_half)
		var jz_y_start: float = maxf(h * 0.34, _joy_center.y - joy_zone_half)
		_rect_joy_zone = Rect2(jz_x_start, jz_y_start, maxf(1.0, w - jz_x_start), maxf(1.0, h - jz_y_start))
		_rect_sprint = Rect2(_joy_center.x - 42.0 * sc, _joy_center.y - _joy_radius - 68.0 * sc, 84.0 * sc, 44.0 * sc)

		var lx: float = pad
		var ly: float = h - pad - fire_sz - 14.0
		_rect_fire = Rect2(lx, ly, fire_sz, fire_sz)
		_rect_ads = Rect2(lx + fire_sz + 22.0, ly + 16.0, act_sz, act_sz)
		_rect_jump = Rect2(lx + (fire_sz - act_sz) * 0.5, ly - act_sz - 18.0, act_sz, act_sz)
		_rect_crouch = Rect2(lx + fire_sz + 22.0, ly - act_sz - 4.0, act_sz, act_sz)
		_rect_reload = Rect2(lx + fire_sz + act_sz + 40.0, ly + 18.0, act_sz, act_sz)
		_rect_switch = Rect2(pad, h - pad - fire_sz - act_sz - 98.0 * sc, 170.0 * sc, 46.0 * sc)
		_rect_throw = Rect2(_rect_reload.position.x, _rect_crouch.position.y, act_sz, act_sz)
		_rect_throw_cycle = Rect2(_rect_switch.end.x + 10.0, _rect_switch.position.y, 108.0 * sc, 46.0 * sc)

	# Baris atas: Lampu, NVG, Siang/Malam & Pause
	_rect_pause = Rect2(w - pad - 56.0, 14.0, 56.0, 44.0)
	_rect_time = Rect2(_rect_pause.position.x - sm_w - 8.0, 14.0, sm_w, 44.0)
	_rect_nvg = Rect2(_rect_time.position.x - 66.0, 14.0, 58.0, 44.0)
	_rect_flash = Rect2(_rect_nvg.position.x - 66.0, 14.0, 58.0, 44.0)
	_rect_sb_weapon = Rect2(24.0, 56.0, 118.0, 34.0)
	_rect_sb_att = Rect2(150.0, 56.0, 128.0, 34.0)
	_rect_wb_weather = Rect2(24.0, 96.0, 118.0, 34.0)
	_rect_wb_gate_a = Rect2(150.0, 96.0, 92.0, 34.0)
	_rect_wb_gate_b = Rect2(250.0, 96.0, 92.0, 34.0)
	_rect_interact = Rect2(w * 0.5 - 92.0, h - 186.0, 184.0, 50.0)
	queue_redraw()

func _reset_all_touches() -> void:
	_joy_finger_idx = -1
	_look_finger_idx = -1
	_has_look_last_pos = false
	_look_last_pos = Vector2.ZERO
	_fire_finger_idx = -1
	_ads_finger_idx = -1
	_sprint_finger_idx = -1
	_throw_finger_idx = -1
	_other_btn_fingers.clear()
	_joy_knob = Vector2.ZERO
	if _player != null:
		_player.call("set_touch_move", Vector2.ZERO)
		_player.call("set_fire_touch", false)
		_player.call("set_ads_touch", false)
		_player.call("set_sprint_touch", false)

func _input(event: InputEvent) -> void:
	if _is_paused or _player == null:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		_handle_touch_event(st.index, st.position, st.pressed, st.canceled)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_handle_drag_event(sd.index, sd.position, sd.relative)

func _handle_touch_event(idx: int, pos: Vector2, pressed: bool, canceled: bool = false) -> void:
	if pressed and not canceled:
		_other_btn_fingers.erase(idx)
		if _rect_pause.has_point(pos):
			_other_btn_fingers[idx] = true
			_on_pause_pressed()
			return
		if _rect_flash.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("toggle_flashlight")
			return
		if _rect_nvg.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("toggle_nvg")
			return
		if _rect_time.has_point(pos):
			_other_btn_fingers[idx] = true
			toggle_time_requested.emit()
			return
		if _sandbox_mode and _rect_sb_weapon.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("cycle_sandbox_weapon")
			return
		if _sandbox_mode and _rect_sb_att.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("cycle_sandbox_attachments")
			return
		if _world_sandbox_mode and _rect_wb_weather.has_point(pos):
			_other_btn_fingers[idx] = true
			cycle_weather_requested.emit()
			return
		if _world_sandbox_mode and _rect_wb_gate_a.has_point(pos):
			_other_btn_fingers[idx] = true
			toggle_gate_requested.emit("gate_a")
			return
		if _interact_visible and _rect_interact.has_point(pos):
			_other_btn_fingers[idx] = true
			interact_requested.emit()
			return
		if _world_sandbox_mode and _rect_wb_gate_b.has_point(pos):
			_other_btn_fingers[idx] = true
			toggle_gate_requested.emit("gate_b")
			return
		if _rect_throw_cycle.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("cycle_throwable")
			return
		if _rect_throw.has_point(pos):
			if _throw_finger_idx == -1:
				_throw_finger_idx = idx
				_player.call("throw_tactical")
			return
		if _rect_switch.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("switch_weapon", -1)
			return
		if _rect_reload.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("trigger_reload")
			return
		if _rect_jump.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("trigger_jump")
			return
		if _rect_crouch.has_point(pos):
			_other_btn_fingers[idx] = true
			_player.call("toggle_crouch")
			return
		if _rect_sprint.has_point(pos):
			if _sprint_finger_idx == -1:
				_sprint_finger_idx = idx
				_player.call("set_sprint_touch", true)
			return
		if _rect_ads.has_point(pos):
			if _ads_finger_idx == -1:
				_ads_finger_idx = idx
				_player.call("set_ads_touch", true)
			return
		if _rect_fire.has_point(pos):
			if _fire_finger_idx == -1:
				_fire_finger_idx = idx
				_player.call("set_fire_touch", true)
			return
		if _rect_joy_zone.has_point(pos):
			if _joy_finger_idx == -1:
				_joy_finger_idx = idx
				_update_joystick(pos)
			return
		# Re-anchor look jika indeks lama sama (elak tersangkut akibat release tercicir)
		if _look_finger_idx == -1 or _look_finger_idx == idx:
			_look_finger_idx = idx
			_look_last_pos = pos
			_has_look_last_pos = true
	else:
		_other_btn_fingers.erase(idx)
		if idx == _joy_finger_idx:
			_joy_finger_idx = -1
			_joy_knob = Vector2.ZERO
			_player.call("set_touch_move", Vector2.ZERO)
		if idx == _fire_finger_idx:
			_fire_finger_idx = -1
			_player.call("set_fire_touch", false)
		if idx == _ads_finger_idx:
			_ads_finger_idx = -1
			_player.call("set_ads_touch", false)
		if idx == _throw_finger_idx:
			_throw_finger_idx = -1
		if idx == _sprint_finger_idx:
			_sprint_finger_idx = -1
			_player.call("set_sprint_touch", false)
		if idx == _look_finger_idx:
			_look_finger_idx = -1
			_has_look_last_pos = false

func _handle_drag_event(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == _joy_finger_idx:
		_update_joystick(pos)
		return
	# Asingkan butang TEMBAK & semua butang aksi supaya hanya kawasan look memusing kamera
	if idx == _fire_finger_idx or idx == _ads_finger_idx or idx == _sprint_finger_idx or idx == _throw_finger_idx or _other_btn_fingers.has(idx):
		return
	# Ambil alih otomatik jika drag tiba di kawasan bebas tetapi tekan awal tercicir
	if _look_finger_idx == -1:
		_look_finger_idx = idx
		_look_last_pos = pos
		_has_look_last_pos = true
		if rel.length_squared() > 0.0:
			_player.call("add_look_delta", rel)
		return
	if idx == _look_finger_idx:
		var look_delta: Vector2 = rel
		if look_delta.length_squared() <= 0.0001 and _has_look_last_pos:
			look_delta = pos - _look_last_pos
		_look_last_pos = pos
		_has_look_last_pos = true
		if look_delta.length_squared() > 0.0:
			_player.call("add_look_delta", look_delta)

func _update_joystick(pos: Vector2) -> void:
	var diff: Vector2 = pos - _joy_center
	var clamped: Vector2 = diff.limit_length(_joy_radius)
	_joy_knob = clamped
	var move_vec: Vector2 = Vector2(clamped.x / maxf(1.0, _joy_radius), -clamped.y / maxf(1.0, _joy_radius))
	_player.call("set_touch_move", move_vec)

func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer = maxf(0.0, _hit_timer - delta)
	if _damage_flash_alpha > 0.0:
		_damage_flash_alpha = maxf(0.0, _damage_flash_alpha - delta * 1.85)
	if _flash_blind_alpha > 0.0:
		_flash_blind_alpha = maxf(0.0, _flash_blind_alpha - delta * 0.42)
	for i: int in range(_dmg_popups.size() - 1, -1, -1):
		var pop: Dictionary = _dmg_popups[i]
		var ttl: float = float(pop["ttl"]) - delta
		if ttl <= 0.0:
			_dmg_popups.remove_at(i)
		else:
			pop["ttl"] = ttl
			pop["world_pos"] = (pop["world_pos"] as Vector3) + Vector3(0.0, delta * 0.9, 0.0)
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	# Overlay NVG hijau taktikal
	if _nvg_active:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.42, 0.16, 0.22), true)
		var sy: float = 0.0
		while sy < h:
			draw_line(Vector2(0.0, sy), Vector2(w, sy), Color(0.05, 0.22, 0.08, 0.18), 1.0)
			sy += 6.0

	var alpha: float = clampf(SaveManager.get_setting_float("touch_btn_opacity", 0.78), 0.28, 1.0)
	var font_obj: Font = ThemeDB.fallback_font

	# Kompas & maklumat atas
	_draw_top_bar(w, font_obj)

	# Scope 4x overlay apabila membidik dengan optic scope_4x
	var center: Vector2 = Vector2(w * 0.5, h * 0.5)
	if _scope_active:
		_draw_scope_overlay(w, h, center)
	else:
		_draw_crosshair(center)
	if _hit_timer > 0.0 and SaveManager.get_setting_bool("hit_marker_enabled", true):
		_draw_hit_marker(center)

	# Nombor kerosakan terapung
	if SaveManager.get_setting_bool("damage_numbers", true) and _player != null:
		var cam: Camera3D = _player.call("get_camera") as Camera3D
		if cam != null:
			for pop: Dictionary in _dmg_popups:
				var wp: Vector3 = pop["world_pos"] as Vector3
				if cam.is_position_behind(wp):
					continue
				var sp: Vector2 = cam.unproject_position(wp)
				var a: float = clampf(float(pop["ttl"]) / 0.65, 0.0, 1.0)
				var pcol: Color = Color(1.0, 0.85, 0.25, a) if bool(pop["is_head"]) else Color(0.95, 0.96, 0.95, a)
				if bool(pop["is_kill"]):
					pcol = Color(1.0, 0.35, 0.30, a)
				_draw_centered_text(font_obj, sp.x, sp.y, str(pop["text"]), 18, pcol)

	if _is_paused:
		return

	# Joystick maya
	draw_circle(_joy_center, _joy_radius, Color(0.08, 0.12, 0.11, 0.38 * alpha))
	draw_arc(_joy_center, _joy_radius, 0.0, TAU, 40, Color(0.45, 0.65, 0.58, 0.65 * alpha), 2.0, true)
	draw_circle(_joy_center + _joy_knob, _joy_radius * 0.40, Color(0.94, 0.75, 0.30, 0.72 * alpha))

	# Butang sentuh taktikal
	_draw_circle_btn(_rect_fire, Localization.t("hud_btn_fire"), Color(0.84, 0.28, 0.24, 0.72 * alpha), _fire_finger_idx != -1, font_obj, 16)
	_draw_circle_btn(_rect_ads, Localization.t("hud_btn_ads"), Color(0.18, 0.28, 0.25, 0.65 * alpha), _ads_active, font_obj, 13)
	_draw_circle_btn(_rect_jump, Localization.t("hud_btn_jump"), Color(0.16, 0.25, 0.22, 0.62 * alpha), false, font_obj, 12)
	_draw_circle_btn(_rect_crouch, Localization.t("hud_btn_crouch"), Color(0.16, 0.25, 0.22, 0.62 * alpha), false, font_obj, 12)
	_draw_circle_btn(_rect_reload, Localization.t("hud_btn_reload"), Color(0.18, 0.26, 0.28, 0.65 * alpha), _reloading_flag, font_obj, 11)

	_draw_rect_btn(_rect_sprint, Localization.t("hud_btn_sprint"), Color(0.14, 0.22, 0.19, 0.62 * alpha), _sprint_finger_idx != -1, font_obj, 12)
	var sw_label: String = "%s\n%s" % [_weapon_text, Localization.t("hud_reloading") if _reloading_flag else _ammo_text]
	var throw_short: String = Localization.t("hud_throw_frag") if _throw_kind == "grenade" else (Localization.t("hud_throw_smoke") if _throw_kind == "smoke" else Localization.t("hud_throw_flash"))
	_draw_circle_btn(_rect_throw, "%s\n%d" % [Localization.t("hud_btn_throw"), _throw_count], Color(0.56, 0.34, 0.14, 0.72 * alpha), _throw_finger_idx != -1, font_obj, 11)
	_draw_rect_btn(_rect_throw_cycle, "%s (%d)" % [throw_short, _throw_count], Color(0.16, 0.22, 0.20, 0.72 * alpha), false, font_obj, 11)
	if _sandbox_mode:
		_draw_rect_btn(_rect_sb_weapon, Localization.t("hud_sb_weapon"), Color(0.16, 0.26, 0.22, 0.78 * alpha), false, font_obj, 11)
		_draw_rect_btn(_rect_sb_att, Localization.t("hud_sb_att"), Color(0.28, 0.24, 0.14, 0.78 * alpha), false, font_obj, 11)
		if _world_sandbox_mode:
			_draw_rect_btn(_rect_wb_weather, Localization.t("hud_wb_weather"), Color(0.14, 0.22, 0.30, 0.80 * alpha), false, font_obj, 11)
			_draw_rect_btn(_rect_wb_gate_a, Localization.t("hud_wb_gate_a"), Color(0.18, 0.30, 0.22, 0.80 * alpha) if _gate_a_open else Color(0.32, 0.16, 0.14, 0.80 * alpha), _gate_a_open, font_obj, 11)
			_draw_rect_btn(_rect_wb_gate_b, Localization.t("hud_wb_gate_b"), Color(0.18, 0.30, 0.22, 0.80 * alpha) if _gate_b_open else Color(0.32, 0.16, 0.14, 0.80 * alpha), _gate_b_open, font_obj, 11)
			var status_line: String = "%s  |  %s" % [_att_summary, _weather_label]
			draw_string(font_obj, Vector2(24.0, 148.0), status_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.94, 0.75, 0.30, 0.92))
		else:
			draw_string(font_obj, Vector2(24.0, 108.0), _att_summary, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.94, 0.75, 0.30, 0.90))
	_draw_rect_btn(_rect_switch, sw_label, Color(0.10, 0.16, 0.15, 0.72 * alpha), false, font_obj, 12)

	_draw_rect_btn(_rect_flash, Localization.t("hud_btn_flash"), Color(0.14, 0.22, 0.19, 0.70 * alpha), _flashlight_active, font_obj, 12)
	_draw_rect_btn(_rect_nvg, Localization.t("hud_btn_nvg"), Color(0.12, 0.24, 0.16, 0.70 * alpha), _nvg_active, font_obj, 12)
	var time_lbl: String = Localization.t("hud_btn_day") if _is_night else Localization.t("hud_btn_night")
	_draw_rect_btn(_rect_time, time_lbl, Color(0.14, 0.20, 0.24, 0.72 * alpha), _is_night, font_obj, 12)
	_draw_rect_btn(_rect_pause, "||", Color(0.22, 0.22, 0.20, 0.78 * alpha), false, font_obj, 16)

	if not _is_desktop:
		var hint_top: float = 152.0
		var hint_bottom: float = _rect_switch.position.y - 24.0
		if hint_bottom - hint_top >= 46.0:
			var left_hand_hud: bool = SaveManager.get_setting_bool("left_handed_hud", false)
			var aim_cx: float = w * 0.24 if left_hand_hud else w * 0.76
			var aim_cy: float = (hint_top + hint_bottom) * 0.5
			var aim_rect: Rect2 = Rect2(aim_cx - 64.0, aim_cy - 16.0, 128.0, 32.0)
			var aim_active: bool = (_look_finger_idx != -1)
			var aim_a: float = (0.58 if aim_active else 0.28) * alpha
			var aim_border: Color = Color(0.96, 0.78, 0.28, aim_a + 0.14) if aim_active else Color(0.55, 0.78, 0.68, aim_a)
			draw_rect(aim_rect, Color(0.06, 0.10, 0.09, aim_a * 0.55), true)
			draw_rect(aim_rect, aim_border, false, 1.2)
			var aim_lbl: String = "DRAG AIM" if Localization.get_language() == "en" else "SERET BIDIK"
			_draw_centered_text(font_obj, aim_cx, aim_cy + 4.0, aim_lbl, 11, Color(0.92, 0.96, 0.94, minf(0.88, aim_a + 0.28)))

	if _mission_mode:
		_draw_mission_overlays(w, h, font_obj, alpha)

	if _damage_flash_alpha > 0.01:
		var da: float = clampf(_damage_flash_alpha, 0.0, 0.52)
		draw_rect(Rect2(0.0, 0.0, w, 26.0), Color(0.92, 0.14, 0.12, da), true)
		draw_rect(Rect2(0.0, h - 26.0, w, 26.0), Color(0.92, 0.14, 0.12, da), true)
		draw_rect(Rect2(0.0, 0.0, 26.0, h), Color(0.92, 0.14, 0.12, da), true)
		draw_rect(Rect2(w - 26.0, 0.0, 26.0, h), Color(0.92, 0.14, 0.12, da), true)

	if _flash_blind_alpha > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 0.97, clampf(_flash_blind_alpha, 0.0, 0.92)), true)

	if _is_desktop:
		var pc_hint: String = "PC: WASD | LMB Fire | RMB ADS | R Reload | G Throw | X Cycle | B Weapon | V Attach | Y Weather | O/P Gates | F Light | N NVG" if _world_sandbox_mode else "PC: WASD | LMB Fire | RMB ADS | R Reload | G Throw | X Cycle | B Weapon | V Attach | F Light | N NVG | T Time"
		_draw_centered_text(font_obj, w * 0.5, h - 10.0, pc_hint, 12, Color(0.82, 0.88, 0.85, 0.70))

func _draw_centered_text(font_obj: Font, center_x: float, baseline_y: float, txt: String, fsz: int, col: Color) -> void:
	var tw: float = font_obj.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	draw_string(font_obj, Vector2(center_x - tw * 0.5, baseline_y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

func _draw_mission_overlays(w: float, h: float, font_obj: Font, alpha: float) -> void:
	# Kad Objektif kiri atas bawah HP/Armor
	var ox: float = 24.0
	var oy: float = 54.0
	var ow: float = 278.0
	draw_rect(Rect2(ox, oy, ow, 58.0), Color(0.05, 0.08, 0.08, 0.78), true)
	draw_rect(Rect2(ox, oy, ow, 58.0), Color(0.94, 0.75, 0.30, 0.85), false, 1.5)
	var st_tag: String = Localization.t("badge_stealth") if _stealth_intact else Localization.t("badge_alarm")
	var st_col: Color = Color(0.32, 0.92, 0.56, 1.0) if _stealth_intact else Color(0.98, 0.32, 0.28, 1.0)
	draw_string(font_obj, Vector2(ox + 10.0, oy + 17.0), "%s  |  %s: %d" % [st_tag, Localization.t("hud_enemies_left"), _enemies_left], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, st_col)
	draw_string(font_obj, Vector2(ox + 10.0, oy + 36.0), _obj_text.substr(0, 38), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.96, 0.95, 0.96))
	draw_rect(Rect2(ox + 10.0, oy + 44.0, ow - 20.0, 7.0), Color(0.14, 0.19, 0.18, 0.95), true)
	draw_rect(Rect2(ox + 10.0, oy + 44.0, (ow - 20.0) * clampf(_obj_progress, 0.0, 1.0), 7.0), Color(0.94, 0.75, 0.30, 0.95), true)

	# Banner Radio tengah atas bawah kompas
	if not _radio_text.is_empty():
		var rw: float = minf(520.0, w - 120.0)
		var rx: float = (w - rw) * 0.5
		var ry: float = 52.0
		draw_rect(Rect2(rx, ry, rw, 52.0), Color(0.05, 0.09, 0.09, 0.84), true)
		draw_rect(Rect2(rx, ry, 5.0, 52.0), Color(0.24, 0.82, 0.66, 0.95), true)
		draw_string(font_obj, Vector2(rx + 14.0, ry + 18.0), "[RADIO] " + _radio_sender, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.24, 0.88, 0.68, 1.0))
		draw_string(font_obj, Vector2(rx + 14.0, ry + 38.0), _radio_text.substr(0, 68), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.96, 0.95, 0.96))

	# Amaran Sniper Laser merah!
	if _laser_warning:
		var lw: float = 160.0
		var lx: float = (w - lw) * 0.5
		var ly: float = h * 0.5 + 48.0
		draw_rect(Rect2(lx, ly, lw, 26.0), Color(0.62, 0.08, 0.08, 0.88), true)
		_draw_centered_text(font_obj, w * 0.5, ly + 18.0, Localization.t("hud_laser_warn"), 13, Color(1.0, 0.94, 0.82, 1.0))

	# Butang Interaksi Konteks (Sabotaj C4 / Intel / Ekstrak)
	if _interact_visible:
		_draw_rect_btn(_rect_interact, _interact_label, Color(0.18, 0.44, 0.30, 0.90 * alpha), true, font_obj, 13)
		draw_rect(Rect2(_rect_interact.position.x + 8.0, _rect_interact.end.y - 8.0, (_rect_interact.size.x - 16.0) * _interact_progress, 5.0), Color(0.94, 0.75, 0.30, 1.0), true)

func _build_result_overlay() -> void:
	_result_backdrop = ColorRect.new()
	_result_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_backdrop.color = Color(0.0, 0.0, 0.0, 0.78)
	_result_backdrop.visible = false
	add_child(_result_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(490, 310)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.11, 0.98)
	sb.border_color = Color(0.94, 0.75, 0.30, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", 26)
	m.add_theme_constant_override("margin_right", 26)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(m)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 26)
	vb.add_child(_result_title)

	_result_body = Label.new()
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_body.add_theme_font_size_override("font_size", 15)
	_result_body.add_theme_color_override("font_color", Color(0.92, 0.95, 0.93, 1.0))
	vb.add_child(_result_body)

	_result_primary_btn = _make_pause_btn("", true)
	_result_primary_btn.pressed.connect(_on_result_primary)
	vb.add_child(_result_primary_btn)

	_result_secondary_btn = _make_pause_btn("", false)
	_result_secondary_btn.pressed.connect(_on_result_secondary)
	vb.add_child(_result_secondary_btn)

	_result_menu_btn = _make_pause_btn("", false)
	_result_menu_btn.pressed.connect(_on_menu_pressed)
	vb.add_child(_result_menu_btn)

func _on_result_primary() -> void:
	AudioManager.play_ui_click()
	if _result_is_victory:
		if _has_next_mission:
			next_mission_requested.emit()
		else:
			restart_requested.emit()
	else:
		checkpoint_requested.emit()

func _on_result_secondary() -> void:
	AudioManager.play_ui_click()
	restart_requested.emit()

func _draw_top_bar(w: float, font_obj: Font) -> void:
	# Panel HP & Armor kiri atas
	var bar_x: float = 24.0
	var bar_y: float = 16.0
	var bar_w: float = 178.0
	draw_rect(Rect2(bar_x, bar_y, bar_w, 16.0), Color(0.06, 0.09, 0.09, 0.75), true)
	draw_rect(Rect2(bar_x, bar_y, bar_w * clampf(_hp_val / maxf(1.0, _hp_max), 0.0, 1.0), 16.0), Color(0.28, 0.86, 0.48, 0.90), true)
	draw_string(font_obj, Vector2(bar_x + 6.0, bar_y + 13.0), "HP %d" % int(_hp_val), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.05, 0.08, 0.07, 1.0))

	draw_rect(Rect2(bar_x, bar_y + 20.0, bar_w, 10.0), Color(0.06, 0.09, 0.09, 0.75), true)
	draw_rect(Rect2(bar_x, bar_y + 20.0, bar_w * clampf(_armor_val / maxf(1.0, _armor_max), 0.0, 1.0), 10.0), Color(0.28, 0.68, 0.92, 0.90), true)

	# Kompas & kiraan sasaran tengah atas
	var yaw_deg: float = 0.0
	if _player != null:
		yaw_deg = float(_player.call("get_yaw_degrees"))
	var compass_txt: String = "%03d°  %s  |  %s: %d" % [int(yaw_deg), _deg_to_cardinal(yaw_deg), Localization.t("hud_hits_label"), _kills_count]
	var cw: float = 250.0
	var cx: float = (w - cw) * 0.5
	draw_rect(Rect2(cx, 14.0, cw, 30.0), Color(0.05, 0.08, 0.08, 0.72), true)
	draw_rect(Rect2(cx, 14.0, cw, 30.0), Color(0.32, 0.48, 0.42, 0.75), false, 1.5)
	_draw_centered_text(font_obj, cx + cw * 0.5, 34.0, compass_txt, 13, Color(0.94, 0.75, 0.30, 1.0))

func _deg_to_cardinal(deg: float) -> String:
	var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx: int = int(round(deg / 45.0)) % 8
	return dirs[idx]

func _draw_crosshair(c: Vector2) -> void:
	var style_id: int = SaveManager.get_setting_int("crosshair_style", 0)
	var sz: float = SaveManager.get_setting_float("crosshair_size", 1.0)
	var col_id: int = SaveManager.get_setting_int("crosshair_color", 1)
	var col: Color = Color(0.95, 0.95, 0.95, 0.92)
	if col_id == 1:
		col = Color(0.28, 0.95, 0.55, 0.92)
	elif col_id == 2:
		col = Color(0.98, 0.78, 0.25, 0.92)
	elif col_id == 3:
		col = Color(0.96, 0.30, 0.30, 0.92)

	var gap: float = maxf(4.0, _spread_px * (0.45 if _ads_active else 0.75)) * sz
	var ln: float = 9.0 * sz
	if style_id == 1:
		draw_circle(c, 3.0 * sz, col)
	elif style_id == 2:
		draw_line(c + Vector2(-gap - 2.0, -ln), c + Vector2(-gap - 2.0, ln), col, 2.0)
		draw_line(c + Vector2(gap + 2.0, -ln), c + Vector2(gap + 2.0, ln), col, 2.0)
		draw_circle(c, 2.0, col)
	else:
		draw_line(c + Vector2(-gap - ln, 0.0), c + Vector2(-gap, 0.0), col, 2.0)
		draw_line(c + Vector2(gap, 0.0), c + Vector2(gap + ln, 0.0), col, 2.0)
		draw_line(c + Vector2(0.0, -gap - ln), c + Vector2(0.0, -gap), col, 2.0)
		draw_line(c + Vector2(0.0, gap), c + Vector2(0.0, gap + ln), col, 2.0)

func _draw_scope_overlay(w: float, h: float, c: Vector2) -> void:
	var r: float = minf(w, h) * 0.43
	var mask_col: Color = Color(0.02, 0.03, 0.03, 0.96)
	# Empat blok tepi vignette ringkas di sekeliling bulatan skop
	draw_rect(Rect2(0.0, 0.0, maxf(0.0, c.x - r), h), mask_col, true)
	draw_rect(Rect2(c.x + r, 0.0, maxf(0.0, w - (c.x + r)), h), mask_col, true)
	draw_rect(Rect2(c.x - r, 0.0, r * 2.0, maxf(0.0, c.y - r)), mask_col, true)
	draw_rect(Rect2(c.x - r, c.y + r, r * 2.0, maxf(0.0, h - (c.y + r))), mask_col, true)
	draw_arc(c, r, 0.0, TAU, 64, Color(0.05, 0.07, 0.07, 1.0), 16.0, true)
	draw_arc(c, r - 6.0, 0.0, TAU, 64, Color(0.32, 0.56, 0.46, 0.55), 1.5, true)
	# Garis mil-dot taktikal
	var line_col: Color = Color(0.10, 0.14, 0.12, 0.92)
	draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), line_col, 1.6)
	draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), line_col, 1.6)
	for m: int in [-3, -2, -1, 1, 2, 3]:
		var off: float = float(m) * (r * 0.18)
		draw_line(Vector2(c.x + off, c.y - 6.0), Vector2(c.x + off, c.y + 6.0), line_col, 1.5)
		draw_line(Vector2(c.x - 6.0, c.y + off), Vector2(c.x + 6.0, c.y + off), line_col, 1.5)
	draw_circle(c, 3.0, Color(0.98, 0.24, 0.22, 0.95))

func _draw_hit_marker(c: Vector2) -> void:
	var a: float = clampf(_hit_timer / 0.16, 0.0, 1.0)
	var col: Color = Color(0.96, 0.96, 0.96, a)
	if _hit_is_kill:
		col = Color(0.96, 0.26, 0.24, a)
	elif _hit_is_head:
		col = Color(0.98, 0.78, 0.22, a)
	var r1: float = 6.0
	var r2: float = 15.0 if (_hit_is_head or _hit_is_kill) else 12.0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			draw_line(c + Vector2(sx * r1, sy * r1), c + Vector2(sx * r2, sy * r2), col, 2.4)

func _draw_circle_btn(rect: Rect2, label_txt: String, bg_col: Color, active: bool, font_obj: Font, fsz: int) -> void:
	var ctr: Vector2 = rect.position + rect.size * 0.5
	var rad: float = minf(rect.size.x, rect.size.y) * 0.5
	var border: Color = Color(0.96, 0.78, 0.28, 0.95) if active else Color(0.45, 0.62, 0.56, 0.75)
	var fill: Color = bg_col.lightened(0.22) if active else bg_col
	draw_circle(ctr, rad, fill)
	draw_arc(ctr, rad, 0.0, TAU, 32, border, 2.2, true)
	var lines: PackedStringArray = label_txt.split("\n")
	if lines.size() == 1:
		_draw_centered_text(font_obj, ctr.x, ctr.y + float(fsz) * 0.35, lines[0], fsz, Color(0.95, 0.97, 0.96, 0.95))
	else:
		var ys: float = ctr.y - float(lines.size() - 1) * float(fsz) * 0.55 + float(fsz) * 0.3
		for i: int in range(lines.size()):
			_draw_centered_text(font_obj, ctr.x, ys + float(i) * (float(fsz) + 3.0), lines[i], fsz, Color(0.95, 0.97, 0.96, 0.95))

func _draw_rect_btn(rect: Rect2, label_txt: String, bg_col: Color, active: bool, font_obj: Font, fsz: int) -> void:
	var border: Color = Color(0.96, 0.78, 0.28, 0.95) if active else Color(0.40, 0.56, 0.50, 0.72)
	var fill: Color = bg_col.lightened(0.20) if active else bg_col
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 1.8)
	var lines: PackedStringArray = label_txt.split("\n")
	if lines.size() == 1:
		_draw_centered_text(font_obj, rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5 + float(fsz) * 0.35, lines[0], fsz, Color(0.95, 0.97, 0.96, 0.95))
	else:
		var y_start: float = rect.position.y + rect.size.y * 0.5 - float(lines.size() - 1) * float(fsz) * 0.55 + float(fsz) * 0.3
		for i: int in range(lines.size()):
			_draw_centered_text(font_obj, rect.position.x + rect.size.x * 0.5, y_start + float(i) * (float(fsz) + 3.0), lines[i], fsz, Color(0.95, 0.97, 0.96, 0.95))

func _build_pause_menu() -> void:
	_pause_backdrop = ColorRect.new()
	_pause_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	_pause_backdrop.visible = false
	add_child(_pause_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 320)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.11, 0.98)
	sb.border_color = Color(0.94, 0.75, 0.30, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(m)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	_pause_title = Label.new()
	_pause_title.text = Localization.t("pause_title")
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 24)
	_pause_title.add_theme_color_override("font_color", Color(0.94, 0.75, 0.30, 1.0))
	vb.add_child(_pause_title)

	_pause_sub = Label.new()
	_pause_sub.text = Localization.t("pause_sandbox_note")
	_pause_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_sub.add_theme_font_size_override("font_size", 13)
	_pause_sub.add_theme_color_override("font_color", Color(0.68, 0.75, 0.72, 1.0))
	vb.add_child(_pause_sub)

	_btn_resume = _make_pause_btn(Localization.t("pause_resume"), true)
	_btn_resume.pressed.connect(_on_resume_pressed)
	vb.add_child(_btn_resume)

	_btn_time = _make_pause_btn(Localization.t("hud_btn_night"), false)
	_btn_time.pressed.connect(func() -> void: toggle_time_requested.emit())
	vb.add_child(_btn_time)

	_btn_restart = _make_pause_btn(Localization.t("pause_restart"), false)
	_btn_restart.pressed.connect(_on_restart_pressed)
	vb.add_child(_btn_restart)

	_btn_menu = _make_pause_btn(Localization.t("pause_main_menu"), false)
	_btn_menu.pressed.connect(_on_menu_pressed)
	vb.add_child(_btn_menu)

func _make_pause_btn(txt: String, is_primary: bool) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 16)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.76, 0.56, 0.18, 1.0) if is_primary else Color(0.14, 0.22, 0.19, 0.96)
	sb.border_color = Color(0.94, 0.75, 0.30, 1.0) if is_primary else Color(0.28, 0.42, 0.36, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_color_override("font_color", Color(0.06, 0.08, 0.07, 1.0) if is_primary else Color(0.92, 0.95, 0.93, 1.0))
	return b

func _on_pause_pressed() -> void:
	AudioManager.play_ui_click()
	_is_paused = not _is_paused
	_pause_backdrop.visible = _is_paused
	if _is_paused:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_reset_all_touches()
	else:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _player != null:
		_player.call("set_paused", _is_paused)

func _on_resume_pressed() -> void:
	if _is_paused:
		_on_pause_pressed()

func _on_restart_pressed() -> void:
	AudioManager.play_ui_click()
	if _is_paused:
		_on_pause_pressed()
	restart_requested.emit()

func _on_menu_pressed() -> void:
	AudioManager.play_ui_click()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	return_menu_requested.emit()

func _on_ammo_changed(wname: String, mag: int, reserve: int, _max_mag: int, is_reloading: bool) -> void:
	_weapon_text = wname
	_ammo_text = "%d / %d" % [mag, reserve]
	_reloading_flag = is_reloading

func _on_vitals_changed(hp: float, mx_hp: float, armor: float, mx_armor: float) -> void:
	if hp < _prev_hp - 0.5:
		_damage_flash_alpha = minf(0.52, _damage_flash_alpha + 0.36)
	_prev_hp = hp
	_hp_val = hp
	_hp_max = mx_hp
	_armor_val = armor
	_armor_max = mx_armor

func _on_hit_occurred(is_headshot: bool, is_kill: bool, damage_val: float, world_pos: Vector3) -> void:
	_hit_timer = 0.16
	_hit_is_head = is_headshot
	_hit_is_kill = is_kill
	if is_kill:
		_kills_count += 1
	_dmg_popups.append({
		"text": "%d%s" % [int(round(damage_val)), "!" if is_headshot else ""],
		"world_pos": world_pos + Vector3(0.0, 0.25, 0.0),
		"ttl": 0.65,
		"is_head": is_headshot,
		"is_kill": is_kill
	})

func _on_spread_changed(sp: float) -> void:
	_spread_px = sp

func _on_ads_changed(active: bool) -> void:
	_ads_active = active

func _on_flashlight_changed(active: bool) -> void:
	_flashlight_active = active

func _on_nvg_changed(active: bool) -> void:
	_nvg_active = active

func _on_throwable_changed(kind: String, count: int) -> void:
	_throw_kind = kind
	_throw_count = count

func _on_optic_scope_changed(is_scoped: bool, _optic_id: String) -> void:
	_scope_active = is_scoped

func _on_flash_blind_triggered(intensity: float) -> void:
	_flash_blind_alpha = maxf(_flash_blind_alpha, intensity)

func _on_weapon_info_changed(_weapon_id: String, summary: String) -> void:
	_att_summary = summary

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_pause_pressed()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_reset_all_touches()
