extends CharacterBody3D

# Pengawal Pemain FPS — Operasi Daulat (Fasa 3A)
# Menyokong pergerakan penuh (sentuhan + papan kekunci PC), lari, tunduk (semak siling),
# lompat, bidik ADS, gyro aim, auto-aim assist, auto-fire, lampu suluh taktikal, NVG,
# headbob, recoil & model senjata sementara (model low-poly berdetil masuk di Fasa 3B).

signal ammo_changed(weapon_name: String, mag: int, reserve: int, max_mag: int, is_reloading: bool)
signal vitals_changed(hp: float, max_hp: float, armor: float, max_armor: float)
signal hit_occurred(is_headshot: bool, is_kill: bool, damage_val: float, world_pos: Vector3)
signal crosshair_spread_changed(spread_px: float)
signal ads_changed(is_ads: bool)
signal flashlight_changed(is_on: bool)
signal nvg_changed(is_on: bool)
signal weapon_switched(slot_idx: int)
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

var max_hp: float = 100.0
var current_hp: float = 100.0
var max_armor: float = 50.0
var current_armor: float = 50.0

var _is_paused: bool = false
var _is_desktop: bool = false
var _move_input_touch: Vector2 = Vector2.ZERO
var _pending_look_delta: Vector2 = Vector2.ZERO

var _pitch: float = 0.0
var _recoil_pitch: float = 0.0
var _recoil_yaw: float = 0.0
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

# Data slot senjata aktif (Fasa 3A guna model placeholder)
var _slot_ids: Array[String] = ["ar_daulat", "pistol_m9"]
var _slot_states: Array[Dictionary] = []
var _active_slot: int = 0
var _fire_cooldown: float = 0.0
var _reload_timer: float = 0.0
var _is_reloading: bool = false
var _switch_cooldown: float = 0.0
var _current_spread_deg: float = 0.9
var _weapon_kick_z: float = 0.0
var _weapon_kick_rot: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _spawn_pos: Vector3 = Vector3(0.0, 0.2, 8.0)
var _spawn_yaw: float = 0.0

func _ready() -> void:
	_rng.randomize()
	_is_desktop = (OS.get_name() != "Android" and OS.get_name() != "iOS")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)

	_build_player_rig()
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
	_is_crouching = false
	_is_ads = false
	_ads_hold_touch = false
	_ads_toggle_state = false
	_is_sprinting = false
	_sprint_hold_touch = false
	_sprint_toggle_state = false
	_fire_hold_touch = false
	current_hp = max_hp
	current_armor = max_armor
	_init_weapon_slots()
	_emit_all_status()

func get_camera() -> Camera3D:
	return _camera

func get_yaw_degrees() -> float:
	var deg: float = fposmod(rad_to_deg(-rotation.y), 360.0)
	return deg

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
	_reload_timer = float(st["reload_time"])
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
	_rebuild_placeholder_weapon_mesh()
	AudioManager.trigger_haptic(14)
	weapon_switched.emit(_active_slot)
	_emit_ammo()

func toggle_flashlight() -> void:
	_flashlight_on = not _flashlight_on
	_flashlight.visible = _flashlight_on
	AudioManager.trigger_haptic(12)
	flashlight_changed.emit(_flashlight_on)

func toggle_nvg() -> void:
	_nvg_on = not _nvg_on
	AudioManager.trigger_haptic(16)
	nvg_changed.emit(_nvg_on)

func take_damage(amount: float) -> void:
	var rem: float = amount
	if current_armor > 0.0:
		var absorbed: float = minf(current_armor, rem * 0.65)
		current_armor -= absorbed
		rem -= absorbed
	current_hp = maxf(0.0, current_hp - rem)
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)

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

	# Lampu suluh taktikal pada kamera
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

	# Pivot senjata sementara (Fasa 3B akan ganti dengan ProceduralWeaponBuilder)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(0.27, -0.24, -0.45)
	_camera.add_child(_weapon_pivot)

	_weapon_mesh_root = Node3D.new()
	_weapon_mesh_root.name = "PlaceholderWeapon"
	_weapon_pivot.add_child(_weapon_mesh_root)

	_muzzle_point = Node3D.new()
	_muzzle_point.position = Vector3(0.0, 0.03, -0.52)
	_weapon_pivot.add_child(_muzzle_point)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.78, 0.36, 1.0)
	_muzzle_light.light_energy = 3.2
	_muzzle_light.omni_range = 5.5
	_muzzle_light.visible = false
	_muzzle_point.add_child(_muzzle_light)

	_muzzle_flash_mesh = MeshInstance3D.new()
	var mf_box: BoxMesh = BoxMesh.new()
	mf_box.size = Vector3(0.08, 0.08, 0.16)
	var mf_mat: StandardMaterial3D = StandardMaterial3D.new()
	mf_mat.albedo_color = Color(1.0, 0.85, 0.35, 1.0)
	mf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_flash_mesh.mesh = mf_box
	_muzzle_flash_mesh.material_override = mf_mat
	_muzzle_flash_mesh.visible = false
	_muzzle_point.add_child(_muzzle_flash_mesh)

	# Tracer peluru nipis (diletak top-level supaya ikut ruang dunia)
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

func _init_weapon_slots() -> void:
	var prog: Dictionary = SaveManager.get_progress_copy()
	var p_id: String = str(prog.get("equipped_primary", "ar_daulat"))
	var s_id: String = str(prog.get("equipped_secondary", "pistol_m9"))
	if WeaponDatabase.get_weapon_by_id(p_id).is_empty():
		p_id = "ar_daulat"
	if WeaponDatabase.get_weapon_by_id(s_id).is_empty():
		s_id = "pistol_m9"
	_slot_ids = [p_id, s_id]
	_slot_states.clear()
	for wid: String in _slot_ids:
		var def: Dictionary = WeaponDatabase.get_weapon_by_id(wid)
		var mag_sz: int = int(def.get("mag_size", 30))
		_slot_states.append({
			"id": wid,
			"name_ms": str(def.get("name_ms", wid)),
			"name_en": str(def.get("name_en", wid)),
			"category": str(def.get("category", "assault_rifle")),
			"damage": float(def.get("damage", 28.0)),
			"pellets": int(def.get("pellets", 1)),
			"fire_rate": float(def.get("fire_rate", 8.0)),
			"mag": mag_sz,
			"max_mag": mag_sz,
			"reserve": int(def.get("reserve_max", 120)),
			"reload_time": float(def.get("reload_time", 2.0)),
			"recoil": float(def.get("recoil", 1.2)),
			"range": float(def.get("range", 90.0)),
			"auto": bool(def.get("auto", false))
		})
	_active_slot = 0
	_is_reloading = false
	_reload_timer = 0.0
	_rebuild_placeholder_weapon_mesh()

func _rebuild_placeholder_weapon_mesh() -> void:
	for c: Node in _weapon_mesh_root.get_children():
		c.queue_free()
	var st: Dictionary = _slot_states[_active_slot]
	var cat: String = str(st.get("category", "assault_rifle"))

	var metal_mat: StandardMaterial3D = StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.15, 0.17, 0.18, 1.0)
	metal_mat.roughness = 0.45
	metal_mat.metallic = 0.65

	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.24, 0.28, 0.24, 1.0) if cat != "sidearm" else Color(0.22, 0.24, 0.27, 1.0)
	body_mat.roughness = 0.65
	body_mat.metallic = 0.2

	var accent_mat: StandardMaterial3D = StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.90, 0.72, 0.28, 1.0)
	accent_mat.roughness = 0.4
	accent_mat.metallic = 0.5

	if cat == "sidearm":
		_add_part(Vector3(0.055, 0.065, 0.24), Vector3(0.0, 0.02, -0.06), metal_mat)
		_add_part(Vector3(0.048, 0.12, 0.07), Vector3(0.0, -0.06, 0.04), body_mat)
		_add_part(Vector3(0.018, 0.018, 0.02), Vector3(0.0, 0.06, -0.15), accent_mat)
		_muzzle_point.position = Vector3(0.0, 0.025, -0.26)
	else:
		_add_part(Vector3(0.07, 0.09, 0.34), Vector3(0.0, 0.01, -0.02), body_mat)
		_add_part(Vector3(0.055, 0.06, 0.28), Vector3(0.0, 0.015, -0.32), metal_mat)
		_add_part(Vector3(0.028, 0.028, 0.20), Vector3(0.0, 0.02, -0.52), metal_mat)
		_add_part(Vector3(0.042, 0.16, 0.075), Vector3(0.0, -0.10, -0.14), metal_mat)
		_add_part(Vector3(0.04, 0.032, 0.14), Vector3(0.0, 0.072, -0.04), accent_mat)
		_muzzle_point.position = Vector3(0.0, 0.025, -0.66)

func _add_part(sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_weapon_mesh_root.add_child(mi)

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
			elif ke.keycode == KEY_F:
				toggle_flashlight()
			elif ke.keycode == KEY_N:
				toggle_nvg()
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

func _update_timers(delta: float) -> void:
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _switch_cooldown > 0.0:
		_switch_cooldown = maxf(0.0, _switch_cooldown - delta)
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
		if _reload_timer <= 0.0:
			_finish_reload()

func _update_look_and_gyro(delta: float) -> void:
	var sens_x: float = SaveManager.get_setting_float("sens_x", 1.0)
	var sens_y: float = SaveManager.get_setting_float("sens_y", 1.0)
	var ads_mult: float = SaveManager.get_setting_float("ads_sens_mult", 0.65)
	var invert_y: bool = SaveManager.get_setting_bool("invert_y", false)
	var y_sign: float = -1.0 if invert_y else 1.0
	var mult: float = ads_mult if _is_ads else 1.0

	if _pending_look_delta.length_squared() > 0.0:
		var base_rad: float = 0.0024
		rotation.y -= _pending_look_delta.x * base_rad * sens_x * mult
		_pitch = clampf(_pitch - _pending_look_delta.y * base_rad * sens_y * mult * y_sign, deg_to_rad(-82.0), deg_to_rad(82.0))
		_pending_look_delta = Vector2.ZERO

	# Bidik Giroskop (Android / peranti bersensor)
	if SaveManager.get_setting_bool("gyro_aim", false) and not _is_desktop:
		var gyro: Vector3 = Input.get_gyroscope()
		var g_sens: float = SaveManager.get_setting_float("gyro_sens", 1.0) * mult * 0.95
		if absf(gyro.y) > 0.015:
			rotation.y += gyro.y * g_sens * delta
		if absf(gyro.x) > 0.015:
			_pitch = clampf(_pitch + gyro.x * g_sens * y_sign * delta, deg_to_rad(-82.0), deg_to_rad(82.0))

	# Pemulihan recoil lembut
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 9.5))
	_recoil_yaw = lerpf(_recoil_yaw, 0.0, minf(1.0, delta * 9.5))
	_head.rotation.x = clampf(_pitch + _recoil_pitch, deg_to_rad(-85.0), deg_to_rad(85.0))
	_head.rotation.y = _recoil_yaw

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

	# Semak mod Sprint & ADS
	var sprint_kb: bool = _is_desktop and Input.is_key_pressed(KEY_SHIFT)
	var sprint_req: bool = _sprint_hold_touch or _sprint_toggle_state or sprint_kb
	var ads_req: bool = _ads_hold_touch or _ads_toggle_state
	if ads_req != _is_ads:
		_is_ads = ads_req
		ads_changed.emit(_is_ads)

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

	# Laras tinggi kapsul dengan lancar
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
	var res: Dictionary = space.intersect_ray(q)
	return not res.is_empty()

func _update_weapon_handling(delta: float) -> void:
	var st: Dictionary = _slot_states[_active_slot]
	var is_auto: bool = bool(st.get("auto", false))

	# Auto-Fire: semak jika crosshair sedang tepat atas musuh/sasaran
	_auto_fire_active = false
	if SaveManager.get_setting_bool("auto_fire", false) and not _is_reloading and _switch_cooldown <= 0.0:
		_auto_fire_active = _is_crosshair_on_enemy(float(st.get("range", 80.0)))

	var wants_fire: bool = false
	if _auto_fire_active:
		wants_fire = true
	elif is_auto:
		wants_fire = _fire_hold_touch
	else:
		wants_fire = _fire_pressed_once

	_fire_pressed_once = false

	if wants_fire and not _is_reloading and _fire_cooldown <= 0.0 and _switch_cooldown <= 0.0:
		if int(st["mag"]) > 0:
			_fire_shot()
		else:
			trigger_reload()

	# Kira spread dinamik untuk crosshair
	var speed_xz: float = Vector2(velocity.x, velocity.z).length()
	var base_spread: float = 0.55 if _is_ads else 1.45
	base_spread += speed_xz * 0.22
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
	st["mag"] = int(st["mag"]) - 1
	var fire_rate: float = maxf(0.5, float(st.get("fire_rate", 6.0)))
	_fire_cooldown = 1.0 / fire_rate

	var recoil_v: float = float(st.get("recoil", 1.2))
	var recoil_mult: float = 0.55 if _is_ads else 1.0
	_recoil_pitch += deg_to_rad(recoil_v * 0.85 * recoil_mult)
	_recoil_yaw += deg_to_rad(_rng.randf_range(-0.35, 0.35) * recoil_v * recoil_mult)
	_current_spread_deg = minf(6.8, _current_spread_deg + (0.65 * recoil_mult))
	_weapon_kick_z = 0.085
	_weapon_kick_rot = 0.11

	_muzzle_light.visible = true
	_muzzle_flash_mesh.visible = true
	_muzzle_flash_mesh.rotation.z = _rng.randf_range(0.0, TAU)
	_muzzle_timer = 0.045
	AudioManager.trigger_haptic(18)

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
		last_end = hit_pos
		var collider_var: Variant = hit.get("collider", null)
		if collider_var is Node:
			var col_node: Node = collider_var as Node
			var is_head: bool = col_node.is_in_group("hitbox_head")
			var is_body: bool = col_node.is_in_group("hitbox_body")
			if is_head or is_body or col_node.is_in_group("target_enemy"):
				var root_var: Variant = col_node.get_meta("target_root", col_node)
				var dmg_final: float = dmg_base * (2.0 if is_head else 1.0)
				var killed: bool = false
				if root_var is Node and (root_var as Node).has_method("apply_damage"):
					killed = bool((root_var as Node).call("apply_damage", dmg_final, is_head))
				hit_occurred.emit(is_head, killed, dmg_final, hit_pos)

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

func _finish_reload() -> void:
	_is_reloading = false
	var st: Dictionary = _slot_states[_active_slot]
	var need: int = int(st["max_mag"]) - int(st["mag"])
	var avail: int = int(st["reserve"])
	var take: int = mini(need, avail)
	st["mag"] = int(st["mag"]) + take
	st["reserve"] = avail - take
	_emit_ammo()

func _apply_camera_fov_immediate() -> void:
	_camera.fov = SaveManager.get_setting_float("fov", 75.0)

func _update_camera_and_viewmodel(delta: float) -> void:
	# Tinggi mata & headbob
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
	else:
		_headbob_time = 0.0

	_land_dip = lerpf(_land_dip, 0.0, minf(1.0, delta * 9.0))
	_head.position.y = lerpf(_head.position.y, base_eye + bob_y + _land_dip, minf(1.0, delta * 14.0))

	# FOV zoom untuk ADS
	var base_fov: float = SaveManager.get_setting_float("fov", 75.0)
	var cat: String = str(_slot_states[_active_slot].get("category", "assault_rifle"))
	var ads_factor: float = 0.68
	if cat == "sidearm":
		ads_factor = 0.84
	elif cat == "dmr":
		ads_factor = 0.48
	var tgt_fov: float = base_fov * ads_factor if _is_ads else (base_fov + (5.0 if _is_sprinting else 0.0))
	_camera.fov = lerpf(_camera.fov, tgt_fov, minf(1.0, delta * 12.0))

	# Posisi senjata (hipfire vs ADS + kick recoil + sway)
	_weapon_kick_z = lerpf(_weapon_kick_z, 0.0, minf(1.0, delta * 14.0))
	_weapon_kick_rot = lerpf(_weapon_kick_rot, 0.0, minf(1.0, delta * 11.0))
	var hip_pos: Vector3 = Vector3(0.27 + bob_x * 0.45, -0.24 + bob_y * 0.4, -0.45 + _weapon_kick_z)
	var ads_pos: Vector3 = Vector3(0.0, -0.105, -0.34 + _weapon_kick_z * 0.65)
	var target_wp: Vector3 = ads_pos if _is_ads else hip_pos
	_weapon_pivot.position = _weapon_pivot.position.lerp(target_wp, minf(1.0, delta * 15.0))
	_weapon_pivot.rotation.x = _weapon_kick_rot

func _emit_ammo() -> void:
	if _slot_states.is_empty():
		return
	var st: Dictionary = _slot_states[_active_slot]
	var is_en: bool = Localization.get_language() == "en"
	var wname: String = str(st["name_en"] if is_en else st["name_ms"])
	ammo_changed.emit(wname, int(st["mag"]), int(st["reserve"]), int(st["max_mag"]), _is_reloading)

func _emit_all_status() -> void:
	_emit_ammo()
	vitals_changed.emit(current_hp, max_hp, current_armor, max_armor)
	flashlight_changed.emit(_flashlight_on)
	nvg_changed.emit(_nvg_on)
