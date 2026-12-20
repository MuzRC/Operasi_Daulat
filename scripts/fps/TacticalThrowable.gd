extends Node3D

# Projektil Alat Taktikal (Frag Grenade, Smoke, Flashbang) — Operasi Daulat (Fasa 3B)
# Menggunakan fizik balistik manual + semakan pantulan raycast supaya stabil & ringan di Android.

signal detonated(kind: String, pos: Vector3)

const GRAVITY: float = 19.5
const PROJ_RADIUS: float = 0.08

var kind: String = "grenade"
var _vel: Vector3 = Vector3.ZERO
var _fuse_timer: float = 2.2
var _active: bool = true
var _detonated: bool = false
var _vfx_timer: float = 0.0
var _vfx_duration: float = 0.0
var _thrower: Node3D = null

var _model_root: Node3D
var _blink_led: MeshInstance3D
var _blink_accum: float = 0.0
var _vfx_root: Node3D
var _smoke_puffs: Array[MeshInstance3D] = []
var _flash_light: OmniLight3D
var _core_sphere: MeshInstance3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func setup_throw(p_kind: String, start_pos: Vector3, launch_vel: Vector3, thrower_node: Node3D, builder_obj: RefCounted) -> void:
	_rng.randomize()
	kind = p_kind
	name = "Throwable_%s" % kind
	add_to_group("active_throwable")
	global_position = start_pos
	_vel = launch_vel
	_thrower = thrower_node
	if kind == "smoke":
		_fuse_timer = 1.15
	elif kind == "flashbang":
		_fuse_timer = 1.45
	else:
		_fuse_timer = 2.15

	if builder_obj != null and builder_obj.has_method("build_throwable_model"):
		_model_root = builder_obj.call("build_throwable_model", kind) as Node3D
	else:
		_model_root = Node3D.new()
	add_child(_model_root)

	# Indikator kecil berkelip pada fius
	_blink_led = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.025
	sm.height = 0.05
	_blink_led.mesh = sm
	var led_mat: StandardMaterial3D = StandardMaterial3D.new()
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind == "smoke":
		led_mat.albedo_color = Color(0.28, 0.85, 1.0, 1.0)
	elif kind == "flashbang":
		led_mat.albedo_color = Color(1.0, 0.92, 0.35, 1.0)
	else:
		led_mat.albedo_color = Color(1.0, 0.22, 0.18, 1.0)
	_blink_led.material_override = led_mat
	_blink_led.position = Vector3(0.0, 0.095, 0.0)
	_model_root.add_child(_blink_led)

func _physics_process(delta: float) -> void:
	if not _detonated:
		_step_physics(delta)
		_fuse_timer -= delta
		_blink_accum += delta * (14.0 if _fuse_timer < 0.7 else 6.0)
		_blink_led.visible = sin(_blink_accum) > 0.0
		if _fuse_timer <= 0.0:
			_detonate()
	else:
		_step_vfx(delta)

func _step_physics(delta: float) -> void:
	if not _active:
		return
	_vel.y -= GRAVITY * delta
	var step_vec: Vector3 = _vel * delta
	var step_len: float = step_vec.length()
	if step_len > 0.0005:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var from_p: Vector3 = global_position
		var to_p: Vector3 = from_p + step_vec + step_vec.normalized() * PROJ_RADIUS
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
		q.collision_mask = 1
		if _thrower != null and _thrower is CollisionObject3D:
			q.exclude = [(_thrower as CollisionObject3D).get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			var nrm: Vector3 = hit.get("normal", Vector3.UP) as Vector3
			var hpos: Vector3 = hit.get("position", from_p) as Vector3
			global_position = hpos + nrm * (PROJ_RADIUS + 0.01)
			var bounce_factor: float = 0.42
			if _vel.length() > 1.8:
				AudioManager.play_bounce()
			_vel = _vel.bounce(nrm) * bounce_factor
			if absf(nrm.y) > 0.7:
				_vel.x *= 0.72
				_vel.z *= 0.72
				if _vel.length() < 0.75:
					_vel = Vector3.ZERO
					_active = false
		else:
			global_position = from_p + step_vec

	# Putaran di udara
	var spd: float = _vel.length()
	if spd > 0.35 and _model_root != null:
		_model_root.rotation.x += delta * clampf(spd * 1.4, 2.0, 12.0)
		_model_root.rotation.z += delta * clampf(spd * 0.8, 1.0, 7.0)

func _detonate() -> void:
	_detonated = true
	_active = false
	if _model_root != null:
		_model_root.visible = false
	_vfx_root = Node3D.new()
	add_child(_vfx_root)
	var boom_pos: Vector3 = global_position + Vector3(0.0, 0.15, 0.0)
	detonated.emit(kind, boom_pos)

	if kind == "smoke":
		_trigger_smoke(boom_pos)
	elif kind == "flashbang":
		_trigger_flashbang(boom_pos)
	else:
		_trigger_frag(boom_pos)

func _trigger_frag(boom_pos: Vector3) -> void:
	_vfx_duration = 1.15
	_vfx_timer = _vfx_duration
	AudioManager.play_explosion()
	AudioManager.trigger_haptic(85)

	# Teras letupan
	_core_sphere = MeshInstance3D.new()
	var cm: SphereMesh = SphereMesh.new()
	cm.radius = 0.85
	cm.height = 1.7
	cm.radial_segments = 12
	cm.rings = 8
	_core_sphere.mesh = cm
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.62, 0.18, 0.94)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_sphere.material_override = cmat
	_vfx_root.add_child(_core_sphere)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.72, 0.30, 1.0)
	_flash_light.light_energy = 8.5
	_flash_light.omni_range = 16.0
	_vfx_root.add_child(_flash_light)

	# Kepulan asap letupan
	for i: int in range(6):
		var puff: MeshInstance3D = MeshInstance3D.new()
		var pm: SphereMesh = SphereMesh.new()
		pm.radius = 0.75 + _rng.randf() * 0.45
		pm.height = pm.radius * 2.0
		pm.radial_segments = 10
		pm.rings = 6
		puff.mesh = pm
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = Color(0.24, 0.22, 0.20, 0.80)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = pmat
		puff.position = Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(0.1, 1.6), _rng.randf_range(-1.4, 1.4))
		_vfx_root.add_child(puff)
		_smoke_puffs.append(puff)

	# Kerosakan radial 8.5m (halangan dinding melindungi sasaran)
	var blast_radius: float = 8.5
	var max_dmg: float = 135.0
	var targets: Array[Node] = get_tree().get_nodes_in_group("aim_target")
	for node: Node in targets:
		if not (node is Node3D):
			continue
		var tn: Node3D = node as Node3D
		if tn.has_method("is_target_alive") and not bool(tn.call("is_target_alive")):
			continue
		var target_pt: Vector3 = tn.global_position + Vector3(0.0, 1.0, 0.0)
		var dist: float = boom_pos.distance_to(target_pt)
		if dist > blast_radius:
			continue
		if not _has_clear_blast_los(boom_pos, target_pt):
			continue
		var falloff: float = 1.0 - (dist / blast_radius) * 0.72
		var dmg: float = max_dmg * clampf(falloff, 0.25, 1.0)
		var killed: bool = false
		if tn.has_method("apply_damage"):
			killed = bool(tn.call("apply_damage", dmg, false))
		if _thrower != null and _thrower.has_method("report_external_hit"):
			_thrower.call("report_external_hit", false, killed, dmg, target_pt)

	# Kerosakan radial pada objek boleh hancur (tong merah & kotak kayu)
	var props: Array[Node] = get_tree().get_nodes_in_group("destructible_prop_root")
	for pn: Node in props:
		if not (pn is Node3D):
			continue
		var p3: Node3D = pn as Node3D
		if p3.has_method("is_prop_destroyed") and bool(p3.call("is_prop_destroyed")):
			continue
		var p_pt: Vector3 = p3.global_position + Vector3(0.0, 0.55, 0.0)
		var pd: float = boom_pos.distance_to(p_pt)
		if pd <= blast_radius and _has_clear_blast_los(boom_pos, p_pt):
			var pdmg: float = max_dmg * clampf(1.0 - (pd / blast_radius) * 0.70, 0.28, 1.0)
			if p3.has_method("apply_damage"):
				p3.call("apply_damage", pdmg, false)

	# Gegaran kamera & kerosakan ringan jika pemain terlalu dekat
	if _thrower != null and _thrower is Node3D:
		var p_pos: Vector3 = (_thrower as Node3D).global_position + Vector3(0.0, 1.1, 0.0)
		var p_dist: float = boom_pos.distance_to(p_pos)
		if p_dist < 18.0 and _thrower.has_method("add_screen_shake"):
			var shake_amt: float = clampf((1.0 - p_dist / 18.0) * 0.9, 0.12, 0.9)
			_thrower.call("add_screen_shake", shake_amt)
		if p_dist < 4.5 and _has_clear_blast_los(boom_pos, p_pos) and _thrower.has_method("take_damage"):
			_thrower.call("take_damage", (1.0 - p_dist / 4.5) * 32.0)

func _trigger_smoke(_boom_pos: Vector3) -> void:
	_vfx_duration = 10.0
	_vfx_timer = _vfx_duration
	add_to_group("smoke_cloud")
	AudioManager.play_smoke_hiss()
	AudioManager.trigger_haptic(30)

	for i: int in range(10):
		var puff: MeshInstance3D = MeshInstance3D.new()
		var pm: SphereMesh = SphereMesh.new()
		pm.radius = 1.65 + _rng.randf() * 0.75
		pm.height = pm.radius * 1.8
		pm.radial_segments = 10
		pm.rings = 6
		puff.mesh = pm
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = Color(0.76, 0.80, 0.82, 0.78)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = pmat
		var ang: float = (TAU / 10.0) * float(i)
		var rad_out: float = _rng.randf_range(0.4, 2.2)
		puff.position = Vector3(cos(ang) * rad_out, _rng.randf_range(0.6, 2.2), sin(ang) * rad_out)
		puff.scale = Vector3.ONE * 0.25
		_vfx_root.add_child(puff)
		_smoke_puffs.append(puff)

func _trigger_flashbang(boom_pos: Vector3) -> void:
	_vfx_duration = 0.55
	_vfx_timer = _vfx_duration
	AudioManager.play_flashbang()
	AudioManager.trigger_haptic(60)

	_core_sphere = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 1.15
	sm.height = 2.3
	_core_sphere.mesh = sm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 1.0, 0.96, 0.95)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_sphere.material_override = fmat
	_vfx_root.add_child(_core_sphere)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 1.0, 0.95, 1.0)
	_flash_light.light_energy = 11.0
	_flash_light.omni_range = 20.0
	_vfx_root.add_child(_flash_light)

	# Peningkan musuh / sasaran dalam jarak 10.5m
	var stun_radius: float = 10.5
	var targets: Array[Node] = get_tree().get_nodes_in_group("aim_target")
	for node: Node in targets:
		if not (node is Node3D):
			continue
		var tn: Node3D = node as Node3D
		if tn.has_method("is_target_alive") and not bool(tn.call("is_target_alive")):
			continue
		var t_pt: Vector3 = tn.global_position + Vector3(0.0, 1.35, 0.0)
		if boom_pos.distance_to(t_pt) <= stun_radius and _has_clear_blast_los(boom_pos, t_pt):
			if tn.has_method("apply_stun"):
				tn.call("apply_stun", 3.6)

	# Silau singkat jika pemain menghadap terus ke flashbang dekat
	if _thrower != null and _thrower.has_method("get_camera") and _thrower.has_method("trigger_flash_blind"):
		var cam: Camera3D = _thrower.call("get_camera") as Camera3D
		if cam != null:
			var to_flash: Vector3 = boom_pos - cam.global_position
			var d: float = to_flash.length()
			if d < 12.0 and _has_clear_blast_los(boom_pos, cam.global_position):
				var facing_dot: float = (-cam.global_transform.basis.z).dot(to_flash.normalized())
				if facing_dot > 0.25:
					var intensity: float = clampf((1.0 - d / 12.0) * facing_dot * 1.15, 0.22, 0.92)
					_thrower.call("trigger_flash_blind", intensity)

func _step_vfx(delta: float) -> void:
	_vfx_timer -= delta
	var elapsed: float = _vfx_duration - _vfx_timer
	if kind == "smoke":
		var grow: float = clampf(elapsed / 1.15, 0.25, 1.15)
		var fade: float = clampf(_vfx_timer / 2.2, 0.0, 1.0)
		for p: MeshInstance3D in _smoke_puffs:
			p.scale = Vector3.ONE * grow
			p.position.y += delta * 0.08
			var pm: StandardMaterial3D = p.material_override as StandardMaterial3D
			if pm != null:
				pm.albedo_color.a = 0.78 * fade
	elif kind == "flashbang":
		var t_f: float = clampf(_vfx_timer / maxf(0.01, _vfx_duration), 0.0, 1.0)
		if _core_sphere != null:
			_core_sphere.scale = Vector3.ONE * (1.0 + (1.0 - t_f) * 2.2)
			var fm: StandardMaterial3D = _core_sphere.material_override as StandardMaterial3D
			if fm != null:
				fm.albedo_color.a = t_f
		if _flash_light != null:
			_flash_light.light_energy = 11.0 * t_f
	else:
		var t_g: float = clampf(_vfx_timer / maxf(0.01, _vfx_duration), 0.0, 1.0)
		if _core_sphere != null:
			_core_sphere.scale = Vector3.ONE * (1.0 + (1.0 - t_g) * 3.4)
			var cm: StandardMaterial3D = _core_sphere.material_override as StandardMaterial3D
			if cm != null:
				cm.albedo_color.a = clampf(t_g * 1.6, 0.0, 1.0)
		if _flash_light != null:
			_flash_light.light_energy = 8.5 * t_g * t_g
		for p: MeshInstance3D in _smoke_puffs:
			p.position.y += delta * 1.1
			p.scale = Vector3.ONE * (1.0 + (1.0 - t_g) * 1.2)
			var sm: StandardMaterial3D = p.material_override as StandardMaterial3D
			if sm != null:
				sm.albedo_color.a = 0.72 * t_g

	if _vfx_timer <= 0.0:
		queue_free()

func _has_clear_blast_los(from_p: Vector3, to_p: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	var res: Dictionary = space.intersect_ray(q)
	return res.is_empty()
