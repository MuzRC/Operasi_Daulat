extends CharacterBody3D

# AI Musuh Taktikal (5 Peranan) — Operasi Daulat (Fasa 4B)
# Peranan:
#   - "guard"    : Pengawal — ronda waypoint, berlindung/strafe & tembak berjujukan.
#   - "rusher"   : Rusher (Shotgun) — laju, menyerbu dari sisi & tembak jarak dekat.
#   - "sniper"   : Sniper — pancaran laser merah amaran sebelum tembakan tepat berkuasa tinggi.
#   - "radio_op" : Operator Radio — antena & gelung panggilan bantuan jika tidak dijatuhkan awal.
#   - "heavy"    : Perisai Berat — perisai hadapan kurangkan kerosakan (serang sisi/kepala/bom!).

signal enemy_defeated(enemy_node: Node3D, role: String, is_vip: bool, world_pos: Vector3)
signal enemy_alerted(enemy_node: Node3D, alert_pos: Vector3)
signal reinforcement_requested(caller_node: Node3D, spawn_near: Vector3)
signal laser_lock_state(enemy_node: Node3D, is_locking: bool)

const GRAVITY: float = 20.0
const STATE_PATROL: int = 0
const STATE_INVESTIGATE: int = 1
const STATE_COMBAT: int = 2
const STATE_CALL_BACKUP: int = 3

var enemy_role: String = "guard"
var is_vip: bool = false
var is_alive: bool = true
var max_hp: float = 100.0
var current_hp: float = 100.0

var _state: int = STATE_PATROL
var _target_player: Node3D = null
var _alert_pos: Vector3 = Vector3.ZERO
var _last_seen_pos: Vector3 = Vector3.ZERO
var _has_seen_player: bool = false
var _sight_range: float = 42.0
var _attack_range: float = 34.0
var _move_speed: float = 3.2
var _fire_damage: float = 9.0
var _fire_cooldown_base: float = 1.15
var _burst_shots: int = 2
var _pellets: int = 1
var _spread_deg: float = 3.8
var _flank_dir: float = 1.0

var _waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _wp_wait: float = 0.0
var _fire_timer: float = 0.8
var _strafe_timer: float = 1.5
var _strafe_sign: float = 1.0
var _alert_forget_timer: float = 0.0

# Mekanik khusus peranan
var _sniper_aim_timer: float = 0.0
var _sniper_lock_duration: float = 1.15
var _sniper_laser_active: bool = false
var _radio_cooldown: float = 10.5
var _radio_cast_timer: float = 0.0
var _radio_cast_duration: float = 3.2
var _backup_calls_left: int = 2

# Stun / visual / animasi
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _walk_anim_t: float = 0.0
var _fall_progress: float = 0.0
var _tracer_timer: float = 0.0
var _muzzle_timer: float = 0.0
var _body_col_disabled: bool = false
var _last_hit_headshot: bool = false

# Nod visual & hitbox
var _visual_root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_pivot: Node3D
var _muzzle_point: Node3D
var _muzzle_flash: MeshInstance3D
var _body_col: StaticBody3D
var _head_col: StaticBody3D
var _body_shape: CollisionShape3D
var _head_shape: CollisionShape3D
var _hp_fill_mesh: MeshInstance3D
var _stun_ring: MeshInstance3D
var _radio_ring: MeshInstance3D
var _laser_beam: MeshInstance3D
var _laser_mat: StandardMaterial3D
var _tracer_mesh: MeshInstance3D
var _tracer_mat: StandardMaterial3D
var _flash_mats: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_flank_dir = -1.0 if _rng.randf() < 0.5 else 1.0
	_strafe_sign = _flank_dir
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.30
	floor_max_angle = deg_to_rad(45.0)
	add_to_group("aim_target")
	add_to_group("target_enemy")
	_apply_role_stats()
	_build_body_collision()
	_build_visual_rig()
	_update_hp_bar()

func configure_enemy(p_role: String, p_waypoints: Array[Vector3] = [], p_start_alert: bool = false, p_is_vip: bool = false) -> void:
	enemy_role = p_role if p_role in ["guard", "rusher", "sniper", "radio_op", "heavy"] else "guard"
	_waypoints = p_waypoints.duplicate()
	is_vip = p_is_vip
	if p_start_alert:
		_state = STATE_COMBAT
		_has_seen_player = true

func _apply_role_stats() -> void:
	if enemy_role == "rusher":
		max_hp = 85.0
		_move_speed = 5.45
		_sight_range = 34.0
		_attack_range = 13.5
		_fire_damage = 5.0
		_pellets = 4
		_burst_shots = 1
		_fire_cooldown_base = 1.45
		_spread_deg = 8.5
	elif enemy_role == "sniper":
		max_hp = 78.0
		_move_speed = 2.6
		_sight_range = 68.0
		_attack_range = 64.0
		_fire_damage = 28.0
		_pellets = 1
		_burst_shots = 1
		_fire_cooldown_base = 2.65
		_spread_deg = 1.2
	elif enemy_role == "radio_op":
		max_hp = 92.0
		_move_speed = 3.55
		_sight_range = 40.0
		_attack_range = 30.0
		_fire_damage = 7.5
		_pellets = 1
		_burst_shots = 2
		_fire_cooldown_base = 1.40
		_spread_deg = 4.6
	elif enemy_role == "heavy":
		max_hp = 235.0
		_move_speed = 2.25
		_sight_range = 38.0
		_attack_range = 30.0
		_fire_damage = 8.5
		_pellets = 1
		_burst_shots = 3
		_fire_cooldown_base = 1.15
		_spread_deg = 4.2
	else:
		max_hp = 100.0
		_move_speed = 3.35
		_sight_range = 40.0
		_attack_range = 32.0
		_fire_damage = 8.5
		_pellets = 1
		_burst_shots = 2
		_fire_cooldown_base = 1.35
		_spread_deg = 4.0

	if is_vip:
		max_hp *= 1.55
		_fire_damage *= 1.20
	current_hp = max_hp

func _build_body_collision() -> void:
	var nav_col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.44 if enemy_role == "heavy" else 0.34
	cap.height = 1.88 if enemy_role == "heavy" else 1.76
	nav_col.shape = cap
	nav_col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(nav_col)

func _build_visual_rig() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var sc: float = 1.14 if enemy_role == "heavy" else (1.06 if is_vip else 1.0)
	_visual_root.scale = Vector3.ONE * sc

	var suit_col: Color = Color(0.24, 0.28, 0.26, 1.0)
	var vest_col: Color = Color(0.16, 0.18, 0.19, 1.0)
	var helm_col: Color = Color(0.15, 0.17, 0.18, 1.0)
	var accent_col: Color = Color(0.84, 0.26, 0.22, 1.0)

	if enemy_role == "rusher":
		suit_col = Color(0.32, 0.18, 0.16, 1.0)
		vest_col = Color(0.20, 0.12, 0.12, 1.0)
		accent_col = Color(0.98, 0.48, 0.14, 1.0)
	elif enemy_role == "sniper":
		suit_col = Color(0.22, 0.26, 0.20, 1.0)
		vest_col = Color(0.14, 0.20, 0.14, 1.0)
		helm_col = Color(0.18, 0.24, 0.16, 1.0)
		accent_col = Color(0.98, 0.18, 0.18, 1.0)
	elif enemy_role == "radio_op":
		suit_col = Color(0.22, 0.28, 0.32, 1.0)
		vest_col = Color(0.16, 0.20, 0.24, 1.0)
		accent_col = Color(0.98, 0.80, 0.20, 1.0)
	elif enemy_role == "heavy":
		suit_col = Color(0.18, 0.20, 0.22, 1.0)
		vest_col = Color(0.12, 0.14, 0.16, 1.0)
		helm_col = Color(0.22, 0.24, 0.26, 1.0)
		accent_col = Color(0.94, 0.56, 0.16, 1.0)

	var m_suit: StandardMaterial3D = _make_mat(suit_col, 0.82, 0.10, true)
	var m_vest: StandardMaterial3D = _make_mat(vest_col, 0.65, 0.28, true)
	var m_helm: StandardMaterial3D = _make_mat(helm_col, 0.55, 0.42, true)
	var m_accent: StandardMaterial3D = _make_mat(accent_col, 0.42, 0.22, true)
	var m_skin: StandardMaterial3D = _make_mat(Color(0.58, 0.46, 0.36, 1.0), 0.78, 0.04, true)
	var m_gun: StandardMaterial3D = _make_mat(Color(0.12, 0.13, 0.15, 1.0), 0.42, 0.72, false)

	# Kaki beranimasi
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.14, 0.76, 0.0)
	_visual_root.add_child(_leg_l)
	_add_box(_leg_l, Vector3(0.18, 0.72, 0.20), Vector3(0.0, -0.36, 0.0), m_suit)
	_add_box(_leg_l, Vector3(0.19, 0.14, 0.27), Vector3(0.0, -0.69, -0.04), m_vest)

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.14, 0.76, 0.0)
	_visual_root.add_child(_leg_r)
	_add_box(_leg_r, Vector3(0.18, 0.72, 0.20), Vector3(0.0, -0.36, 0.0), m_suit)
	_add_box(_leg_r, Vector3(0.19, 0.14, 0.27), Vector3(0.0, -0.69, -0.04), m_vest)

	# Badan & vest taktikal (hadap -Z secara standard Godot)
	var torso_w: float = 0.62 if enemy_role == "heavy" else 0.50
	_add_box(_visual_root, Vector3(torso_w, 0.66, 0.30), Vector3(0.0, 1.12, 0.0), m_suit)
	_add_box(_visual_root, Vector3(torso_w + 0.06, 0.52, 0.36), Vector3(0.0, 1.14, 0.0), m_vest)
	_add_box(_visual_root, Vector3(torso_w * 0.62, 0.10, 0.05), Vector3(0.0, 1.24, -0.19), m_accent)

	# Shoulder pads khas Heavy
	if enemy_role == "heavy":
		_add_box(_visual_root, Vector3(0.22, 0.26, 0.34), Vector3(-0.41, 1.32, 0.0), m_helm)
		_add_box(_visual_root, Vector3(0.22, 0.26, 0.34), Vector3(0.41, 1.32, 0.0), m_helm)
		# Pek peluru belakang (titik lemah visual!)
		_add_box(_visual_root, Vector3(0.38, 0.42, 0.20), Vector3(0.0, 1.16, 0.24), m_accent)

	# Pek radio & antena khas Operator Radio
	if enemy_role == "radio_op":
		_add_box(_visual_root, Vector3(0.34, 0.42, 0.18), Vector3(0.0, 1.18, 0.22), m_vest)
		_add_cyl(_visual_root, 0.015, 0.020, 0.92, Vector3(0.11, 1.72, 0.22), m_gun, 6)
		var tip_m: StandardMaterial3D = StandardMaterial3D.new()
		tip_m.albedo_color = Color(1.0, 0.85, 0.20, 1.0)
		tip_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_add_box(_visual_root, Vector3(0.06, 0.06, 0.06), Vector3(0.11, 2.20, 0.22), tip_m)

	# Kepala & topi keledar
	_add_box(_visual_root, Vector3(0.28, 0.28, 0.28), Vector3(0.0, 1.61, 0.0), m_skin)
	_add_box(_visual_root, Vector3(0.34, 0.16, 0.35), Vector3(0.0, 1.73, 0.01), m_helm)
	if enemy_role == "heavy":
		var vis_m: StandardMaterial3D = StandardMaterial3D.new()
		vis_m.albedo_color = Color(0.95, 0.44, 0.14, 1.0)
		vis_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_add_box(_visual_root, Vector3(0.28, 0.10, 0.06), Vector3(0.0, 1.63, -0.155), vis_m)
	elif enemy_role == "sniper":
		# Tudung ghillie/selendang sniper & goggle merah
		_add_box(_visual_root, Vector3(0.38, 0.14, 0.38), Vector3(0.0, 1.48, 0.0), m_accent)
		var goggles: StandardMaterial3D = StandardMaterial3D.new()
		goggles.albedo_color = Color(0.98, 0.18, 0.16, 1.0)
		goggles.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_add_box(_visual_root, Vector3(0.20, 0.07, 0.05), Vector3(0.0, 1.63, -0.15), goggles)
	if is_vip:
		var vip_m: StandardMaterial3D = StandardMaterial3D.new()
		vip_m.albedo_color = Color(0.98, 0.80, 0.22, 1.0)
		vip_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_add_box(_visual_root, Vector3(0.18, 0.08, 0.18), Vector3(0.0, 1.88, 0.0), vip_m)

	# Lengan & senjata musuh menghadap -Z
	_arm_pivot = Node3D.new()
	_arm_pivot.position = Vector3(0.0, 1.24, -0.10)
	_visual_root.add_child(_arm_pivot)
	_add_box(_arm_pivot, Vector3(0.14, 0.14, 0.44), Vector3(0.26, -0.04, -0.18), m_suit)
	_add_box(_arm_pivot, Vector3(0.14, 0.14, 0.42), Vector3(-0.18, -0.06, -0.22), m_suit)
	var gun_len: float = 0.92 if enemy_role == "sniper" else (0.76 if enemy_role == "heavy" else 0.56)
	_add_box(_arm_pivot, Vector3(0.07, 0.10, gun_len), Vector3(0.18, -0.02, -gun_len * 0.5 - 0.12), m_gun)

	_muzzle_point = Node3D.new()
	_muzzle_point.position = Vector3(0.18, -0.02, -gun_len - 0.16)
	_arm_pivot.add_child(_muzzle_point)

	_muzzle_flash = MeshInstance3D.new()
	var mf_box: BoxMesh = BoxMesh.new()
	mf_box.size = Vector3(0.16, 0.16, 0.22)
	var mf_mat: StandardMaterial3D = StandardMaterial3D.new()
	mf_mat.albedo_color = Color(1.0, 0.78, 0.28, 1.0)
	mf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_flash.mesh = mf_box
	_muzzle_flash.material_override = mf_mat
	_muzzle_flash.visible = false
	_muzzle_point.add_child(_muzzle_flash)

	# Bar HP atas kepala
	var hp_bg_m: StandardMaterial3D = _make_mat(Color(0.06, 0.08, 0.08, 1.0), 0.9, 0.0, false)
	_add_box(_visual_root, Vector3(0.64, 0.07, 0.03), Vector3(0.0, 2.02, 0.0), hp_bg_m)
	var hp_fill_m: StandardMaterial3D = StandardMaterial3D.new()
	hp_fill_m.albedo_color = Color(0.92, 0.30, 0.26, 1.0)
	hp_fill_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_fill_mesh = _add_box(_visual_root, Vector3(0.60, 0.045, 0.04), Vector3(0.0, 2.02, 0.008), hp_fill_m)

	# Gegelung pening Flashbang
	var stun_m: StandardMaterial3D = StandardMaterial3D.new()
	stun_m.albedo_color = Color(1.0, 0.90, 0.24, 1.0)
	stun_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stun_ring = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.22
	tor.outer_radius = 0.28
	_stun_ring.mesh = tor
	_stun_ring.material_override = stun_m
	_stun_ring.position = Vector3(0.0, 2.22, 0.0)
	_stun_ring.visible = false
	_visual_root.add_child(_stun_ring)

	# Gelung panggilan bantuan Radio Op
	var rad_m: StandardMaterial3D = StandardMaterial3D.new()
	rad_m.albedo_color = Color(0.98, 0.80, 0.20, 0.92)
	rad_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_radio_ring = MeshInstance3D.new()
	var rtor: TorusMesh = TorusMesh.new()
	rtor.inner_radius = 0.42
	rtor.outer_radius = 0.50
	_radio_ring.mesh = rtor
	_radio_ring.material_override = rad_m
	_radio_ring.position = Vector3(0.0, 1.25, 0.0)
	_radio_ring.visible = false
	_visual_root.add_child(_radio_ring)

	# Pancaran Laser Merah Sniper (top-level ikut ruang dunia)
	_laser_beam = MeshInstance3D.new()
	_laser_beam.top_level = true
	var lb_box: BoxMesh = BoxMesh.new()
	lb_box.size = Vector3(0.032, 0.032, 1.0)
	_laser_mat = StandardMaterial3D.new()
	_laser_mat.albedo_color = Color(1.0, 0.14, 0.12, 0.85)
	_laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_beam.mesh = lb_box
	_laser_beam.material_override = _laser_mat
	_laser_beam.visible = false
	add_child(_laser_beam)

	# Tracer tembakan musuh (oren-merah)
	_tracer_mesh = MeshInstance3D.new()
	_tracer_mesh.top_level = true
	var tr_box: BoxMesh = BoxMesh.new()
	tr_box.size = Vector3(0.028, 0.028, 1.0)
	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.albedo_color = Color(1.0, 0.42, 0.22, 0.88)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mesh.mesh = tr_box
	_tracer_mesh.material_override = _tracer_mat
	_tracer_mesh.visible = false
	add_child(_tracer_mesh)

	# Hitbox Badan & Kepala berasingan pada Layer 3 (bit 4)
	_body_col = StaticBody3D.new()
	_body_col.collision_layer = 4
	_body_col.collision_mask = 0
	_body_col.add_to_group("hitbox_body")
	_body_col.add_to_group("target_enemy")
	_body_col.set_meta("target_root", self)
	_body_shape = CollisionShape3D.new()
	var bcs: BoxShape3D = BoxShape3D.new()
	bcs.size = Vector3(0.76 * sc, 1.40 * sc, 0.42 * sc)
	_body_shape.shape = bcs
	_body_shape.position = Vector3(0.0, 0.78 * sc, 0.0)
	_body_col.add_child(_body_shape)
	add_child(_body_col)

	_head_col = StaticBody3D.new()
	_head_col.collision_layer = 4
	_head_col.collision_mask = 0
	_head_col.add_to_group("hitbox_head")
	_head_col.add_to_group("target_enemy")
	_head_col.set_meta("target_root", self)
	_head_shape = CollisionShape3D.new()
	var hcs: BoxShape3D = BoxShape3D.new()
	hcs.size = Vector3(0.36 * sc, 0.36 * sc, 0.36 * sc)
	_head_shape.shape = hcs
	_head_shape.position = Vector3(0.0, 1.64 * sc, 0.0)
	_head_col.add_child(_head_shape)
	add_child(_head_col)

func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_flash(false)
	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0 and _muzzle_flash != null:
			_muzzle_flash.visible = false
	if _tracer_timer > 0.0:
		_tracer_timer -= delta
		if _tracer_timer <= 0.0 and _tracer_mesh != null:
			_tracer_mesh.visible = false

	if not is_alive:
		_fall_progress = minf(1.0, _fall_progress + delta * 5.2)
		_visual_root.rotation.x = lerpf(0.0, -1.48, _fall_progress)
		_set_sniper_laser(false, Vector3.ZERO)
		if _radio_ring != null:
			_radio_ring.visible = false
		velocity = Vector3.ZERO
		return

	# Cari rujukan pemain jika belum ada
	if _target_player == null or not is_instance_valid(_target_player):
		var players: Array[Node] = get_tree().get_nodes_in_group("player_body")
		if players.size() > 0 and players[0] is Node3D:
			_target_player = players[0] as Node3D

	# Graviti asas
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = maxf(velocity.y, -0.1)

	# Pengendalian stun Flashbang
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		_stun_ring.visible = _stun_timer > 0.0
		_stun_ring.rotation.y += delta * 7.0
		_visual_root.rotation.z = sin(_stun_timer * 14.0) * 0.10
		_set_sniper_laser(false, Vector3.ZERO)
		_radio_ring.visible = false
		_radio_cast_timer = 0.0
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
		move_and_slide()
		if _stun_timer <= 0.0:
			_visual_root.rotation.z = 0.0
			_stun_ring.visible = false
		return

	var can_see: bool = _check_can_see_player()
	if can_see and _target_player != null:
		_last_seen_pos = _target_player.global_position
		_alert_forget_timer = 7.5
		if _state != STATE_COMBAT and _state != STATE_CALL_BACKUP:
			_enter_combat(_last_seen_pos)
	else:
		_alert_forget_timer = maxf(0.0, _alert_forget_timer - delta)

	var desired_vel_xz: Vector3 = Vector3.ZERO
	if _state == STATE_PATROL:
		desired_vel_xz = _step_patrol(delta)
		_set_sniper_laser(false, Vector3.ZERO)
	elif _state == STATE_INVESTIGATE:
		desired_vel_xz = _step_investigate(delta)
		_set_sniper_laser(false, Vector3.ZERO)
	elif _state == STATE_CALL_BACKUP:
		desired_vel_xz = _step_call_backup(delta)
	else:
		desired_vel_xz = _step_combat(delta, can_see)

	# Elak bertindih sesama AI
	desired_vel_xz += _compute_separation()
	velocity.x = lerpf(velocity.x, desired_vel_xz.x, minf(1.0, delta * 7.0))
	velocity.z = lerpf(velocity.z, desired_vel_xz.z, minf(1.0, delta * 7.0))
	move_and_slide()
	_animate_legs(delta, Vector2(velocity.x, velocity.z).length())

func _step_patrol(delta: float) -> Vector3:
	if _waypoints.is_empty():
		return Vector3.ZERO
	var wp: Vector3 = _waypoints[_wp_idx]
	var to_wp: Vector3 = wp - global_position
	to_wp.y = 0.0
	if to_wp.length() < 0.85:
		_wp_wait -= delta
		if _wp_wait <= 0.0:
			_wp_idx = (_wp_idx + 1) % _waypoints.size()
			_wp_wait = _rng.randf_range(0.8, 1.8)
		return Vector3.ZERO
	var dir: Vector3 = to_wp.normalized()
	_face_direction(dir, delta, 4.5)
	return dir * (_move_speed * 0.55)

func _step_investigate(delta: float) -> Vector3:
	var to_pos: Vector3 = _alert_pos - global_position
	to_pos.y = 0.0
	if to_pos.length() < 1.6 or _alert_forget_timer <= 0.0:
		_state = STATE_PATROL
		return Vector3.ZERO
	var dir: Vector3 = to_pos.normalized()
	_face_direction(dir, delta, 6.0)
	return dir * (_move_speed * 0.82)

func _step_call_backup(delta: float) -> Vector3:
	_radio_cast_timer += delta
	_radio_ring.visible = true
	var pulse: float = 0.85 + absf(sin(_radio_cast_timer * 6.0)) * 0.55
	_radio_ring.scale = Vector3.ONE * pulse
	_radio_ring.rotation.y += delta * 5.0
	if _target_player != null:
		var face_p: Vector3 = _target_player.global_position - global_position
		face_p.y = 0.0
		if face_p.length() > 0.1:
			_face_direction(face_p.normalized(), delta, 6.5)
	if _radio_cast_timer >= _radio_cast_duration:
		_radio_ring.visible = false
		_radio_cast_timer = 0.0
		_backup_calls_left -= 1
		_radio_cooldown = 16.0
		_state = STATE_COMBAT
		reinforcement_requested.emit(self, global_position)
	return Vector3.ZERO

func _step_combat(delta: float, can_see: bool) -> Vector3:
	if _target_player == null:
		return Vector3.ZERO
	var to_p: Vector3 = _target_player.global_position - global_position
	var flat_to: Vector3 = Vector3(to_p.x, 0.0, to_p.z)
	var dist: float = flat_to.length()
	var dir_to: Vector3 = flat_to.normalized() if dist > 0.05 else Vector3.FORWARD
	var right_dir: Vector3 = Vector3(-dir_to.z, 0.0, dir_to.x)

	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = _rng.randf_range(1.2, 2.6)

	var move_dir: Vector3 = Vector3.ZERO
	if can_see:
		_face_direction(dir_to, delta, 8.5)
		if enemy_role == "rusher":
			# Rusher meluru menyerong mendekati pemain!
			if dist > 4.2:
				move_dir = (dir_to * 0.86 + right_dir * (_flank_dir * 0.48)).normalized()
			else:
				move_dir = right_dir * _strafe_sign * 0.8
		elif enemy_role == "sniper":
			if dist < 14.0:
				move_dir = -dir_to * 0.65
			else:
				move_dir = Vector3.ZERO
		elif enemy_role == "radio_op":
			_radio_cooldown = maxf(0.0, _radio_cooldown - delta)
			if _backup_calls_left > 0 and _radio_cooldown <= 0.0:
				_state = STATE_CALL_BACKUP
				_radio_cast_timer = 0.0
				return Vector3.ZERO
			if dist < 11.0:
				move_dir = (-dir_to * 0.72 + right_dir * _strafe_sign * 0.55).normalized()
			else:
				move_dir = right_dir * _strafe_sign * 0.5
		elif enemy_role == "heavy":
			if dist > 9.5:
				move_dir = (dir_to * 0.75 + right_dir * _strafe_sign * 0.25).normalized()
			else:
				move_dir = right_dir * _strafe_sign * 0.35
		else:
			if dist > 16.0:
				move_dir = (dir_to * 0.72 + right_dir * _strafe_sign * 0.45).normalized()
			elif dist < 6.5:
				move_dir = (-dir_to * 0.5 + right_dir * _strafe_sign * 0.7).normalized()
			else:
				move_dir = right_dir * _strafe_sign * 0.65

		# Pengendalian tembakan
		_fire_timer -= delta
		if enemy_role == "sniper":
			if dist <= _attack_range and _fire_timer <= 0.0:
				_sniper_aim_timer += delta
				var aim_tgt: Vector3 = _target_player.global_position + Vector3(0.0, 1.32, 0.0)
				_set_sniper_laser(true, aim_tgt)
				if _sniper_aim_timer >= _sniper_lock_duration:
					_fire_at_player()
					_sniper_aim_timer = 0.0
					_set_sniper_laser(false, Vector3.ZERO)
					_fire_timer = _fire_cooldown_base + _rng.randf_range(0.0, 0.6)
			else:
				_sniper_aim_timer = 0.0
				_set_sniper_laser(false, Vector3.ZERO)
		else:
			_set_sniper_laser(false, Vector3.ZERO)
			if dist <= _attack_range and _fire_timer <= 0.0:
				_fire_at_player()
				_fire_timer = _fire_cooldown_base + _rng.randf_range(-0.18, 0.35)
	else:
		_sniper_aim_timer = 0.0
		_set_sniper_laser(false, Vector3.ZERO)
		if _alert_forget_timer > 0.0:
			var to_last: Vector3 = _last_seen_pos - global_position
			to_last.y = 0.0
			if to_last.length() > 1.8:
				move_dir = to_last.normalized()
				_face_direction(move_dir, delta, 6.0)
		else:
			_state = STATE_PATROL

	return move_dir * _move_speed

func _fire_at_player() -> void:
	if _target_player == null or not is_instance_valid(_target_player):
		return
	if _muzzle_flash != null:
		_muzzle_flash.visible = true
		_muzzle_timer = 0.06
	var origin: Vector3 = _muzzle_point.global_position
	var target_pos: Vector3 = _target_player.global_position + Vector3(0.0, 1.25, 0.0)
	var dist: float = origin.distance_to(target_pos)
	var s_cat: String = "shotgun" if enemy_role == "rusher" else ("dmr" if enemy_role == "sniper" else ("battle_rifle" if enemy_role == "heavy" else "assault_rifle"))
	AudioManager.play_distant_shot(s_cat, dist)
	var base_dir: Vector3 = (target_pos - origin).normalized()
	var total_shots: int = _pellets * _burst_shots
	var hit_acc_scale: float = clampf(1.0 - (dist / 85.0) * 0.45, 0.35, 0.95)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var last_end: Vector3 = target_pos

	for _s: int in range(total_shots):
		var sp_rad: float = deg_to_rad(_spread_deg / hit_acc_scale)
		var jitter: Vector3 = Vector3(_rng.randf_range(-sp_rad, sp_rad), _rng.randf_range(-sp_rad, sp_rad) * 0.7, _rng.randf_range(-sp_rad, sp_rad))
		var shot_dir: Vector3 = (base_dir + jitter).normalized()
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + shot_dir * (dist + 6.0))
		# Semak dinding (layer 1) + badan pemain (layer 2) = bitmask 3
		q.collision_mask = 3
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			last_end = origin + shot_dir * minf(dist + 4.0, 50.0)
			continue
		last_end = hit.get("position", target_pos) as Vector3
		var col_var: Variant = hit.get("collider", null)
		if col_var is Node and (col_var as Node).is_in_group("player_body"):
			if (col_var as Node).has_method("take_damage"):
				(col_var as Node).call("take_damage", _fire_damage)

	_show_tracer(origin, last_end)

func _show_tracer(from_p: Vector3, to_p: Vector3) -> void:
	var diff: Vector3 = to_p - from_p
	var d: float = diff.length()
	if d < 0.2:
		return
	_tracer_mesh.global_position = (from_p + to_p) * 0.5
	var dir_n: Vector3 = diff / d
	var up_v: Vector3 = Vector3.FORWARD if absf(dir_n.dot(Vector3.UP)) > 0.98 else Vector3.UP
	_tracer_mesh.look_at(to_p, up_v)
	_tracer_mesh.scale = Vector3(1.0, 1.0, minf(d, 70.0))
	_tracer_mesh.visible = true
	_tracer_timer = 0.085

func _set_sniper_laser(active: bool, target_pt: Vector3) -> void:
	if active != _sniper_laser_active:
		_sniper_laser_active = active
		laser_lock_state.emit(self, active)
	if not active or _laser_beam == null:
		if _laser_beam != null:
			_laser_beam.visible = false
		return
	var from_p: Vector3 = _muzzle_point.global_position
	var diff: Vector3 = target_pt - from_p
	var d: float = diff.length()
	if d < 0.5:
		_laser_beam.visible = false
		return
	_laser_beam.global_position = (from_p + target_pt) * 0.5
	var dir_n: Vector3 = diff / d
	var up_v: Vector3 = Vector3.FORWARD if absf(dir_n.dot(Vector3.UP)) > 0.98 else Vector3.UP
	_laser_beam.look_at(target_pt, up_v)
	_laser_beam.scale = Vector3(1.0, 1.0, d)
	var pulse: float = 0.55 + absf(sin(_sniper_aim_timer * 18.0)) * 0.42
	_laser_mat.albedo_color.a = pulse
	_laser_beam.visible = true

func _check_can_see_player() -> bool:
	if _target_player == null or not is_instance_valid(_target_player):
		return false
	var eye_pos: Vector3 = global_position + Vector3(0.0, 1.56, 0.0)
	var p_pos: Vector3 = _target_player.global_position + Vector3(0.0, 1.28, 0.0)
	var dist: float = eye_pos.distance_to(p_pos)
	if dist > _sight_range:
		return false
	# Halangan asap (Smoke Grenade) membutakan penglihatan AI!
	if _is_line_blocked_by_smoke(eye_pos, p_pos):
		return false
	# Semak dinding/kontena
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_pos, p_pos)
	q.collision_mask = 1
	var res: Dictionary = space.intersect_ray(q)
	return res.is_empty()

func _is_line_blocked_by_smoke(a: Vector3, b: Vector3) -> bool:
	var ab: Vector3 = b - a
	var ab_len_sq: float = ab.length_squared()
	if ab_len_sq < 0.001:
		return false
	var smokes: Array[Node] = get_tree().get_nodes_in_group("smoke_cloud")
	for sn: Node in smokes:
		if not (sn is Node3D):
			continue
		var sp: Vector3 = (sn as Node3D).global_position + Vector3(0.0, 1.3, 0.0)
		var t: float = clampf((sp - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var closest: Vector3 = a + ab * t
		if closest.distance_to(sp) < 3.6:
			return true
	return false

func _compute_separation() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	var enemies: Array[Node] = get_tree().get_nodes_in_group("target_enemy")
	for en: Node in enemies:
		if en == self or not (en is CharacterBody3D):
			continue
		var other: CharacterBody3D = en as CharacterBody3D
		if other.has_method("is_target_alive") and not bool(other.call("is_target_alive")):
			continue
		var diff: Vector3 = global_position - other.global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d > 0.01 and d < 1.7:
			push += diff.normalized() * ((1.7 - d) * 1.4)
	return push

func _face_direction(dir: Vector3, delta: float, turn_speed: float) -> void:
	if dir.length_squared() < 0.001:
		return
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * turn_speed))

func _animate_legs(delta: float, speed_xz: float) -> void:
	if _leg_l == null or _leg_r == null:
		return
	if speed_xz > 0.35:
		_walk_anim_t += delta * clampf(speed_xz * 2.4, 4.0, 12.0)
		_leg_l.rotation.x = sin(_walk_anim_t) * 0.45
		_leg_r.rotation.x = -sin(_walk_anim_t) * 0.45
	else:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, minf(1.0, delta * 10.0))
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, minf(1.0, delta * 10.0))

func get_role() -> String:
	return enemy_role

func get_aim_point() -> Vector3:
	return global_position + Vector3(0.0, 1.32, 0.0)

func is_target_alive() -> bool:
	return is_alive

func was_killed_by_headshot() -> bool:
	return _last_hit_headshot

func force_alert(target_pos: Vector3) -> void:
	if not is_alive:
		return
	_last_seen_pos = target_pos
	_alert_pos = target_pos
	_alert_forget_timer = 9.0
	if _state != STATE_COMBAT and _state != STATE_CALL_BACKUP:
		_enter_combat(target_pos)

func on_sound_heard(sound_pos: Vector3, radius: float) -> void:
	if not is_alive or _state == STATE_COMBAT or _state == STATE_CALL_BACKUP:
		return
	if global_position.distance_to(sound_pos) <= radius:
		_alert_pos = sound_pos
		_alert_forget_timer = 7.0
		_state = STATE_INVESTIGATE
		enemy_alerted.emit(self, sound_pos)

func apply_stun(duration: float) -> void:
	if not is_alive:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_radio_cast_timer = 0.0
	_sniper_aim_timer = 0.0
	_set_sniper_laser(false, Vector3.ZERO)
	if _radio_ring != null:
		_radio_ring.visible = false
	if _stun_ring != null:
		_stun_ring.visible = true

func apply_damage(amount: float, is_headshot: bool) -> bool:
	if not is_alive:
		return false
	var final_dmg: float = amount
	# Heavy: perisai hadapan mengurangkan tembakan badan; kepala & belakang dapat kerosakan penuh!
	if enemy_role == "heavy" and not is_headshot and _target_player != null:
		var to_p: Vector3 = (_target_player.global_position - global_position)
		to_p.y = 0.0
		if to_p.length() > 0.1:
			var fwd: Vector3 = -global_transform.basis.z
			fwd.y = 0.0
			if fwd.normalized().dot(to_p.normalized()) > 0.25:
				final_dmg *= 0.55

	_last_hit_headshot = is_headshot
	current_hp = maxf(0.0, current_hp - final_dmg)
	_flash_timer = 0.08
	_set_flash(true)
	_update_hp_bar()

	if _target_player != null:
		force_alert(_target_player.global_position)

	if current_hp <= 0.0:
		_die()
		return true
	return false

func _enter_combat(pos: Vector3) -> void:
	_state = STATE_COMBAT
	_last_seen_pos = pos
	_has_seen_player = true
	enemy_alerted.emit(self, pos)

func _die() -> void:
	is_alive = false
	_fall_progress = 0.0
	_set_sniper_laser(false, Vector3.ZERO)
	if _radio_ring != null:
		_radio_ring.visible = false
	if _stun_ring != null:
		_stun_ring.visible = false
	if _hp_fill_mesh != null:
		_hp_fill_mesh.visible = false
	if not _body_col_disabled:
		_body_col_disabled = true
		_body_shape.set_deferred("disabled", true)
		_head_shape.set_deferred("disabled", true)
		collision_mask = 0
		remove_from_group("aim_target")
	enemy_defeated.emit(self, enemy_role, is_vip, global_position)

func _set_flash(active: bool) -> void:
	for i: int in range(_flash_mats.size()):
		var m: StandardMaterial3D = _flash_mats[i]
		if active:
			m.albedo_color = Color(1.0, 0.90, 0.72, 1.0)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.45, 0.14, 1.0)
			m.emission_energy_multiplier = 0.72
		else:
			m.albedo_color = _base_colors[i]
			m.emission_enabled = false

func _update_hp_bar() -> void:
	if _hp_fill_mesh == null:
		return
	var ratio: float = clampf(current_hp / maxf(1.0, max_hp), 0.02, 1.0)
	_hp_fill_mesh.scale.x = ratio
	_hp_fill_mesh.position.x = -0.30 * (1.0 - ratio)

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

func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 8) -> MeshInstance3D:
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
