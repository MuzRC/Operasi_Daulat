extends Node3D

# Sasaran Ujian Lapang Sasar — Operasi Daulat (Fasa 3A)
# Menyediakan hitbox badan & kepala berasingan, flash tindak balas,
# pergerakan strafe opsyenal, jatuh & hidup semula automatik.

signal defeated(dummy_node: Node3D)

var max_hp: float = 100.0
var current_hp: float = 100.0
var is_alive: bool = true
var strafe_enabled: bool = false
var strafe_range: float = 2.6
var strafe_speed: float = 1.65
var target_label: String = "SASARAN"

var _base_pos: Vector3 = Vector3.ZERO
var _strafe_phase: float = 0.0
var _respawn_timer: float = 0.0
var _flash_timer: float = 0.0
var _fall_progress: float = 0.0
var _stun_timer: float = 0.0
var _stun_ring: MeshInstance3D

var _pivot: Node3D
var _body_col: StaticBody3D
var _head_col: StaticBody3D
var _body_shape: CollisionShape3D
var _head_shape: CollisionShape3D
var _flash_mats: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _hp_fill_mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("aim_target")
	add_to_group("target_enemy")
	_base_pos = position
	_build_visual_and_hitboxes()
	_reset_state()

func configure_target(p_hp: float, p_strafe: bool, p_range: float, p_speed: float, p_phase: float, p_label: String) -> void:
	max_hp = maxf(20.0, p_hp)
	current_hp = max_hp
	strafe_enabled = p_strafe
	strafe_range = p_range
	strafe_speed = p_speed
	_strafe_phase = p_phase
	target_label = p_label

func _build_visual_and_hitboxes() -> void:
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	# Tapak logam statik pada lantai
	var base_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.21, 0.22, 1.0), 0.72, 0.35, false)
	var base_mesh: MeshInstance3D = MeshInstance3D.new()
	var base_box: BoxMesh = BoxMesh.new()
	base_box.size = Vector3(0.75, 0.08, 0.65)
	base_mesh.mesh = base_box
	base_mesh.material_override = base_mat
	base_mesh.position = Vector3(0.0, 0.04, 0.0)
	add_child(base_mesh)

	# Tiang kaki
	var leg_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.27, 0.26, 1.0), 0.75, 0.2, true)
	for sx: float in [-0.14, 0.14]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lb: BoxMesh = BoxMesh.new()
		lb.size = Vector3(0.14, 0.74, 0.14)
		leg.mesh = lb
		leg.material_override = leg_mat
		leg.position = Vector3(sx, 0.42, 0.0)
		_pivot.add_child(leg)

	# Badan & vest taktikal low-poly
	var vest_mat: StandardMaterial3D = _make_mat(Color(0.25, 0.34, 0.29, 1.0), 0.78, 0.08, true)
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tb: BoxMesh = BoxMesh.new()
	tb.size = Vector3(0.56, 0.66, 0.28)
	torso.mesh = tb
	torso.material_override = vest_mat
	torso.position = Vector3(0.0, 1.12, 0.0)
	_pivot.add_child(torso)

	# Papan sasaran dada oren/kuning untuk keterlihatan jelas
	var bull_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.62, 0.18, 1.0), 0.5, 0.05, true)
	var plate: MeshInstance3D = MeshInstance3D.new()
	var pb: BoxMesh = BoxMesh.new()
	pb.size = Vector3(0.32, 0.36, 0.05)
	plate.mesh = pb
	plate.material_override = bull_mat
	plate.position = Vector3(0.0, 1.15, 0.155)
	_pivot.add_child(plate)

	# Bahu sisi
	for sx: float in [-0.36, 0.36]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		var ab: BoxMesh = BoxMesh.new()
		ab.size = Vector3(0.14, 0.50, 0.16)
		arm.mesh = ab
		arm.material_override = leg_mat
		arm.position = Vector3(sx, 1.12, 0.0)
		_pivot.add_child(arm)

	# Kepala & topi keledar
	var head_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.27, 0.24, 1.0), 0.48, 0.08, true)
	var head: MeshInstance3D = MeshInstance3D.new()
	var hb: BoxMesh = BoxMesh.new()
	hb.size = Vector3(0.28, 0.28, 0.28)
	head.mesh = hb
	head.material_override = head_mat
	head.position = Vector3(0.0, 1.63, 0.0)
	_pivot.add_child(head)

	var helm_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.20, 0.19, 1.0), 0.65, 0.2, false)
	var helm: MeshInstance3D = MeshInstance3D.new()
	var hmb: BoxMesh = BoxMesh.new()
	hmb.size = Vector3(0.33, 0.12, 0.33)
	helm.mesh = hmb
	helm.material_override = helm_mat
	helm.position = Vector3(0.0, 1.78, -0.01)
	_pivot.add_child(helm)

	# Jalur HP ringkas di atas kepala
	var hp_bg_mat: StandardMaterial3D = _make_mat(Color(0.07, 0.09, 0.09, 1.0), 0.9, 0.0, false)
	var hp_bg: MeshInstance3D = MeshInstance3D.new()
	var hp_bg_box: BoxMesh = BoxMesh.new()
	hp_bg_box.size = Vector3(0.62, 0.07, 0.03)
	hp_bg.mesh = hp_bg_box
	hp_bg.material_override = hp_bg_mat
	hp_bg.position = Vector3(0.0, 2.02, 0.0)
	_pivot.add_child(hp_bg)

	var hp_fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	hp_fill_mat.albedo_color = Color(0.28, 0.88, 0.48, 1.0)
	hp_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_fill_mesh = MeshInstance3D.new()
	var hp_fill_box: BoxMesh = BoxMesh.new()
	hp_fill_box.size = Vector3(0.58, 0.045, 0.04)
	_hp_fill_mesh.mesh = hp_fill_box
	_hp_fill_mesh.material_override = hp_fill_mat
	_hp_fill_mesh.position = Vector3(0.0, 2.02, 0.006)
	_pivot.add_child(_hp_fill_mesh)

	# Gegelung pening kuning apabila terkena Flashbang
	var stun_mat: StandardMaterial3D = StandardMaterial3D.new()
	stun_mat.albedo_color = Color(1.0, 0.90, 0.25, 1.0)
	stun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stun_ring = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.28
	torus.rings = 14
	torus.ring_segments = 8
	_stun_ring.mesh = torus
	_stun_ring.material_override = stun_mat
	_stun_ring.position = Vector3(0.0, 2.22, 0.0)
	_stun_ring.visible = false
	_pivot.add_child(_stun_ring)

	# Hitbox Badan (Layer 3 -> bit value 4)
	_body_col = StaticBody3D.new()
	_body_col.collision_layer = 4
	_body_col.collision_mask = 0
	_body_col.add_to_group("hitbox_body")
	_body_col.add_to_group("target_enemy")
	_body_col.set_meta("target_root", self)
	_body_shape = CollisionShape3D.new()
	var body_cs: BoxShape3D = BoxShape3D.new()
	body_cs.size = Vector3(0.76, 1.38, 0.34)
	_body_shape.shape = body_cs
	_body_shape.position = Vector3(0.0, 0.78, 0.0)
	_body_col.add_child(_body_shape)
	_pivot.add_child(_body_col)

	# Hitbox Kepala (Layer 3 -> bit value 4)
	_head_col = StaticBody3D.new()
	_head_col.collision_layer = 4
	_head_col.collision_mask = 0
	_head_col.add_to_group("hitbox_head")
	_head_col.add_to_group("target_enemy")
	_head_col.set_meta("target_root", self)
	_head_shape = CollisionShape3D.new()
	var head_cs: BoxShape3D = BoxShape3D.new()
	head_cs.size = Vector3(0.36, 0.36, 0.36)
	_head_shape.shape = head_cs
	_head_shape.position = Vector3(0.0, 1.66, 0.0)
	_head_col.add_child(_head_shape)
	_pivot.add_child(_head_col)

func _make_mat(col: Color, rough: float, metal: float, track_flash: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if track_flash:
		_flash_mats.append(m)
		_base_colors.append(col)
	return m

func _process(delta: float) -> void:
	if _stun_timer > 0.0 and is_alive:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		if _stun_ring != null:
			_stun_ring.visible = _stun_timer > 0.0
			_stun_ring.rotation.y += delta * 6.5
		_pivot.rotation.z = sin(_stun_timer * 14.0) * 0.09
		if _stun_timer <= 0.0:
			_pivot.rotation.z = 0.0
	elif strafe_enabled and is_alive:
		_strafe_phase += delta * strafe_speed
		position.x = _base_pos.x + sin(_strafe_phase) * strafe_range

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_flash(false)

	if not is_alive:
		_fall_progress = minf(1.0, _fall_progress + delta * 6.5)
		_pivot.rotation.x = lerpf(0.0, -1.48, _fall_progress)
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_reset_state()

func get_aim_point() -> Vector3:
	return _pivot.global_position + Vector3(0.0, 1.28, 0.0)

func is_target_alive() -> bool:
	return is_alive

func apply_stun(duration: float) -> void:
	if not is_alive:
		return
	_stun_timer = maxf(_stun_timer, duration)
	if _stun_ring != null:
		_stun_ring.visible = true

func apply_damage(amount: float, _is_headshot: bool) -> bool:
	if not is_alive:
		return false
	current_hp = maxf(0.0, current_hp - amount)
	_flash_timer = 0.09
	_set_flash(true)
	_update_hp_bar()
	if current_hp <= 0.0:
		is_alive = false
		_respawn_timer = 2.6
		_fall_progress = 0.0
		_body_shape.disabled = true
		_head_shape.disabled = true
		_hp_fill_mesh.visible = false
		defeated.emit(self)
		return true
	return false

func _set_flash(active: bool) -> void:
	for i: int in range(_flash_mats.size()):
		var m: StandardMaterial3D = _flash_mats[i]
		if active:
			m.albedo_color = Color(1.0, 0.92, 0.72, 1.0)
			m.emission_enabled = true
			m.emission = Color(0.95, 0.45, 0.15, 1.0)
			m.emission_energy_multiplier = 0.7
		else:
			m.albedo_color = _base_colors[i]
			m.emission_enabled = false

func _update_hp_bar() -> void:
	var ratio: float = clampf(current_hp / maxf(1.0, max_hp), 0.02, 1.0)
	_hp_fill_mesh.scale.x = ratio
	_hp_fill_mesh.position.x = -0.29 * (1.0 - ratio)
	var mat: StandardMaterial3D = _hp_fill_mesh.material_override as StandardMaterial3D
	if mat != null:
		if ratio > 0.55:
			mat.albedo_color = Color(0.28, 0.88, 0.48, 1.0)
		elif ratio > 0.28:
			mat.albedo_color = Color(0.96, 0.76, 0.24, 1.0)
		else:
			mat.albedo_color = Color(0.94, 0.28, 0.26, 1.0)

func _reset_state() -> void:
	current_hp = max_hp
	is_alive = true
	_fall_progress = 0.0
	_stun_timer = 0.0
	_pivot.rotation.x = 0.0
	_pivot.rotation.z = 0.0
	if _stun_ring != null:
		_stun_ring.visible = false
	_body_shape.disabled = false
	_head_shape.disabled = false
	_hp_fill_mesh.visible = true
	_set_flash(false)
	_update_hp_bar()
