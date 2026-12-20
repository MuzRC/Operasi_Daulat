extends Node3D

# Titik Objektif 3D Interaktif — Operasi Daulat (Fasa 4B)
# Menyokong: "sabotage" (C4), "intel" (Godam), "hostage" (Tebusan), "extract" (Ekstrak), "hold_zone".

signal objective_progress_changed(obj_id: String, progress_01: float)
signal objective_completed(obj_id: String, obj_kind: String, world_pos: Vector3)

var obj_id: String = "obj_1"
var obj_kind: String = "intel"
var interact_radius: float = 3.8
var hold_duration: float = 2.6
var is_active: bool = false
var is_completed: bool = false
var progress: float = 0.0
var follow_player: bool = false

var _ring_mesh: MeshInstance3D
var _beacon_mesh: MeshInstance3D
var _prop_root: Node3D
var _accent_mat: StandardMaterial3D
var _anim_t: float = 0.0

func _ready() -> void:
	add_to_group("objective_point")
	_build_visual()
	set_active_state(is_active)

func configure_point(p_id: String, p_kind: String, p_radius: float = 3.8, p_duration: float = 2.6, start_active: bool = false) -> void:
	obj_id = p_id
	obj_kind = p_kind
	interact_radius = maxf(2.0, p_radius)
	hold_duration = maxf(0.4, p_duration)
	is_active = start_active

func set_active_state(active_flag: bool) -> void:
	is_active = active_flag
	if _ring_mesh != null:
		_ring_mesh.visible = active_flag and not is_completed
	if _beacon_mesh != null:
		_beacon_mesh.visible = active_flag and not is_completed

func reset_point(start_active: bool) -> void:
	is_completed = false
	progress = 0.0
	follow_player = false
	if _prop_root != null:
		_prop_root.visible = true
	set_active_state(start_active)

func advance_interaction(delta: float) -> void:
	if not is_active or is_completed:
		return
	progress = clampf(progress + (delta / hold_duration), 0.0, 1.0)
	objective_progress_changed.emit(obj_id, progress)
	if progress >= 1.0:
		_complete_now()

func complete_instant() -> void:
	if not is_active or is_completed:
		return
	progress = 1.0
	objective_progress_changed.emit(obj_id, 1.0)
	_complete_now()

func _complete_now() -> void:
	is_completed = true
	set_active_state(false)
	if obj_kind == "hostage":
		follow_player = true
	elif obj_kind == "sabotage" and _prop_root != null:
		_prop_root.visible = false
		AudioManager.play_explosion()
		var boom_m: MeshInstance3D = MeshInstance3D.new()
		var bsm: SphereMesh = SphereMesh.new()
		bsm.radius = 1.6
		bsm.height = 3.2
		boom_m.mesh = bsm
		var bm_mat: StandardMaterial3D = StandardMaterial3D.new()
		bm_mat.albedo_color = Color(1.0, 0.56, 0.14, 0.85)
		bm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		boom_m.material_override = bm_mat
		boom_m.position = Vector3(0.0, 1.0, 0.0)
		add_child(boom_m)
		var tw: Tween = create_tween()
		tw.tween_property(boom_m, "scale", Vector3.ONE * 2.8, 0.55)
		tw.parallel().tween_property(bm_mat, "albedo_color:a", 0.0, 0.55)
		tw.tween_callback(boom_m.queue_free)
	AudioManager.play_objective_done()
	AudioManager.trigger_haptic(55)
	objective_completed.emit(obj_id, obj_kind, global_position)

func _build_visual() -> void:
	var col: Color = Color(0.24, 0.88, 0.48, 1.0)
	if obj_kind == "sabotage":
		col = Color(0.98, 0.56, 0.16, 1.0)
	elif obj_kind == "intel":
		col = Color(0.24, 0.78, 0.98, 1.0)
	elif obj_kind == "hostage":
		col = Color(0.96, 0.84, 0.24, 1.0)

	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = col
	_accent_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_accent_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Gelung zon di atas tanah
	_ring_mesh = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = interact_radius - 0.18
	tor.outer_radius = interact_radius
	tor.rings = 24
	tor.ring_segments = 8
	_ring_mesh.mesh = tor
	_ring_mesh.material_override = _accent_mat
	_ring_mesh.position = Vector3(0.0, 0.14, 0.0)
	add_child(_ring_mesh)

	# Tiang cahaya penanda menegak (senang nampak dalam malam/hujan)
	_beacon_mesh = MeshInstance3D.new()
	var bc: CylinderMesh = CylinderMesh.new()
	bc.top_radius = 0.09
	bc.bottom_radius = 0.22
	bc.height = 11.0
	bc.radial_segments = 8
	_beacon_mesh.mesh = bc
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.26)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mesh.material_override = bmat
	_beacon_mesh.position = Vector3(0.0, 5.5, 0.0)
	add_child(_beacon_mesh)

	# Model 3D objek mengikut jenis
	_prop_root = Node3D.new()
	add_child(_prop_root)
	var m_dark: StandardMaterial3D = StandardMaterial3D.new()
	m_dark.albedo_color = Color(0.18, 0.21, 0.23, 1.0)
	m_dark.roughness = 0.65
	m_dark.metallic = 0.45

	if obj_kind == "sabotage":
		_add_box(_prop_root, Vector3(0.95, 1.55, 0.65), Vector3(0.0, 0.775, 0.0), m_dark)
		_add_box(_prop_root, Vector3(0.72, 0.24, 0.72), Vector3(0.0, 1.15, 0.0), _accent_mat)
		_add_box(_prop_root, Vector3(0.08, 1.25, 0.08), Vector3(0.32, 2.15, 0.0), m_dark)
	elif obj_kind == "intel":
		# Meja komputer + skrin menyala
		_add_box(_prop_root, Vector3(1.1, 0.78, 0.68), Vector3(0.0, 0.39, 0.0), m_dark)
		_add_box(_prop_root, Vector3(0.56, 0.36, 0.06), Vector3(0.0, 0.96, -0.10), _accent_mat)
	elif obj_kind == "hostage":
		var m_cloth: StandardMaterial3D = StandardMaterial3D.new()
		m_cloth.albedo_color = Color(0.76, 0.78, 0.80, 1.0)
		_add_box(_prop_root, Vector3(0.46, 0.82, 0.30), Vector3(0.0, 0.75, 0.0), m_cloth)
		_add_box(_prop_root, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 1.32, 0.0), m_cloth)
		_add_box(_prop_root, Vector3(0.30, 0.10, 0.30), Vector3(0.0, 1.15, 0.0), _accent_mat)
	else:
		# Suar asap hijau titik ekstrak
		_add_box(_prop_root, Vector3(0.26, 0.32, 0.26), Vector3(0.0, 0.16, 0.0), _accent_mat)

func _process(delta: float) -> void:
	if is_active and not is_completed:
		_anim_t += delta
		var pulse: float = 0.94 + sin(_anim_t * 4.5) * 0.08
		if _ring_mesh != null:
			_ring_mesh.scale = Vector3(pulse, 1.0, pulse)
		if _accent_mat != null:
			_accent_mat.albedo_color.a = 0.65 + sin(_anim_t * 6.0) * 0.28

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
