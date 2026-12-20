extends Node3D

# Objek Dunia Boleh Hancur & Tong Meletup — Operasi Daulat (Fasa 4A)
# Menyokong:
#   - "explosive_barrel": tong minyak merah berdetil, meletup radial 7.5m + tindak balas berantai.
#   - "wooden_crate"    : kotak bekalan kayu berbingkai, pecah jadi serpihan + orb bekalan opsyenal.

signal prop_destroyed(prop_node: Node3D, kind: String, world_pos: Vector3)
signal supply_dropped(drop_kind: String, world_pos: Vector3)

var prop_kind: String = "wooden_crate"
var drop_kind: String = "none"
var max_hp: float = 55.0
var current_hp: float = 55.0
var is_destroyed: bool = false

var _intact_root: Node3D
var _col_body: StaticBody3D
var _col_shape: CollisionShape3D
var _flash_mats: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _flash_timer: float = 0.0
var _chain_timer: float = -1.0

# VFX sementara (serpihan kayu / letupan / orb bekalan)
var _vfx_root: Node3D
var _vfx_timer: float = 0.0
var _vfx_duration: float = 0.0
var _debris_items: Array[Dictionary] = []
var _core_sphere: MeshInstance3D = null
var _blast_light: OmniLight3D = null
var _smoke_puffs: Array[MeshInstance3D] = []
var _pickup_orb: MeshInstance3D = null
var _pickup_time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	add_to_group("destructible_prop_root")
	_build_visual_and_collider()
	reset_prop()

func configure_prop(p_kind: String, p_drop: String = "none") -> void:
	prop_kind = p_kind
	drop_kind = p_drop
	if prop_kind == "explosive_barrel":
		max_hp = 40.0
	else:
		max_hp = 55.0
	current_hp = max_hp

func _build_visual_and_collider() -> void:
	_intact_root = Node3D.new()
	_intact_root.name = "IntactModel"
	add_child(_intact_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "DestructionVFX"
	add_child(_vfx_root)

	_col_body = StaticBody3D.new()
	# Layer 1 (sekat pemain & LOS) + Layer 3 (sasaran hitscan raycast) = bit 1 + 4 = 5
	_col_body.collision_layer = 5
	_col_body.collision_mask = 0
	_col_body.add_to_group("destructible_prop")
	_col_body.set_meta("target_root", self)
	add_child(_col_body)

	_col_shape = CollisionShape3D.new()
	_col_body.add_child(_col_shape)

	if prop_kind == "explosive_barrel":
		_build_barrel_model()
		var cyl_sh: CylinderShape3D = CylinderShape3D.new()
		cyl_sh.radius = 0.36
		cyl_sh.height = 1.06
		_col_shape.shape = cyl_sh
		_col_shape.position = Vector3(0.0, 0.53, 0.0)
	else:
		_build_crate_model()
		var box_sh: BoxShape3D = BoxShape3D.new()
		box_sh.size = Vector3(1.0, 0.96, 1.0)
		_col_shape.shape = box_sh
		_col_shape.position = Vector3(0.0, 0.48, 0.0)

func _build_barrel_model() -> void:
	var m_red: StandardMaterial3D = _make_mat(Color(0.76, 0.14, 0.12, 1.0), 0.44, 0.36, true)
	var m_stripe: StandardMaterial3D = _make_mat(Color(0.95, 0.78, 0.20, 1.0), 0.48, 0.12, true)
	var m_rim: StandardMaterial3D = _make_mat(Color(0.20, 0.22, 0.23, 1.0), 0.50, 0.70, false)
	var m_cap: StandardMaterial3D = _make_mat(Color(0.72, 0.76, 0.78, 1.0), 0.30, 0.85, false)

	_add_cyl(_intact_root, 0.34, 0.34, 1.04, Vector3(0.0, 0.52, 0.0), m_red, 12)
	# Jalur amaran kuning tengah
	_add_cyl(_intact_root, 0.347, 0.347, 0.18, Vector3(0.0, 0.56, 0.0), m_stripe, 12)
	# Gelung keluli peneguh
	for ry: float in [0.06, 0.34, 0.72, 1.01]:
		_add_cyl(_intact_root, 0.362, 0.362, 0.055, Vector3(0.0, ry, 0.0), m_rim, 12)
	# Dua penutup atas
	_add_cyl(_intact_root, 0.065, 0.065, 0.05, Vector3(-0.12, 1.055, 0.06), m_cap, 8)
	_add_cyl(_intact_root, 0.042, 0.042, 0.04, Vector3(0.14, 1.05, -0.09), m_cap, 8)

func _build_crate_model() -> void:
	var m_wood: StandardMaterial3D = _make_mat(Color(0.50, 0.36, 0.20, 1.0), 0.88, 0.03, true)
	var m_frame: StandardMaterial3D = _make_mat(Color(0.32, 0.23, 0.13, 1.0), 0.90, 0.05, true)
	var m_band: StandardMaterial3D = _make_mat(Color(0.24, 0.27, 0.25, 1.0), 0.55, 0.58, false)
	var m_stencil: StandardMaterial3D = _make_mat(
		Color(0.22, 0.78, 0.42, 1.0) if drop_kind == "medkit" else (Color(0.95, 0.76, 0.22, 1.0) if drop_kind == "ammo" else Color(0.68, 0.56, 0.36, 1.0)),
		0.62,
		0.06,
		false
	)

	# Badan utama kotak kayu
	_add_box(_intact_root, Vector3(0.90, 0.86, 0.90), Vector3(0.0, 0.48, 0.0), m_wood)
	# Bingkai penjuru & palang atas/bawah
	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.45, 0.45]:
			_add_box(_intact_root, Vector3(0.10, 0.96, 0.10), Vector3(sx, 0.48, sz), m_frame)
	for sy: float in [0.06, 0.90]:
		_add_box(_intact_root, Vector3(1.00, 0.11, 0.11), Vector3(0.0, sy, -0.45), m_frame)
		_add_box(_intact_root, Vector3(1.00, 0.11, 0.11), Vector3(0.0, sy, 0.45), m_frame)
		_add_box(_intact_root, Vector3(0.11, 0.11, 0.90), Vector3(-0.45, sy, 0.0), m_frame)
		_add_box(_intact_root, Vector3(0.11, 0.11, 0.90), Vector3(0.45, sy, 0.0), m_frame)
	# Jalur ikat logam + tanda bekalan sisi
	_add_box(_intact_root, Vector3(0.94, 0.05, 0.08), Vector3(0.0, 0.95, 0.0), m_band)
	_add_box(_intact_root, Vector3(0.28, 0.14, 0.03), Vector3(0.0, 0.48, 0.46), m_stencil)
	_add_box(_intact_root, Vector3(0.28, 0.14, 0.03), Vector3(0.0, 0.48, -0.46), m_stencil)

func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_flash(false)

	if _chain_timer > 0.0 and not is_destroyed:
		_chain_timer -= delta
		if _chain_timer <= 0.0:
			_chain_timer = -1.0
			_destroy_prop()

	if _vfx_timer > 0.0:
		_step_vfx(delta)

	if _pickup_orb != null and _pickup_orb.visible:
		_pickup_time += delta
		_pickup_orb.rotation.y += delta * 2.2
		_pickup_orb.position.y = 0.56 + sin(_pickup_time * 3.4) * 0.10
		var pl_list: Array[Node] = get_tree().get_nodes_in_group("player_body")
		if pl_list.size() > 0 and pl_list[0] is Node3D:
			var pl_node: Node3D = pl_list[0] as Node3D
			if pl_node.global_position.distance_to(global_position) <= 2.1:
				if pl_node.has_method("heal_and_refill"):
					if drop_kind == "medkit":
						pl_node.call("heal_and_refill", 40.0, 25.0, 0.0)
					elif drop_kind == "ammo":
						pl_node.call("heal_and_refill", 0.0, 0.0, 0.5)
				AudioManager.play_pickup()
				AudioManager.trigger_haptic(22)
				_pickup_orb.queue_free()
				_pickup_orb = null

func get_prop_kind() -> String:
	return prop_kind

func is_prop_destroyed() -> bool:
	return is_destroyed

func trigger_delayed_blast(delay_sec: float) -> void:
	if is_destroyed or _chain_timer >= 0.0:
		return
	_chain_timer = maxf(0.05, delay_sec)

func apply_damage(amount: float, _is_headshot: bool = false) -> bool:
	if is_destroyed:
		return false
	current_hp = maxf(0.0, current_hp - amount)
	_flash_timer = 0.08
	_set_flash(true)
	if current_hp <= 0.0:
		_destroy_prop()
		return true
	return false

func _destroy_prop() -> void:
	if is_destroyed:
		return
	is_destroyed = true
	_chain_timer = -1.0
	_set_flash(false)
	_intact_root.visible = false
	_col_shape.set_deferred("disabled", true)
	_clear_vfx()

	var boom_pos: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
	prop_destroyed.emit(self, prop_kind, boom_pos)

	if prop_kind == "explosive_barrel":
		_spawn_barrel_explosion(boom_pos)
	else:
		_spawn_crate_break()

func _spawn_barrel_explosion(boom_pos: Vector3) -> void:
	_vfx_duration = 1.25
	_vfx_timer = _vfx_duration
	AudioManager.play_explosion()
	AudioManager.trigger_haptic(95)

	_core_sphere = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.90
	sm.height = 1.80
	sm.radial_segments = 12
	sm.rings = 8
	_core_sphere.mesh = sm
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.56, 0.14, 0.95)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_sphere.material_override = cmat
	_core_sphere.position = Vector3(0.0, 0.55, 0.0)
	_vfx_root.add_child(_core_sphere)

	_blast_light = OmniLight3D.new()
	_blast_light.light_color = Color(1.0, 0.68, 0.25, 1.0)
	_blast_light.light_energy = 9.0
	_blast_light.omni_range = 16.0
	_blast_light.position = Vector3(0.0, 0.9, 0.0)
	_vfx_root.add_child(_blast_light)

	for _i: int in range(6):
		var puff: MeshInstance3D = MeshInstance3D.new()
		var pm: SphereMesh = SphereMesh.new()
		pm.radius = 0.72 + _rng.randf() * 0.45
		pm.height = pm.radius * 2.0
		pm.radial_segments = 10
		pm.rings = 6
		puff.mesh = pm
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = Color(0.18, 0.16, 0.15, 0.85)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = pmat
		puff.position = Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(0.35, 1.65), _rng.randf_range(-1.2, 1.2))
		_vfx_root.add_child(puff)
		_smoke_puffs.append(puff)

	# Serpihan logam hangus kecil
	var shard_mat: StandardMaterial3D = _make_mat(Color(0.20, 0.16, 0.14, 1.0), 0.75, 0.55, false)
	for _j: int in range(5):
		var sh: MeshInstance3D = _add_box(_vfx_root, Vector3(0.24, 0.06, 0.22), Vector3(0.0, 0.55, 0.0), shard_mat)
		_debris_items.append({
			"mesh": sh,
			"vel": Vector3(_rng.randf_range(-5.5, 5.5), _rng.randf_range(4.0, 8.2), _rng.randf_range(-5.5, 5.5)),
			"spin": Vector3(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0))
		})

	# Kerosakan radial 7.5m pada sasaran / musuh + tindak balas berantai pada tong/kotak jiran
	var blast_radius: float = 7.5
	var max_dmg: float = 130.0
	var targets: Array[Node] = get_tree().get_nodes_in_group("aim_target")
	for node: Node in targets:
		if not (node is Node3D):
			continue
		var tn: Node3D = node as Node3D
		if tn.has_method("is_target_alive") and not bool(tn.call("is_target_alive")):
			continue
		var t_pt: Vector3 = tn.global_position + Vector3(0.0, 1.0, 0.0)
		var d: float = boom_pos.distance_to(t_pt)
		if d <= blast_radius and _has_blast_los(boom_pos, t_pt):
			var dmg: float = max_dmg * clampf(1.0 - (d / blast_radius) * 0.72, 0.25, 1.0)
			var killed_t: bool = false
			if tn.has_method("apply_damage"):
				killed_t = bool(tn.call("apply_damage", dmg, false))
			var players_h: Array[Node] = get_tree().get_nodes_in_group("player_body")
			if players_h.size() > 0 and players_h[0].has_method("report_external_hit"):
				players_h[0].call("report_external_hit", false, killed_t, dmg, t_pt)

	# Bunyi letupan tong menarik perhatian musuh dalam radius 42m
	var alert_list: Array[Node] = get_tree().get_nodes_in_group("target_enemy")
	for an: Node in alert_list:
		if an.has_method("on_sound_heard"):
			an.call("on_sound_heard", boom_pos, 42.0)

	# Tindak balas berantai pada prop lain (dengan sela masa 0.14s elak gelung rekursi)
	var props: Array[Node] = get_tree().get_nodes_in_group("destructible_prop_root")
	for pn: Node in props:
		if pn == self or not (pn is Node3D):
			continue
		var other: Node3D = pn as Node3D
		if other.has_method("is_prop_destroyed") and bool(other.call("is_prop_destroyed")):
			continue
		var o_pt: Vector3 = other.global_position + Vector3(0.0, 0.55, 0.0)
		var od: float = boom_pos.distance_to(o_pt)
		if od <= blast_radius * 0.90 and _has_blast_los(boom_pos, o_pt):
			if other.has_method("get_prop_kind") and str(other.call("get_prop_kind")) == "explosive_barrel":
				if other.has_method("trigger_delayed_blast"):
					other.call("trigger_delayed_blast", 0.14 + _rng.randf() * 0.08)
			elif other.has_method("apply_damage"):
				other.call("apply_damage", 80.0, false)

	# Gegaran kamera & kerosakan ringan jika pemain berada sangat dekat
	var players: Array[Node] = get_tree().get_nodes_in_group("player_body")
	for pnode: Node in players:
		if not (pnode is Node3D):
			continue
		var p3d: Node3D = pnode as Node3D
		var p_pos: Vector3 = p3d.global_position + Vector3(0.0, 1.1, 0.0)
		var pd: float = boom_pos.distance_to(p_pos)
		if pd < 16.0 and p3d.has_method("add_screen_shake"):
			p3d.call("add_screen_shake", clampf((1.0 - pd / 16.0) * 0.95, 0.14, 0.95))
		if pd < 4.8 and _has_blast_los(boom_pos, p_pos) and p3d.has_method("take_damage"):
			p3d.call("take_damage", (1.0 - pd / 4.8) * 34.0)

func _spawn_crate_break() -> void:
	_vfx_duration = 1.45
	_vfx_timer = _vfx_duration
	AudioManager.play_crate_break()
	AudioManager.trigger_haptic(28)

	var plank_mat: StandardMaterial3D = _make_mat(Color(0.52, 0.37, 0.21, 1.0), 0.88, 0.03, false)
	for _i: int in range(6):
		var plank: MeshInstance3D = _add_box(_vfx_root, Vector3(0.46, 0.07, 0.14), Vector3(_rng.randf_range(-0.2, 0.2), 0.50, _rng.randf_range(-0.2, 0.2)), plank_mat)
		_debris_items.append({
			"mesh": plank,
			"vel": Vector3(_rng.randf_range(-3.6, 3.6), _rng.randf_range(2.6, 5.2), _rng.randf_range(-3.6, 3.6)),
			"spin": Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-7.0, 7.0), _rng.randf_range(-7.0, 7.0))
		})

	if drop_kind != "none":
		var orb_col: Color = Color(0.24, 0.92, 0.48, 1.0) if drop_kind == "medkit" else Color(0.98, 0.80, 0.24, 1.0)
		var orb_mat: StandardMaterial3D = StandardMaterial3D.new()
		orb_mat.albedo_color = orb_col
		orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pickup_orb = _add_box(self, Vector3(0.32, 0.26, 0.32), Vector3(0.0, 0.56, 0.0), orb_mat)
		_pickup_time = 0.0
		supply_dropped.emit(drop_kind, global_position + Vector3(0.0, 0.56, 0.0))

func _step_vfx(delta: float) -> void:
	_vfx_timer -= delta
	var t_norm: float = clampf(_vfx_timer / maxf(0.01, _vfx_duration), 0.0, 1.0)

	if _core_sphere != null:
		_core_sphere.scale = Vector3.ONE * (1.0 + (1.0 - t_norm) * 3.1)
		var cm: StandardMaterial3D = _core_sphere.material_override as StandardMaterial3D
		if cm != null:
			cm.albedo_color.a = clampf(t_norm * 1.5, 0.0, 1.0)
	if _blast_light != null:
		_blast_light.light_energy = 9.0 * t_norm * t_norm
	for p: MeshInstance3D in _smoke_puffs:
		p.position.y += delta * 1.25
		p.scale = Vector3.ONE * (1.0 + (1.0 - t_norm) * 1.1)
		var pm: StandardMaterial3D = p.material_override as StandardMaterial3D
		if pm != null:
			pm.albedo_color.a = 0.78 * t_norm

	for d: Dictionary in _debris_items:
		var mi: MeshInstance3D = d["mesh"] as MeshInstance3D
		var vel: Vector3 = d["vel"] as Vector3
		var spin: Vector3 = d["spin"] as Vector3
		vel.y -= 16.5 * delta
		mi.position += vel * delta
		if mi.position.y < 0.05:
			mi.position.y = 0.05
			vel.y = absf(vel.y) * 0.25
			vel.x *= 0.65
			vel.z *= 0.65
		mi.rotation += spin * delta
		d["vel"] = vel
		mi.scale = Vector3.ONE * clampf(t_norm * 1.4, 0.05, 1.0)

	if _vfx_timer <= 0.0:
		_clear_vfx()

func _clear_vfx() -> void:
	for c: Node in _vfx_root.get_children():
		c.queue_free()
	_debris_items.clear()
	_smoke_puffs.clear()
	_core_sphere = null
	_blast_light = null
	_vfx_timer = 0.0

func reset_prop() -> void:
	_clear_vfx()
	if _pickup_orb != null:
		_pickup_orb.queue_free()
		_pickup_orb = null
	current_hp = max_hp
	is_destroyed = false
	_chain_timer = -1.0
	_flash_timer = 0.0
	_set_flash(false)
	_intact_root.visible = true
	_col_shape.set_deferred("disabled", false)

func _has_blast_los(from_p: Vector3, to_p: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty()

func _set_flash(active: bool) -> void:
	for i: int in range(_flash_mats.size()):
		var m: StandardMaterial3D = _flash_mats[i]
		if active:
			m.albedo_color = Color(1.0, 0.90, 0.68, 1.0)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.48, 0.14, 1.0)
			m.emission_energy_multiplier = 0.75
		else:
			m.albedo_color = _base_colors[i]
			m.emission_enabled = false

func _make_mat(col: Color, rough: float, metal: float, track: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if track:
		_flash_mats.append(m)
		_base_colors.append(col)
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
