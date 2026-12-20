extends CharacterBody3D

# Pengawal Pemain FPS — Operasi Daulat (Fasa 3B)
# Integrasi ProceduralWeaponBuilder (6 model low-poly berlapis + 4 slot aksesori),
# laser taktikal, animasi slide/bolt & magazin, serta alat taktikal
# (Frag Grenade, Smoke, Flashbang) bersama semua kawalan sentuh Fasa 3A.

signal ammo_changed(weapon_name: String, mag: int, reserve: int, max_mag: int, is_reloading: bool)
signal vitals_changed(hp: float, max_hp: float, armor: float, max_armor: float)
signal hit_occurred(is_headshot: bool, is_kill: bool, damage_val: float, world_pos: Vector3)
signal crosshair_spread_changed(spread_px: float)
signal ads_changed(is_ads: bool)
signal flashlight_changed(is_on: bool)
signal nvg_changed(is_on: bool)
signal weapon_switched(slot_idx: int)
signal throwable_changed(kind: String, count: int)
signal optic_scope_changed(is_scoped: bool, optic_id: String)
signal flash_blind_triggered(intensity: float)
signal weapon_info_changed(weapon_id: String, att_summary: String)
signal gunshot_fired(world_pos: Vector3, sound_radius: float, is_suppressed: bool)
signal player_died
signal interact_requested
signal pause_requested

const GRAVITY: float = 21.0
const WALK_SPEED: float = 5.4
const SPRINT_SPEED: float = 8.4
const CROUCH_SPEED: float = 3.1
const JUMP_VELOCITY: float = 7.4
const COYOTE_MAX: float = 0.12

const STAND_HEIGHT: float = 1.80
const CROUCH_HEIGHT: float = 1.15
const STAND_EYE_Y: float = 1.62
const CROUCH_EYE_Y: float = 1.02

const THROWABLE_ORDER: Array[String] = ["grenade", "smoke", "flashbang"]
const ALL_WEAPON_IDS: Array[String] = ["ar_daulat", "pistol_m9", "smg_cqb", "shotgun_breach", "dmr_marksman", "br_heavy"]

var max_hp: float = 100.0
var current_hp: float = 100.0
var max_armor: float = 50.0
var current_armor: float = 50.0
var sandbox_mode: bool = false
var _is_dead: bool = false

var _is_paused: bool = false
var _is_desktop: bool = false
var _move_input_touch: Vector2 = Vector2.ZERO
var _pending_look_delta: Vector2 = Vector2.ZERO

var _pitch: float = 0.0
var _recoil_pitch: float = 0.0
var _recoil_yaw: float = 0.0
var _shake_intensity: float = 0.0
var _headbob_time: float = 0.0
var _land_dip: float = 0.0
var _was_on_floor: bool = true
var _coyote_timer: float = 0.0

var _is_crouching: bool = false
var _is_sprinting: bool = false
var _sprint_hold_touch: bool = false
var _sprint_toggle_state: bool = false
var _is_ads: bool = false
var _ads_hold_touch: bool = false
var _ads_toggle_state: bool = false
var _fire_hold_touch: bool = false
var _fire_pressed_once: bool = false
var _auto_fire_active: bool = false

var _flashlight_on: bool = false
var _nvg_on: bool = false

var _col_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _head: Node3D
var _camera: Camera3D
var _weapon_pivot: Node3D
var _weapon_mesh_root: Node3D
var _muzzle_point: Node3D
var _muzzle_light: OmniLight3D
var _muzzle_flash_mesh: MeshInstance3D
var _flashlight: SpotLight3D
var _tracer_mesh: MeshInstance3D
var _tracer_mat: StandardMaterial3D
var _tracer_timer: float = 0.0
var _muzzle_timer: float = 0.0
var _laser_dot: MeshInstance3D

# Rujukan bahagian senjata prosedural Fasa 3B
var _weapon_builder: RefCounted
var _impact_vfx: Node3D = null
var _footstep_timer: float = 0.0
var _empty_click_cd: float = 0.0
var _reload_in_played: bool = false
var _throwable_script: GDScript
var _active_weapon_meta: Dictionary = {}
var _slide_node: Node3D = null
var _slide_base_pos: Vector3 = Vector3.ZERO
var _mag_node: Node3D = null
var _mag_base_pos: Vector3 = Vector3.ZERO
var _slide_kick: float = 0.0
var _throw_dip_timer: float = 0.0
var _scope_active: bool = false

# Data slot senjata & alat taktikal
var _slot_ids: Array[String] = ["ar_daulat", "pistol_m9"]
var _slot_states: Array[Dictionary] = []
var _active_slot: int = 0
var _fire_cooldown: float = 0.0
var _reload_timer: float = 0.0
var _reload_duration: float = 2.0
var _is_reloading: bool = false
var _switch_cooldown: float = 0.0
var _current_spread_deg: float = 0.9
var _weapon_kick_z: float = 0.0
var _weapon_kick_rot: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Inventori balingan taktikal
var _throw_counts: Dictionary = {"grenade": 3, "smoke": 2, "flashbang": 2}
var _active_throw_idx: int = 0
var _throw_cooldown: float = 0.0
var _sandbox_att_preset_idx: int = 0

var _spawn_pos: Vector3 = Vector3(0.0, 0.2, 8.0)
var _spawn_yaw: float = 0.0

func _ready() -> void:
	_rng.randomize()
	add_to_group("player_body")
	_is_desktop = (OS.get_name() != "Android" and OS.get_name() != "iOS")
	_weapon_builder = (load("res://scripts/fps/ProceduralWeaponBuilder.gd") as GDScript).new() as RefCounted
	_throwable_script = load("res://scripts/fps/TacticalThrowable.gd") as GDScript

	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)

	_build_player_rig()
	var vfx_script: GDScript = load("res://scripts/fps/ImpactVFX.gd") as GDScript
	_impact_vfx = vfx_script.new() as Node3D
	_impact_vfx.top_level = true
	add_child(_impact_vfx)
	AudioManager.stop_ambient()
	_init_weapon_slots()
	_apply_camera_fov_immediate()
	_emit_all_status()

func set_spawn_transform(p_pos: Vector3, p_yaw: float) -> void:
	_spawn_pos = p_pos
	_spawn_yaw = p_yaw
	global_position = p_pos
	rotation.y = p_yaw
	_pitch = 0.0
	if _head != null:
		_head.rotation.x = 0.0

func respawn() -> void:
	global_position = _spawn_pos
	rotation.y = _spawn_yaw
	velocity = Vector3.ZERO
	_pitch = 0.0
	_recoil_pitch = 0.0
	_recoil_yaw = 0.0
	_shake_intensity = 0.0
	_is_crouching = false
	_is_ads = false
	_ads_hold_touch = false
	_ads_toggle_state = false
	_is_sprinting = false
	_sprint_hold_touch = false
	_sprint_toggle_state = false
	_fire_hold_touch = false
	_scope_active = false
	_is_dead = false
	current_hp = max_hp
	current_armor = max_armor
	_throw_counts = {"grenade": 3, "smoke": 2, "flashbang": 2}
	_init_weapon_slots()
	_emit_all_status()

func get_camera() -> Camera3D:
	return _camera

func get_yaw_degrees() -> float:
	return fposmod(rad_to_deg(-rotation.y), 360.0)

func set_paused(paused: bool) -> void:
	_is_paused = paused
	if paused:
		_fire_hold_touch = false
		_move_input_touch = Vector2.ZERO
		_pending_look_delta = Vector2.ZERO
		if _is_desktop:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		if _is_desktop:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func set_touch_move(vec: Vector2) -> void:
	_move_input_touch = vec.limit_length(1.0)

func add_look_delta(delta_px: Vector2) -> void:
	_pending_look_delta += delta_px

func set_fire_touch(active: bool) -> void:
	if active and not _fire_hold_touch:
		_fire_pressed_once = true
	_fire_hold_touch = active

func set_ads_touch(pressed: bool) -> void:
	var mode: int = SaveManager.get_setting_int("ads_mode", 0)
	if mode == 1:
		if pressed:
			_ads_toggle_state = not _ads_toggle_state
	else:
		_ads_hold_touch = pressed

func set_sprint_touch(pressed: bool) -> void:
	var mode: int = SaveManager.get_setting_int("sprint_mode", 0)
	if mode == 1:
		if pressed:
			_sprint_toggle_state = not _sprint_toggle_state
	else:
		_sprint_hold_touch = pressed

func toggle_crouch() -> void:
	if _is_crouching:
		if not _is_ceiling_blocked():
			_is_crouching = false
	else:
		_is_crouching = true

func trigger_jump() -> void:
	if _is_paused:
		return
	if _coyote_timer > 0.0:
		if _is_crouching and not _is_ceiling_blocked():
			_is_crouching = false
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0

func trigger_reload() -> void:
	if _is_paused or _is_reloading:
		return
	var st: Dictionary = _slot_states[_active_slot]
	var cur_mag: int = int(st["mag"])
	var max_mag: int = int(st["max_mag"])
	var res: int = int(st["reserve"])
	if cur_mag >= max_mag or res <= 0:
		return
	_is_reloading = true
	_reload_duration = float(st["reload_time"])
	_reload_timer = _reload_duration
	_reload_in_played = false
	AudioManager.play_reload(0)
	AudioManager.trigger_haptic(16)
	_emit_ammo()

func switch_weapon(slot_idx: int = -1) -> void:
	if _switch_cooldown > 0.0 or _slot_states.size() < 2:
		return
	var target_slot: int = slot_idx
	if target_slot < 0:
		target_slot = 1 if _active_slot == 0 else 0
	if target_slot == _active_slot or target_slot >= _slot_states.size():
		return
	_active_slot = target_slot
	_is_reloading = false
	_reload_timer = 0.0
	_switch_cooldown = 0.28
	_weapon_kick_rot = -0.35
	_rebuild_active_weapon_mesh()
	AudioManager.play_reload(2)
	AudioManager.trigger_haptic(14)
	weapon_switched.emit(_active_slot)
	_emit_ammo()

func cycle_sandbox_weapon() -> void:
	if not sandbox_mode or _slot_states.is_empty():
		return
	var cur_id: String = str(_slot_states[_active_slot].get("id", "ar_daulat"))
	var idx: int = ALL_WEAPON_IDS.find(cur_id)
	var next_id: String = ALL_WEAPON_IDS[(idx + 1) % ALL_WEAPON_IDS.size()]
	var next_att: Dictionary = _get_sandbox_att_preset(_sandbox_att_preset_idx)
	_slot_states[_active_slot] = _make_weapon_state(next_id, next_att)
	_is_reloading = false
	_reload_timer = 0.0
	_weapon_kick_rot = -0.32
	_rebuild_active_weapon_mesh()
	AudioManager.trigger_haptic(18)
	_emit_ammo()

func cycle_sandbox_attachments() -> void:
	if not sandbox_mode or _slot_states.is_empty():
		return
	_sandbox_att_preset_idx = (_sandbox_att_preset_idx + 1) % 4
	var cur_id: String = str(_slot_states[_active_slot].get("id", "ar_daulat"))
	var next_att: Dictionary = _get_sandbox_att_preset(_sandbox_att_preset_idx)
	var prev_reserve: int = int(_slot_states[_active_slot].get("reserve", 120))
	var new_state: Dictionary = _make_weapon_state(cur_id, next_att)
	new_state["reserve"] = maxi(prev_reserve, int(new_state["max_mag"]) * 2)
	_slot_states[_active_slot] = new_state
	_is_reloading = false
	_reload_timer = 0.0
	_rebuild_active_weapon_mesh()
	AudioManager.trigger_haptic(16)
	_emit_ammo()

func _get_sandbox_att_preset(preset_idx: int) -> Dictionary:
	if preset_idx == 1:
		return {"optic": "red_dot", "muzzle": "suppressor", "underbarrel": "vertical_grip", "magazine": "standard"}
	elif preset_idx == 2:
		return {"optic": "holo", "muzzle": "compensator", "underbarrel": "laser", "magazine": "extended"}
	elif preset_idx == 3:
		return {"optic": "scope_4x", "muzzle": "suppressor", "underbarrel": "angled_grip", "magazine": "extended"}
	return {"optic": "iron", "muzzle": "none", "underbarrel": "none", "magazine": "standard"}

func cycle_throwable() -> void:
	_active_throw_idx = (_active_throw_idx + 1) % THROWABLE_ORDER.size()
	AudioManager.trigger_haptic(12)
	_emit_throwable()

func throw_tactical() -> void:
	if _is_paused or _throw_cooldown > 0.0 or _throwable_script == null:
		return
	var kind: String = THROWABLE_ORDER[_active_throw_idx]
	var left: int = int(_throw_counts.get(kind, 0))
	if left <= 0:
		return
	_throw_counts[kind] = left - 1
	_throw_cooldown = 0.72
	_throw_dip_timer = 0.28
	AudioManager.play_throw()
	AudioManager.trigger_haptic(26)

	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var spawn_p: Vector3 = _camera.global_position + cam_fwd * 0.65 + Vector3(0.0, -0.10, 0.0)
	var launch_v: Vector3 = (cam_fwd * 17.5) + Vector3(0.0, 5.2, 0.0) + velocity * 0.25

	var proj: Node3D = _throwable_script.new() as Node3D
	var world_root: Node = get_parent()
	if world_root != null:
		world_root.add_child(proj)
	else:
		get_tree().current_scene.add_child(proj)
	proj.call("setup_throw", kind, spawn_p, launch_v, self, _weapon_builder)
	_emit_throwable()

func toggle_flashlight() -> void:
	_flashlight_on = not _flashlight_on
	_flashlight.visible = _flashlight_on
	AudioManager.play_toggle_gear(_flashlight_on)
	AudioManager.trigger_haptic(12)
	flashlight_changed.emit(_flashlight_on)

func toggle_nvg() -> void:
	_nvg_on = not _nvg_on
	AudioManager.play_nvg_toggle(_nvg_on)
	AudioManager.trigger_haptic(16)
	nvg_changed.emit(_nvg_on)

func take_damage(amount: float) -> void:
	if _is_dead:
		return
	var rem: float = amount
	if current_armor > 0.0:
		var absorbed: float = minf(current_armor, rem * 0.65)
		current_armor -= absorbed
		rem -= absorbed
	current_hp = maxf(0.0, current_hp - rem)
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)
	if current_hp <= 0.0:
		_is_dead = true
		_fire_hold_touch = false
		player_died.emit()

func set_vitals_direct(hp_val: float, armor_val: float) -> void:
	_is_dead = false
	current_hp = clampf(hp_val, 25.0, max_hp)
	current_armor = clampf(armor_val, 0.0, max_armor)
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)

func heal_and_refill(hp_add: float, armor_add: float, ammo_ratio: float) -> void:
	if hp_add > 0.0:
		current_hp = minf(max_hp, current_hp + hp_add)
	if armor_add > 0.0:
		current_armor = minf(max_armor, current_armor + armor_add)
	if ammo_ratio > 0.0:
		for st: Dictionary in _slot_states:
			var def: Dictionary = WeaponDatabase.get_weapon_by_id(str(st["id"]))
			var max_res: int = int(def.get("reserve_max", 120))
			st["reserve"] = mini(max_res, int(st["reserve"]) + int(round(float(max_res) * ammo_ratio)))
	_emit_ammo()
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)

func add_screen_shake(strength: float) -> void:
	_shake_intensity = minf(1.2, _shake_intensity + strength)

func trigger_flash_blind(intensity: float) -> void:
	flash_blind_triggered.emit(clampf(intensity, 0.0, 1.0))

func report_external_hit(is_headshot: bool, is_kill: bool, damage_val: float, world_pos: Vector3) -> void:
	hit_occurred.emit(is_headshot, is_kill, damage_val, world_pos)

func _build_player_rig() -> void:
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.38
	_capsule.height = STAND_HEIGHT
	_col_shape = CollisionShape3D.new()
	_col_shape.shape = _capsule
	_col_shape.position = Vector3(0.0, STAND_HEIGHT * 0.5, 0.0)
	add_child(_col_shape)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, STAND_EYE_Y, 0.0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.near = 0.05
	_camera.far = 260.0
	_camera.current = true
	_head.add_child(_camera)

	_flashlight = SpotLight3D.new()
	_flashlight.name = "Flashlight"
	_flashlight.position = Vector3(0.18, -0.10, -0.25)
	_flashlight.light_color = Color(1.0, 0.96, 0.86, 1.0)
	_flashlight.light_energy = 4.2
	_flashlight.spot_range = 34.0
	_flashlight.spot_angle = 28.0
	_flashlight.spot_attenuation = 1.25
	_flashlight.shadow_enabled = false
	_flashlight.visible = false
	_camera.add_child(_flashlight)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(0.27, -0.24, -0.44)
	_camera.add_child(_weapon_pivot)

	_weapon_mesh_root = Node3D.new()
	_weapon_mesh_root.name = "ActiveWeaponModel"
	_weapon_pivot.add_child(_weapon_mesh_root)

	_muzzle_point = Node3D.new()
	_muzzle_point.position = Vector3(0.0, 0.025, -0.66)
	_weapon_pivot.add_child(_muzzle_point)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.78, 0.36, 1.0)
	_muzzle_light.light_energy = 3.2
	_muzzle_light.omni_range = 5.5
	_muzzle_light.visible = false
	_muzzle_point.add_child(_muzzle_light)

	_muzzle_flash_mesh = MeshInstance3D.new()
	var mf_box: BoxMesh = BoxMesh.new()
	mf_box.size = Vector3(0.09, 0.09, 0.16)
	var mf_mat: StandardMaterial3D = StandardMaterial3D.new()
	mf_mat.albedo_color = Color(1.0, 0.85, 0.35, 1.0)
	mf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_flash_mesh.mesh = mf_box
	_muzzle_flash_mesh.material_override = mf_mat
	_muzzle_flash_mesh.visible = false
	_muzzle_point.add_child(_muzzle_flash_mesh)

	# Tracer peluru nipis (top-level ikut ruang dunia)
	_tracer_mesh = MeshInstance3D.new()
	_tracer_mesh.top_level = true
	var tr_box: BoxMesh = BoxMesh.new()
	tr_box.size = Vector3(0.022, 0.022, 1.0)
	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.albedo_color = Color(1.0, 0.88, 0.48, 0.88)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mesh.mesh = tr_box
	_tracer_mesh.material_override = _tracer_mat
	_tracer_mesh.visible = false
	add_child(_tracer_mesh)

	# Titik laser merah apabila aksesori laser dipasang
	_laser_dot = MeshInstance3D.new()
	_laser_dot.top_level = true
	var l_sph: SphereMesh = SphereMesh.new()
	l_sph.radius = 0.045
	l_sph.height = 0.09
	var l_mat: StandardMaterial3D = StandardMaterial3D.new()
	l_mat.albedo_color = Color(1.0, 0.16, 0.16, 0.95)
	l_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_dot.mesh = l_sph
	_laser_dot.material_override = l_mat
	_laser_dot.visible = false
	add_child(_laser_dot)

func _init_weapon_slots() -> void:
	var prog: Dictionary = SaveManager.get_progress_copy()
	var p_id: String = str(prog.get("equipped_primary", "ar_daulat"))
	var s_id: String = str(prog.get("equipped_secondary", "pistol_m9"))
	if WeaponDatabase.get_weapon_by_id(p_id).is_empty():
		p_id = "ar_daulat"
	if WeaponDatabase.get_weapon_by_id(s_id).is_empty():
		s_id = "pistol_m9"
	var saved_atts: Dictionary = {}
	if prog.get("weapon_attachments", {}) is Dictionary:
		saved_atts = prog["weapon_attachments"] as Dictionary

	_slot_ids = [p_id, s_id]
	_slot_states.clear()
	for wid: String in _slot_ids:
		var att_var: Variant = saved_atts.get(wid, {})
		var att_dict: Dictionary = att_var as Dictionary if att_var is Dictionary else {}
		_slot_states.append(_make_weapon_state(wid, att_dict))

	_active_slot = 0
	_is_reloading = false
	_reload_timer = 0.0
	_rebuild_active_weapon_mesh()

func _make_weapon_state(wid: String, raw_att: Dictionary) -> Dictionary:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(wid)
	var cat: String = str(def.get("category", "assault_rifle"))
	var up_map: Dictionary = SaveManager.get_weapon_upgrades(wid)
	var eff: Dictionary = WeaponDatabase.compute_effective_stats(wid, up_map)
	var clean_att: Dictionary = _weapon_builder.call("sanitize_attachments", cat, raw_att) as Dictionary
	var mods: Dictionary = _weapon_builder.call("get_attachment_modifiers", clean_att) as Dictionary
	var base_mag: int = int(eff.get("mag_size", def.get("mag_size", 30)))
	var mag_sz: int = int(round(float(base_mag) * float(mods["mag_mult"])))
	return {
		"id": wid,
		"name_ms": str(def.get("name_ms", wid)),
		"name_en": str(def.get("name_en", wid)),
		"category": cat,
		"attachments": clean_att,
		"mods": mods,
		"damage": float(eff.get("damage", def.get("damage", 28.0))) * float(mods["damage_mult"]),
		"pellets": int(def.get("pellets", 1)),
		"fire_rate": float(eff.get("fire_rate", def.get("fire_rate", 8.0))),
		"mag": mag_sz,
		"max_mag": mag_sz,
		"reserve": int(eff.get("reserve_max", def.get("reserve_max", 120))),
		"reload_time": float(eff.get("reload_time", def.get("reload_time", 2.0))) * float(mods["reload_mult"]),
		"recoil": float(eff.get("recoil", def.get("recoil", 1.2))) * float(mods["recoil_mult"]),
		"range": float(def.get("range", 90.0)),
		"auto": bool(def.get("auto", false))
	}

func _rebuild_active_weapon_mesh() -> void:
	for c: Node in _weapon_mesh_root.get_children():
		c.queue_free()
	_slide_node = null
	_mag_node = null

	var st: Dictionary = _slot_states[_active_slot]
	var wid: String = str(st["id"])
	var att: Dictionary = st["attachments"] as Dictionary
	_active_weapon_meta = _weapon_builder.call("build_weapon", wid, att, true) as Dictionary

	var w_root: Node3D = _active_weapon_meta["root"] as Node3D
	_weapon_mesh_root.add_child(w_root)
	_muzzle_point.position = _active_weapon_meta["muzzle_offset"] as Vector3

	var s_var: Variant = _active_weapon_meta.get("slide_node", null)
	if s_var is Node3D:
		_slide_node = s_var as Node3D
		_slide_base_pos = _slide_node.position
	var m_var: Variant = _active_weapon_meta.get("mag_node", null)
	if m_var is Node3D:
		_mag_node = m_var as Node3D
		_mag_base_pos = _mag_node.position

	_laser_dot.visible = false
	_emit_weapon_info()

func _emit_weapon_info() -> void:
	if _slot_states.is_empty():
		return
	var st: Dictionary = _slot_states[_active_slot]
	var att: Dictionary = st["attachments"] as Dictionary
	var parts: Array[String] = []
	var opt: String = str(att.get("optic", "iron"))
	if opt != "iron":
		parts.append(opt.to_upper())
	var muz: String = str(att.get("muzzle", "none"))
	if muz != "none":
		parts.append("SUPP" if muz == "suppressor" else "COMP")
	var und: String = str(att.get("underbarrel", "none"))
	if und != "none":
		parts.append("LASER" if und == "laser" else ("V-GRIP" if und == "vertical_grip" else "A-GRIP"))
	if str(att.get("magazine", "standard")) == "extended":
		parts.append("EXT-MAG")
	var summary: String = "STD" if parts.is_empty() else " | ".join(parts)
	weapon_info_changed.emit(str(st["id"]), summary)

func _unhandled_input(event: InputEvent) -> void:
	if _is_paused:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.device != InputEvent.DEVICE_ID_EMULATION and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			add_look_delta(mm.relative * 1.45)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device != InputEvent.DEVICE_ID_EMULATION and _is_desktop:
			if mb.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				set_fire_touch(mb.pressed)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				set_ads_touch(mb.pressed)
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				pause_requested.emit()
			elif ke.keycode == KEY_R:
				trigger_reload()
			elif ke.keycode == KEY_C or ke.keycode == KEY_CTRL:
				toggle_crouch()
			elif ke.keycode == KEY_SPACE:
				trigger_jump()
			elif ke.keycode == KEY_E:
				interact_requested.emit()
			elif ke.keycode == KEY_F:
				toggle_flashlight()
			elif ke.keycode == KEY_N:
				toggle_nvg()
			elif ke.keycode == KEY_G:
				throw_tactical()
			elif ke.keycode == KEY_X:
				cycle_throwable()
			elif ke.keycode == KEY_B:
				cycle_sandbox_weapon()
			elif ke.keycode == KEY_V:
				cycle_sandbox_attachments()
			elif ke.keycode == KEY_1:
				switch_weapon(0)
			elif ke.keycode == KEY_2:
				switch_weapon(1)
			elif ke.keycode == KEY_Q:
				switch_weapon(-1)

func _physics_process(delta: float) -> void:
	if _is_paused:
		return

	_update_timers(delta)
	_update_look_and_gyro(delta)
	_update_auto_aim(delta)
	_update_movement(delta)
	_update_weapon_handling(delta)
	_update_camera_and_viewmodel(delta)
	_update_laser_dot()

func _update_timers(delta: float) -> void:
	if _empty_click_cd > 0.0:
		_empty_click_cd = maxf(0.0, _empty_click_cd - delta)
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _switch_cooldown > 0.0:
		_switch_cooldown = maxf(0.0, _switch_cooldown - delta)
	if _throw_cooldown > 0.0:
		_throw_cooldown = maxf(0.0, _throw_cooldown - delta)
	if _throw_dip_timer > 0.0:
		_throw_dip_timer = maxf(0.0, _throw_dip_timer - delta)
	if _shake_intensity > 0.0:
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 2.2)

	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0:
			_muzzle_light.visible = false
			_muzzle_flash_mesh.visible = false
	if _tracer_timer > 0.0:
		_tracer_timer -= delta
		if _tracer_timer <= 0.0:
			_tracer_mesh.visible = false
		else:
			_tracer_mat.albedo_color.a = clampf(_tracer_timer / 0.075, 0.0, 1.0) * 0.85

	if _is_reloading:
		_reload_timer -= delta
		if not _reload_in_played and _reload_timer <= _reload_duration * 0.45:
			_reload_in_played = true
			AudioManager.play_reload(1)
		if _reload_timer <= 0.0:
			_finish_reload()

func _update_look_and_gyro(delta: float) -> void:
	var sens_x: float = SaveManager.get_setting_float("sens_x", 1.0)
	var sens_y: float = SaveManager.get_setting_float("sens_y", 1.0)
	var ads_mult: float = SaveManager.get_setting_float("ads_sens_mult", 0.65)
	if _scope_active:
		ads_mult *= 0.58
	var invert_y: bool = SaveManager.get_setting_bool("invert_y", false)
	var y_sign: float = -1.0 if invert_y else 1.0
	var mult: float = ads_mult if _is_ads else 1.0

	if _pending_look_delta.length_squared() > 0.0:
		var base_rad: float = 0.0024
		rotation.y -= _pending_look_delta.x * base_rad * sens_x * mult
		_pitch = clampf(_pitch - _pending_look_delta.y * base_rad * sens_y * mult * y_sign, deg_to_rad(-82.0), deg_to_rad(82.0))
		_pending_look_delta = Vector2.ZERO

	if SaveManager.get_setting_bool("gyro_aim", false) and not _is_desktop:
		var gyro: Vector3 = Input.get_gyroscope()
		var g_sens: float = SaveManager.get_setting_float("gyro_sens", 1.0) * mult * 0.95
		if absf(gyro.y) > 0.015:
			rotation.y += gyro.y * g_sens * delta
		if absf(gyro.x) > 0.015:
			_pitch = clampf(_pitch + gyro.x * g_sens * y_sign * delta, deg_to_rad(-82.0), deg_to_rad(82.0))

	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 9.5))
	_recoil_yaw = lerpf(_recoil_yaw, 0.0, minf(1.0, delta * 9.5))

	var sh_p: float = 0.0
	var sh_y: float = 0.0
	if _shake_intensity > 0.01:
		sh_p = _rng.randf_range(-1.0, 1.0) * _shake_intensity * 0.032
		sh_y = _rng.randf_range(-1.0, 1.0) * _shake_intensity * 0.032

	_head.rotation.x = clampf(_pitch + _recoil_pitch + sh_p, deg_to_rad(-85.0), deg_to_rad(85.0))
	_head.rotation.y = _recoil_yaw + sh_y

func _update_auto_aim(delta: float) -> void:
	var level: int = SaveManager.get_setting_int("auto_aim_level", 1)
	if level <= 0:
		return
	var cone_deg: float = 5.5 if level == 1 else 9.5
	var pull_strength: float = 3.0 if level == 1 else 6.2
	var max_dist: float = 55.0 if level == 1 else 75.0
	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var best_dir: Vector3 = Vector3.ZERO
	var best_dot: float = cos(deg_to_rad(cone_deg))

	var targets: Array[Node] = get_tree().get_nodes_in_group("aim_target")
	for node: Node in targets:
		if not (node is Node3D):
			continue
		var t_node: Node3D = node as Node3D
		if t_node.has_method("is_target_alive") and not bool(t_node.call("is_target_alive")):
			continue
		var aim_pt: Vector3 = t_node.global_position + Vector3(0.0, 1.3, 0.0)
		if t_node.has_method("get_aim_point"):
			aim_pt = t_node.call("get_aim_point")
		var to_t: Vector3 = aim_pt - cam_pos
		var dist: float = to_t.length()
		if dist < 1.2 or dist > max_dist:
			continue
		var dir_t: Vector3 = to_t / dist
		var dot_v: float = cam_fwd.dot(dir_t)
		if dot_v > best_dot and _has_line_of_sight(cam_pos, aim_pt):
			best_dot = dot_v
			best_dir = dir_t

	if best_dir != Vector3.ZERO:
		var target_yaw: float = atan2(-best_dir.x, -best_dir.z)
		var target_pitch: float = asin(clampf(best_dir.y, -0.98, 0.98))
		var step_t: float = minf(1.0, delta * pull_strength)
		rotation.y = lerp_angle(rotation.y, target_yaw, step_t)
		_pitch = lerpf(_pitch, target_pitch, step_t)

func _has_line_of_sight(from_pos: Vector3, to_pos: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	query.collision_mask = 5
	query.exclude = [get_rid()]
	var res: Dictionary = space.intersect_ray(query)
	if res.is_empty():
		return true
	var col_obj: Variant = res.get("collider", null)
	if col_obj is Node:
		var cnode: Node = col_obj as Node
		return cnode.is_in_group("target_enemy") or cnode.is_in_group("hitbox_head") or cnode.is_in_group("hitbox_body")
	return false

func _update_movement(delta: float) -> void:
	var input_vec: Vector2 = _move_input_touch
	if _is_desktop:
		var kb: Vector2 = Vector2.ZERO
		if Input.is_key_pressed(KEY_W):
			kb.y += 1.0
		if Input.is_key_pressed(KEY_S):
			kb.y -= 1.0
		if Input.is_key_pressed(KEY_A):
			kb.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			kb.x += 1.0
		if kb.length_squared() > 0.0:
			input_vec = kb.normalized()

	var sprint_kb: bool = _is_desktop and Input.is_key_pressed(KEY_SHIFT)
	var sprint_req: bool = _sprint_hold_touch or _sprint_toggle_state or sprint_kb
	var ads_req: bool = _ads_hold_touch or _ads_toggle_state
	if ads_req != _is_ads:
		_is_ads = ads_req
		ads_changed.emit(_is_ads)

	var optic_id: String = str(_active_weapon_meta.get("optic_id", "iron"))
	var next_scope: bool = _is_ads and optic_id == "scope_4x" and not _is_reloading
	if next_scope != _scope_active:
		_scope_active = next_scope
		_weapon_mesh_root.visible = not _scope_active
		optic_scope_changed.emit(_scope_active, optic_id)

	_is_sprinting = sprint_req and not _is_crouching and not _is_ads and input_vec.y > 0.25

	var move_speed: float = WALK_SPEED
	if _is_crouching:
		move_speed = CROUCH_SPEED
	elif _is_sprinting:
		move_speed = SPRINT_SPEED
	elif _is_ads:
		move_speed = WALK_SPEED * 0.62

	var forward_dir: Vector3 = -global_transform.basis.z
	var right_dir: Vector3 = global_transform.basis.x
	forward_dir.y = 0.0
	right_dir.y = 0.0
	forward_dir = forward_dir.normalized()
	right_dir = right_dir.normalized()

	var desired: Vector3 = (right_dir * input_vec.x + forward_dir * input_vec.y) * move_speed
	var accel: float = 13.0 if is_on_floor() else 4.2
	velocity.x = lerpf(velocity.x, desired.x, minf(1.0, delta * accel))
	velocity.z = lerpf(velocity.z, desired.z, minf(1.0, delta * accel))

	if is_on_floor():
		if not _was_on_floor:
			_land_dip = -0.09
		_coyote_timer = COYOTE_MAX
		velocity.y = maxf(velocity.y, -0.1)
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta

	_was_on_floor = is_on_floor()
	move_and_slide()

	var tgt_h: float = CROUCH_HEIGHT if _is_crouching else STAND_HEIGHT
	_capsule.height = lerpf(_capsule.height, tgt_h, minf(1.0, delta * 12.0))
	_col_shape.position.y = _capsule.height * 0.5

func _is_ceiling_blocked() -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from_p: Vector3 = global_position + Vector3(0.0, 1.05, 0.0)
	var to_p: Vector3 = global_position + Vector3(0.0, 1.88, 0.0)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return not space.intersect_ray(q).is_empty()

func _update_weapon_handling(delta: float) -> void:
	var st: Dictionary = _slot_states[_active_slot]
	var mods: Dictionary = st["mods"] as Dictionary
	var is_auto: bool = bool(st.get("auto", false))

	_auto_fire_active = false
	if SaveManager.get_setting_bool("auto_fire", false) and not _is_reloading and _switch_cooldown <= 0.0 and _throw_dip_timer <= 0.0:
		_auto_fire_active = _is_crosshair_on_enemy(float(st.get("range", 80.0)))

	var wants_fire: bool = false
	if _auto_fire_active:
		wants_fire = true
	elif is_auto:
		wants_fire = _fire_hold_touch
	else:
		wants_fire = _fire_pressed_once

	_fire_pressed_once = false

	if wants_fire and not _is_reloading and _fire_cooldown <= 0.0 and _switch_cooldown <= 0.0 and _throw_dip_timer <= 0.0:
		if int(st["mag"]) > 0:
			_fire_shot()
		else:
			if _empty_click_cd <= 0.0:
				AudioManager.play_empty_click()
				_empty_click_cd = 0.35
			trigger_reload()

	var speed_xz: float = Vector2(velocity.x, velocity.z).length()
	var spread_mult: float = float(mods.get("spread_mult", 1.0))
	var base_spread: float = (0.40 if _is_ads else 1.45) * spread_mult
	base_spread += speed_xz * 0.20
	if _is_crouching:
		base_spread *= 0.72
	_current_spread_deg = lerpf(_current_spread_deg, base_spread, minf(1.0, delta * 10.0))
	crosshair_spread_changed.emit(_current_spread_deg * 9.5)

func _is_crosshair_on_enemy(max_range: float) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from_p: Vector3 = _camera.global_position
	var to_p: Vector3 = from_p + (-_camera.global_transform.basis.z * max_range)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 5
	q.exclude = [get_rid()]
	var res: Dictionary = space.intersect_ray(q)
	if res.is_empty():
		return false
	var col_obj: Variant = res.get("collider", null)
	if col_obj is Node:
		var n: Node = col_obj as Node
		return n.is_in_group("hitbox_head") or n.is_in_group("hitbox_body") or n.is_in_group("target_enemy")
	return false

func _fire_shot() -> void:
	var st: Dictionary = _slot_states[_active_slot]
	var mods: Dictionary = st["mods"] as Dictionary
	st["mag"] = int(st["mag"]) - 1
	var fire_rate: float = maxf(0.5, float(st.get("fire_rate", 6.0)))
	_fire_cooldown = 1.0 / fire_rate

	var recoil_v: float = float(st.get("recoil", 1.2))
	var recoil_mult: float = 0.55 if _is_ads else 1.0
	_recoil_pitch += deg_to_rad(recoil_v * 0.82 * recoil_mult)
	_recoil_yaw += deg_to_rad(_rng.randf_range(-0.32, 0.32) * recoil_v * recoil_mult)
	_current_spread_deg = minf(6.8, _current_spread_deg + (0.60 * recoil_mult))
	_weapon_kick_z = 0.082
	_weapon_kick_rot = 0.105
	_slide_kick = 0.052

	var flash_mult: float = float(mods.get("flash_mult", 1.0))
	if not _scope_active:
		_muzzle_light.light_energy = 3.2 * flash_mult
		_muzzle_light.visible = flash_mult > 0.15
		_muzzle_flash_mesh.scale = Vector3.ONE * clampf(flash_mult, 0.35, 1.25)
		_muzzle_flash_mesh.visible = flash_mult > 0.15
		_muzzle_flash_mesh.rotation.z = _rng.randf_range(0.0, TAU)
		_muzzle_timer = 0.042
	AudioManager.trigger_haptic(14 if bool(mods.get("has_suppressor", false)) else 20)

	var pellets: int = maxi(1, int(st.get("pellets", 1)))
	var dmg_base: float = float(st.get("damage", 26.0))
	var max_range: float = float(st.get("range", 90.0))
	var cam_pos: Vector3 = _camera.global_position
	var cam_basis: Basis = _camera.global_transform.basis
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var last_end: Vector3 = cam_pos - cam_basis.z * 40.0

	for _i: int in range(pellets):
		var spread_rad: float = deg_to_rad(_current_spread_deg)
		var local_dir: Vector3 = Vector3(
			_rng.randf_range(-spread_rad, spread_rad),
			_rng.randf_range(-spread_rad, spread_rad),
			-1.0
		).normalized()
		var world_dir: Vector3 = (cam_basis * local_dir).normalized()
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + world_dir * max_range)
		query.collision_mask = 5
		query.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			last_end = cam_pos + world_dir * minf(max_range, 55.0)
			continue
		var hit_pos: Vector3 = hit.get("position", cam_pos + world_dir * 30.0)
		var hit_nrm: Vector3 = hit.get("normal", Vector3.UP) as Vector3
		last_end = hit_pos
		var collider_var: Variant = hit.get("collider", null)
		var hit_enemy_flag: bool = false
		var hit_head_flag: bool = false
		if collider_var is Node:
			var col_node: Node = collider_var as Node
			var is_head: bool = col_node.is_in_group("hitbox_head")
			var is_body: bool = col_node.is_in_group("hitbox_body")
			var is_prop: bool = col_node.is_in_group("destructible_prop")
			if is_head or is_body or is_prop or col_node.is_in_group("target_enemy"):
				hit_enemy_flag = not is_prop
				hit_head_flag = is_head and not is_prop
				var root_var: Variant = col_node.get_meta("target_root", col_node)
				var dmg_final: float = dmg_base * (2.0 if hit_head_flag else 1.0)
				var killed: bool = false
				if root_var is Node and (root_var as Node).has_method("apply_damage"):
					killed = bool((root_var as Node).call("apply_damage", dmg_final, hit_head_flag))
				AudioManager.play_hit_marker(hit_head_flag, killed)
				hit_occurred.emit(hit_head_flag, killed, dmg_final, hit_pos)
		if _impact_vfx != null:
			_impact_vfx.call("spawn_impact", hit_pos, hit_nrm, hit_enemy_flag, hit_head_flag)

	var is_sup: bool = bool(mods.get("has_suppressor", false))
	var cat_s: String = str(st.get("category", "assault_rifle"))
	AudioManager.play_weapon_shot(cat_s, is_sup, -1.5 if not is_sup else -5.5)
	if _impact_vfx != null:
		var eject_p: Vector3 = _weapon_pivot.global_position + _camera.global_transform.basis.x * 0.08 + Vector3(0.0, 0.05, 0.0)
		_impact_vfx.call("spawn_shell_eject", eject_p, _camera.global_transform.basis.x, cat_s == "shotgun")
		_impact_vfx.call("spawn_muzzle_smoke", _muzzle_point.global_position, -_camera.global_transform.basis.z)
	var snd_rad: float = 9.5 if is_sup else 36.0
	gunshot_fired.emit(global_position, snd_rad, is_sup)
	_show_tracer(_muzzle_point.global_position, last_end)
	_emit_ammo()

func _show_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var diff: Vector3 = to_pos - from_pos
	var dist: float = diff.length()
	if dist < 0.2:
		return
	_tracer_mesh.global_position = (from_pos + to_pos) * 0.5
	var dir_n: Vector3 = diff / dist
	var up_vec: Vector3 = Vector3.FORWARD if absf(dir_n.dot(Vector3.UP)) > 0.98 else Vector3.UP
	_tracer_mesh.look_at(to_pos, up_vec)
	_tracer_mesh.scale = Vector3(1.0, 1.0, minf(dist, 65.0))
	_tracer_mat.albedo_color.a = 0.85
	_tracer_mesh.visible = true
	_tracer_timer = 0.075

func _update_laser_dot() -> void:
	if not bool(_active_weapon_meta.get("has_laser", false)) or _is_reloading or _scope_active:
		_laser_dot.visible = false
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from_p: Vector3 = _camera.global_position
	var to_p: Vector3 = from_p + (-_camera.global_transform.basis.z * 60.0)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 5
	q.exclude = [get_rid()]
	var res: Dictionary = space.intersect_ray(q)
	if res.is_empty():
		_laser_dot.visible = false
		return
	var hit_p: Vector3 = res.get("position", to_p) as Vector3
	var hit_n: Vector3 = res.get("normal", Vector3.UP) as Vector3
	_laser_dot.global_position = hit_p + hit_n * 0.025
	_laser_dot.visible = true

func _finish_reload() -> void:
	_is_reloading = false
	var st: Dictionary = _slot_states[_active_slot]
	var need: int = int(st["max_mag"]) - int(st["mag"])
	var avail: int = int(st["reserve"])
	var take: int = mini(need, avail)
	st["mag"] = int(st["mag"]) + take
	st["reserve"] = avail - take
	AudioManager.play_reload(2)
	_emit_ammo()

func _apply_camera_fov_immediate() -> void:
	_camera.fov = SaveManager.get_setting_float("fov", 75.0)

func _update_camera_and_viewmodel(delta: float) -> void:
	var base_eye: float = CROUCH_EYE_Y if _is_crouching else STAND_EYE_Y
	var speed_xz: float = Vector2(velocity.x, velocity.z).length()
	var bob_y: float = 0.0
	var bob_x: float = 0.0
	if is_on_floor() and speed_xz > 0.45:
		var freq: float = 12.2 if _is_sprinting else 8.4
		var amp: float = 0.048 if _is_sprinting else (0.015 if _is_ads else 0.032)
		_headbob_time += delta * freq
		bob_y = sin(_headbob_time) * amp
		bob_x = cos(_headbob_time * 0.5) * amp * 0.65
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			AudioManager.play_footstep(_is_sprinting, _is_crouching)
			_footstep_timer = 0.31 if _is_sprinting else (0.58 if _is_crouching else 0.44)
	else:
		_headbob_time = 0.0
		_footstep_timer = 0.08

	_land_dip = lerpf(_land_dip, 0.0, minf(1.0, delta * 9.0))
	_head.position.y = lerpf(_head.position.y, base_eye + bob_y + _land_dip, minf(1.0, delta * 14.0))

	# FOV zoom berdasarkan senjata & optik
	var base_fov: float = SaveManager.get_setting_float("fov", 75.0)
	var zoom_mult: float = float(_active_weapon_meta.get("zoom_mult", 0.72))
	var tgt_fov: float = base_fov
	if _is_ads:
		tgt_fov = base_fov * clampf(zoom_mult, 0.34, 0.88)
	elif _is_sprinting:
		tgt_fov = base_fov + 5.0
	_camera.fov = lerpf(_camera.fov, tgt_fov, minf(1.0, delta * 12.0))

	# Posisi senjata (hipfire vs ADS vs reload/throw dip)
	_weapon_kick_z = lerpf(_weapon_kick_z, 0.0, minf(1.0, delta * 14.0))
	_weapon_kick_rot = lerpf(_weapon_kick_rot, 0.0, minf(1.0, delta * 11.0))
	_slide_kick = lerpf(_slide_kick, 0.0, minf(1.0, delta * 16.0))

	var hip_base: Vector3 = _active_weapon_meta.get("hip_offset", Vector3(0.27, -0.24, -0.44)) as Vector3
	var ads_base: Vector3 = _active_weapon_meta.get("ads_offset", Vector3(0.0, -0.10, -0.32)) as Vector3
	var hip_pos: Vector3 = hip_base + Vector3(bob_x * 0.45, bob_y * 0.4, _weapon_kick_z)
	var ads_pos: Vector3 = ads_base + Vector3(0.0, 0.0, _weapon_kick_z * 0.55)
	var target_wp: Vector3 = ads_pos if _is_ads else hip_pos
	var target_rot_x: float = _weapon_kick_rot

	if _throw_dip_timer > 0.0:
		target_wp.y -= 0.24
		target_rot_x = -0.58
	elif _is_reloading:
		var prog_r: float = clampf(1.0 - (_reload_timer / maxf(0.2, _reload_duration)), 0.0, 1.0)
		var dip: float = sin(prog_r * PI)
		target_wp.y -= dip * 0.14
		target_rot_x = -dip * 0.45
		if _mag_node != null:
			_mag_node.position = _mag_base_pos + Vector3(0.0, -dip * 0.20, 0.0)
	elif _mag_node != null:
		_mag_node.position = _mag_base_pos

	if _slide_node != null:
		_slide_node.position = _slide_base_pos + Vector3(0.0, 0.0, _slide_kick)

	_weapon_pivot.position = _weapon_pivot.position.lerp(target_wp, minf(1.0, delta * 15.0))
	_weapon_pivot.rotation.x = lerpf(_weapon_pivot.rotation.x, target_rot_x, minf(1.0, delta * 14.0))

func _emit_ammo() -> void:
	if _slot_states.is_empty():
		return
	var st: Dictionary = _slot_states[_active_slot]
	var is_en: bool = Localization.get_language() == "en"
	var wname: String = str(st["name_en"] if is_en else st["name_ms"])
	ammo_changed.emit(wname, int(st["mag"]), int(st["reserve"]), int(st["max_mag"]), _is_reloading)

func _emit_throwable() -> void:
	var kind: String = THROWABLE_ORDER[_active_throw_idx]
	throwable_changed.emit(kind, int(_throw_counts.get(kind, 0)))

func _emit_all_status() -> void:
	_emit_ammo()
	_emit_throwable()
	_emit_weapon_info()
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)
	flashlight_changed.emit(_flashlight_on)
	nvg_changed.emit(_nvg_on)
