extends Node

# Autoload Pengurus Simpanan & Tetapan Penuh — Operasi Daulat (Fasa 1B)
# Menyimpan tetapan pemain, progres kempen/armory, & memaparkan meter FPS global.

signal settings_changed
signal progress_changed

const SAVE_PATH: String = "user://operasi_daulat_save.json"
const SAVE_TMP_PATH: String = "user://operasi_daulat_save.tmp"
const SCHEMA_VERSION: int = 1

var _settings: Dictionary = {}
var _progress: Dictionary = {}
var _fps_layer: CanvasLayer
var _fps_label: Label
var _fps_timer: float = 0.0

func _ready() -> void:
	_settings = _default_settings()
	_progress = _default_progress()
	load_all()
	if GameConfig.get_mounted_patch_version() > get_installed_patch_version():
		_progress["installed_patch_version"] = GameConfig.get_mounted_patch_version()
	_setup_fps_overlay()
	apply_runtime_settings()

func _process(delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_timer += delta
		if _fps_timer >= 0.25:
			_fps_timer = 0.0
			_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _default_settings() -> Dictionary:
	return {
		# Kawalan
		"sens_x": 1.0,
		"sens_y": 1.0,
		"ads_sens_mult": 0.65,
		"invert_y": false,
		"touch_btn_scale": 1.0,
		"touch_btn_opacity": 0.78,
		"auto_aim_level": 1,
		"auto_fire": false,
		"gyro_aim": false,
		"gyro_sens": 1.0,
		"ads_mode": 0,
		"sprint_mode": 0,
		"left_handed_hud": false,
		# Grafik
		"graphics_quality": 1,
		"fps_limit": 60,
		"shadows_enabled": true,
		"fov": 75.0,
		"render_scale": 0.90,
		"particles_enabled": true,
		# Audio & Haptics
		"vol_master": 0.85,
		"vol_sfx": 0.90,
		"vol_music": 0.60,
		"vol_radio": 0.85,
		"haptics_enabled": true,
		# Paparan & Permainan
		"language": "ms",
		"show_fps": false,
		"crosshair_style": 0,
		"crosshair_size": 1.0,
		"crosshair_color": 1,
		"hit_marker_enabled": true,
		"damage_numbers": true,
		"auto_install_update": true
	}

func _default_progress() -> Dictionary:
	return {
		"credits": 500,
		"xp": 0,
		"unlocked_weapons": ["pistol_m9", "ar_daulat"],
		"equipped_primary": "ar_daulat",
		"equipped_secondary": "pistol_m9",
		"weapon_upgrades": {},
		"weapon_attachments": {},
		"unlocked_attachments": {},
		"completed_missions": {},
		"highest_unlocked_zone": 1,
		"installed_patch_version": 0,
		"last_stand_best_wave": 0
	}

func _setup_fps_overlay() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 100
	add_child(_fps_layer)

	var pad: MarginContainer = MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_top", 10)
	_fps_layer.add_child(pad)

	var bg: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.05, 0.72)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	bg.add_theme_stylebox_override("panel", sb)
	pad.add_child(bg)

	_fps_label = Label.new()
	_fps_label.text = "FPS: --"
	_fps_label.add_theme_font_size_override("font_size", 14)
	_fps_label.add_theme_color_override("font_color", Color(0.94, 0.75, 0.30, 1.0))
	_fps_label.visible = false
	bg.add_child(_fps_label)
	_fps_layer.visible = false

func get_setting(key: String, default_val: Variant = null) -> Variant:
	if _settings.has(key):
		return _settings[key]
	var defs: Dictionary = _default_settings()
	if defs.has(key):
		return defs[key]
	return default_val

func get_setting_float(key: String, default_val: float = 0.0) -> float:
	return float(get_setting(key, default_val))

func get_setting_int(key: String, default_val: int = 0) -> int:
	return int(get_setting(key, default_val))

func get_setting_bool(key: String, default_val: bool = false) -> bool:
	return bool(get_setting(key, default_val))

func get_setting_string(key: String, default_val: String = "") -> String:
	return str(get_setting(key, default_val))

func set_setting(key: String, value: Variant, auto_save: bool = true) -> void:
	_settings[key] = value
	apply_runtime_settings()
	settings_changed.emit()
	if auto_save:
		save_all()

func get_all_settings() -> Dictionary:
	return _settings.duplicate(true)

func get_installed_patch_version() -> int:
	return int(_progress.get("installed_patch_version", 0))

func set_installed_patch_version(patch_ver: int) -> void:
	_progress["installed_patch_version"] = patch_ver
	save_all()
	progress_changed.emit()

func get_credits() -> int:
	return int(_progress.get("credits", 0))

func add_credits(amount: int) -> void:
	_progress["credits"] = maxi(0, get_credits() + amount)
	save_all()
	progress_changed.emit()

func get_progress_copy() -> Dictionary:
	return _progress.duplicate(true)

func apply_runtime_settings() -> void:
	var lang: String = get_setting_string("language", GameConfig.DEFAULT_LANGUAGE)
	Localization.set_language(lang)

	var fps_cap: int = get_setting_int("fps_limit", 60)
	if fps_cap != 30 and fps_cap != 45 and fps_cap != 60:
		fps_cap = 60
	Engine.max_fps = fps_cap

	var vp: Viewport = get_viewport()
	if vp != null:
		var rs: float = clampf(get_setting_float("render_scale", 0.90), 0.65, 1.0)
		vp.scaling_3d_scale = rs

	var show_fps_flag: bool = get_setting_bool("show_fps", false)
	if _fps_layer != null and _fps_label != null:
		_fps_layer.visible = show_fps_flag
		_fps_label.visible = show_fps_flag

	# Panggil AudioManager selepas wujud dalam SceneTree
	if get_node_or_null("/root/AudioManager") != null:
		AudioManager.apply_volumes()

func reset_settings_to_default() -> void:
	_settings = _default_settings()
	apply_runtime_settings()
	save_all()
	settings_changed.emit()

func reset_campaign_progress() -> void:
	var keep_patch: int = get_installed_patch_version()
	_progress = _default_progress()
	_progress["installed_patch_version"] = keep_patch
	save_all()
	progress_changed.emit()

func load_all() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw_text: String = f.get_as_text()
	f.close()
	if raw_text.strip_edges().is_empty():
		return

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return
	var root: Dictionary = parsed as Dictionary

	var loaded_settings: Variant = root.get("settings", {})
	if loaded_settings is Dictionary:
		var s_dict: Dictionary = loaded_settings as Dictionary
		var def_s: Dictionary = _default_settings()
		for k_var: Variant in def_s.keys():
			var k: String = str(k_var)
			if s_dict.has(k):
				_settings[k] = s_dict[k]
			else:
				_settings[k] = def_s[k]

	var loaded_prog: Variant = root.get("progress", {})
	if loaded_prog is Dictionary:
		var p_dict: Dictionary = loaded_prog as Dictionary
		var def_p: Dictionary = _default_progress()
		for k_var: Variant in def_p.keys():
			var k: String = str(k_var)
			if p_dict.has(k):
				_progress[k] = p_dict[k]
			else:
				_progress[k] = def_p[k]

func save_all() -> bool:
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"settings": _settings,
		"progress": _progress
	}
	var json_text: String = JSON.stringify(payload, "\t")
	var tmp_file: FileAccess = FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if tmp_file != null:
		tmp_file.store_string(json_text)
		tmp_file.flush()
		tmp_file.close()
		var abs_tmp: String = ProjectSettings.globalize_path(SAVE_TMP_PATH)
		var abs_dst: String = ProjectSettings.globalize_path(SAVE_PATH)
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(abs_dst)
		var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err == OK:
			return true

	# Sandaran tulis terus jika rename tidak dibenarkan
	var direct_file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if direct_file == null:
		return false
	direct_file.store_string(json_text)
	direct_file.flush()
	direct_file.close()
	return true

func save_active_patch_meta(patch_ver: int, user_pck_path: String) -> void:
	var meta: Dictionary = {
		"patch_version": patch_ver,
		"base_apk_code": GameConfig.get_local_version_code(),
		"path": user_pck_path
	}
	var f: FileAccess = FileAccess.open(GameConfig.ACTIVE_PATCH_META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta, "\t"))
		f.flush()
		f.close()
	_progress["installed_patch_version"] = patch_ver
	save_all()
	progress_changed.emit()

func clear_active_patch_meta() -> void:
	if FileAccess.file_exists(GameConfig.ACTIVE_PATCH_META_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameConfig.ACTIVE_PATCH_META_PATH))
	_progress["installed_patch_version"] = 0
	save_all()
	progress_changed.emit()

func get_xp() -> int:
	return int(_progress.get("xp", 0))

func add_xp(amount: int) -> void:
	_progress["xp"] = maxi(0, get_xp() + amount)
	save_all()
	progress_changed.emit()

func is_weapon_unlocked(weapon_id: String) -> bool:
	var arr_var: Variant = _progress.get("unlocked_weapons", [])
	if arr_var is Array:
		return (arr_var as Array).has(weapon_id)
	return false

func unlock_weapon(weapon_id: String) -> void:
	var arr: Array = []
	var cur_var: Variant = _progress.get("unlocked_weapons", [])
	if cur_var is Array:
		arr = (cur_var as Array).duplicate()
	if not arr.has(weapon_id):
		arr.append(weapon_id)
		_progress["unlocked_weapons"] = arr
		save_all()
		progress_changed.emit()

func get_equipped_primary() -> String:
	return str(_progress.get("equipped_primary", "ar_daulat"))

func get_equipped_secondary() -> String:
	return str(_progress.get("equipped_secondary", "pistol_m9"))

func set_equipped_weapon(weapon_id: String, is_secondary: bool) -> void:
	if is_secondary:
		_progress["equipped_secondary"] = weapon_id
	else:
		_progress["equipped_primary"] = weapon_id
	save_all()
	progress_changed.emit()

func get_weapon_upgrades(weapon_id: String) -> Dictionary:
	var all_var: Variant = _progress.get("weapon_upgrades", {})
	if all_var is Dictionary:
		var all_d: Dictionary = all_var as Dictionary
		var w_var: Variant = all_d.get(weapon_id, {})
		if w_var is Dictionary:
			return (w_var as Dictionary).duplicate(true)
	return {}

func get_weapon_upgrade_tier(weapon_id: String, stat_name: String) -> int:
	var up: Dictionary = get_weapon_upgrades(weapon_id)
	return int(up.get(stat_name, 0))

func set_weapon_upgrade_tier(weapon_id: String, stat_name: String, tier: int) -> void:
	var all_d: Dictionary = {}
	if _progress.get("weapon_upgrades", {}) is Dictionary:
		all_d = (_progress["weapon_upgrades"] as Dictionary).duplicate(true)
	var w_d: Dictionary = {}
	if all_d.get(weapon_id, {}) is Dictionary:
		w_d = (all_d[weapon_id] as Dictionary).duplicate(true)
	w_d[stat_name] = clampi(tier, 0, 5)
	all_d[weapon_id] = w_d
	_progress["weapon_upgrades"] = all_d
	save_all()
	progress_changed.emit()

func get_weapon_attachments(weapon_id: String) -> Dictionary:
	var all_var: Variant = _progress.get("weapon_attachments", {})
	if all_var is Dictionary:
		var all_d: Dictionary = all_var as Dictionary
		var w_var: Variant = all_d.get(weapon_id, {})
		if w_var is Dictionary:
			return (w_var as Dictionary).duplicate(true)
	return {}

func set_weapon_attachment(weapon_id: String, slot_name: String, att_id: String) -> void:
	var all_d: Dictionary = {}
	if _progress.get("weapon_attachments", {}) is Dictionary:
		all_d = (_progress["weapon_attachments"] as Dictionary).duplicate(true)
	var w_d: Dictionary = {}
	if all_d.get(weapon_id, {}) is Dictionary:
		w_d = (all_d[weapon_id] as Dictionary).duplicate(true)
	w_d[slot_name] = att_id
	all_d[weapon_id] = w_d
	_progress["weapon_attachments"] = all_d
	save_all()
	progress_changed.emit()

func is_attachment_unlocked(weapon_id: String, slot_name: String, att_id: String) -> bool:
	if att_id == "iron" or att_id == "none" or att_id == "standard":
		return true
	var key: String = "%s:%s:%s" % [weapon_id, slot_name, att_id]
	var all_var: Variant = _progress.get("unlocked_attachments", {})
	if all_var is Dictionary:
		return bool((all_var as Dictionary).get(key, false))
	return false

func unlock_attachment(weapon_id: String, slot_name: String, att_id: String) -> void:
	var all_d: Dictionary = {}
	if _progress.get("unlocked_attachments", {}) is Dictionary:
		all_d = (_progress["unlocked_attachments"] as Dictionary).duplicate(true)
	var key: String = "%s:%s:%s" % [weapon_id, slot_name, att_id]
	all_d[key] = true
	_progress["unlocked_attachments"] = all_d
	save_all()
	progress_changed.emit()

func is_mission_completed(mission_id: String) -> bool:
	var map_var: Variant = _progress.get("completed_missions", {})
	if map_var is Dictionary:
		return (map_var as Dictionary).has(mission_id)
	return false

func get_mission_record(mission_id: String) -> Dictionary:
	var map_var: Variant = _progress.get("completed_missions", {})
	if map_var is Dictionary:
		var rec_var: Variant = (map_var as Dictionary).get(mission_id, {})
		if rec_var is Dictionary:
			return (rec_var as Dictionary).duplicate(true)
	return {}

func mark_mission_completed(mission_id: String, summary: Dictionary) -> void:
	if mission_id.is_empty():
		return
	var all_m: Dictionary = {}
	if _progress.get("completed_missions", {}) is Dictionary:
		all_m = (_progress["completed_missions"] as Dictionary).duplicate(true)
	var prev: Dictionary = {}
	if all_m.get(mission_id, {}) is Dictionary:
		prev = all_m[mission_id] as Dictionary
	var kills: int = int(summary.get("kills", 0))
	var hs: int = int(summary.get("headshots", 0))
	var sec: int = int(summary.get("elapsed_sec", 0))
	var prev_best: int = int(prev.get("best_time", 99999))
	var best_time: int = mini(prev_best, sec) if sec > 0 else prev_best
	all_m[mission_id] = {
		"cleared": true,
		"runs": int(prev.get("runs", 0)) + 1,
		"best_kills": maxi(int(prev.get("best_kills", 0)), kills),
		"best_headshots": maxi(int(prev.get("best_headshots", 0)), hs),
		"best_time": best_time,
		"stealth_cleared": bool(prev.get("stealth_cleared", false)) or bool(summary.get("stealth_intact", false))
	}
	_progress["completed_missions"] = all_m
	save_all()
	progress_changed.emit()

func get_highest_unlocked_zone() -> int:
	return maxi(1, int(_progress.get("highest_unlocked_zone", 1)))

func unlock_up_to_zone(zone_id: int) -> void:
	var cur: int = get_highest_unlocked_zone()
	if zone_id > cur:
		_progress["highest_unlocked_zone"] = clampi(zone_id, 1, GameConfig.TOTAL_ZONES)
		save_all()
		progress_changed.emit()

func get_zone_completed_count(zone_id: int) -> int:
	var prefix: String = "z%02d_" % zone_id
	var map_var: Variant = _progress.get("completed_missions", {})
	if not (map_var is Dictionary):
		return 0
	var cnt: int = 0
	for mk: Variant in (map_var as Dictionary).keys():
		if str(mk).begins_with(prefix):
			cnt += 1
	return cnt

func get_total_completed_count() -> int:
	var map_var: Variant = _progress.get("completed_missions", {})
	if map_var is Dictionary:
		return (map_var as Dictionary).size()
	return 0

func get_last_stand_best_wave() -> int:
	return maxi(0, int(_progress.get("last_stand_best_wave", 0)))

func update_last_stand_best_wave(wave_num: int) -> bool:
	var prev: int = get_last_stand_best_wave()
	if wave_num > prev:
		_progress["last_stand_best_wave"] = wave_num
		save_all()
		progress_changed.emit()
		return true
	return false
