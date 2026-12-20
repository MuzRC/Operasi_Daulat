extends Node3D

# Pintu Laluan Dinamik / Sekatan Jalan (Buka & Tutup Laluan) — Operasi Daulat (Fasa 4A)
# Digunakan untuk membuka/menutup laluan peta antara misi cerita & kontrak sampingan.

signal gate_state_changed(gate_id: String, is_open: bool)

var gate_id: String = "gate_a"
var style: String = "blast_gate"
var gate_width: float = 5.2
var gate_height: float = 3.4
var _is_open: bool = false
var _open_progress: float = 0.0

var _panel_node: Node3D
var _closed_pos: Vector3 = Vector3.ZERO
var _open_pos: Vector3 = Vector3.ZERO
var _beacon_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("route_gate")
	_build_gate()
	_apply_position(true)

func configure_gate(p_id: String, p_style: String, p_width: float, p_height: float, start_open: bool) -> void:
	gate_id = p_id
	style = p_style
	gate_width = maxf(2.4, p_width)
	gate_height = maxf(1.2, p_height)
	_is_open = start_open
	_open_progress = 1.0 if start_open else 0.0

func is_open() -> bool:
	return _is_open

func set_open(open_flag: bool, instant: bool = false) -> void:
	if _is_open == open_flag and not instant:
		return
	_is_open = open_flag
	if instant:
		_open_progress = 1.0 if _is_open else 0.0
		_apply_position(true)
	_update_beacon()
	gate_state_changed.emit(gate_id, _is_open)

func toggle_gate() -> void:
	AudioManager.trigger_haptic(18)
	set_open(not _is_open, false)

func _build_gate() -> void:
	var m_frame: StandardMaterial3D = _make_mat(Color(0.20, 0.23, 0.24, 1.0), 0.72, 0.40)
	var m_steel: StandardMaterial3D = _make_mat(Color(0.28, 0.31, 0.33, 1.0), 0.48, 0.65)
	var m_hazard: StandardMaterial3D = _make_mat(Color(0.92, 0.68, 0.16, 1.0), 0.55, 0.15)
	var m_dark: StandardMaterial3D = _make_mat(Color(0.11, 0.13, 0.14, 1.0), 0.80, 0.30)

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mat.albedo_color = Color(0.96, 0.24, 0.22, 1.0)

	# Tiang bingkai tepi kiri & kanan + rasuk atas
	var half_w: float = gate_width * 0.5
	if style != "roadblock":
		_add_box(self, Vector3(0.45, gate_height + 0.45, 0.58), Vector3(-half_w - 0.22, (gate_height + 0.45) * 0.5, 0.0), m_frame, true)
		_add_box(self, Vector3(0.45, gate_height + 0.45, 0.58), Vector3(half_w + 0.22, (gate_height + 0.45) * 0.5, 0.0), m_frame, true)
		_add_box(self, Vector3(gate_width + 0.90, 0.45, 0.64), Vector3(0.0, gate_height + 0.22, 0.0), m_frame, true)
		# Lampu isyarat merah/hijau di atas pintu
		_add_box(self, Vector3(0.64, 0.20, 0.22), Vector3(0.0, gate_height + 0.56, 0.0), _beacon_mat, false)
	else:
		_add_box(self, Vector3(0.42, 1.65, 0.48), Vector3(-half_w - 0.22, 0.825, 0.0), m_frame, true)
		_add_box(self, Vector3(0.42, 1.65, 0.48), Vector3(half_w + 0.22, 0.825, 0.0), m_frame, true)
		_add_box(self, Vector3(0.28, 0.20, 0.28), Vector3(-half_w - 0.22, 1.75, 0.0), _beacon_mat, false)
		_add_box(self, Vector3(0.28, 0.20, 0.28), Vector3(half_w + 0.22, 1.75, 0.0), _beacon_mat, false)

	# Panel boleh bergerak (collision ikut bergerak dengan panel!)
	_panel_node = Node3D.new()
	_panel_node.name = "MovingPanel"
	add_child(_panel_node)

	if style == "shutter":
		_add_box(_panel_node, Vector3(gate_width, gate_height, 0.24), Vector3(0.0, gate_height * 0.5, 0.0), m_steel, true)
		var slats: int = 6
		for i: int in range(slats):
			var sy: float = 0.28 + float(i) * (gate_height - 0.42) / float(maxi(1, slats - 1))
			_add_box(_panel_node, Vector3(gate_width - 0.08, 0.12, 0.30), Vector3(0.0, sy, 0.0), m_dark, false)
		_add_box(_panel_node, Vector3(gate_width - 0.10, 0.24, 0.31), Vector3(0.0, 0.22, 0.0), m_hazard, false)
		_closed_pos = Vector3.ZERO
		_open_pos = Vector3(0.0, gate_height - 0.12, 0.0)
	elif style == "roadblock":
		_add_box(_panel_node, Vector3(gate_width, 1.05, 0.42), Vector3(0.0, 0.525, 0.0), m_frame, true)
		_add_box(_panel_node, Vector3(gate_width - 0.12, 0.24, 0.46), Vector3(0.0, 0.78, 0.0), m_hazard, false)
		_closed_pos = Vector3.ZERO
		_open_pos = Vector3(0.0, -0.96, 0.0)
	else:
		# Blast Gate gelangsar ke sisi
		_add_box(_panel_node, Vector3(gate_width, gate_height, 0.32), Vector3(0.0, gate_height * 0.5, 0.0), m_steel, true)
		_add_box(_panel_node, Vector3(gate_width - 0.24, 0.28, 0.36), Vector3(0.0, 0.36, 0.0), m_hazard, false)
		_add_box(_panel_node, Vector3(gate_width - 0.24, 0.28, 0.36), Vector3(0.0, gate_height - 0.36, 0.0), m_hazard, false)
		for bx: float in [-gate_width * 0.28, 0.0, gate_width * 0.28]:
			_add_box(_panel_node, Vector3(0.24, gate_height - 0.6, 0.38), Vector3(bx, gate_height * 0.5, 0.0), m_dark, false)
		_closed_pos = Vector3.ZERO
		_open_pos = Vector3(gate_width - 0.25, 0.0, 0.0)

	_update_beacon()

func _process(delta: float) -> void:
	var target_p: float = 1.0 if _is_open else 0.0
	if absf(_open_progress - target_p) > 0.002:
		_open_progress = move_toward(_open_progress, target_p, delta * 1.45)
		_apply_position(false)

func _apply_position(_snap: bool) -> void:
	if _panel_node == null:
		return
	# Smoothstep easing ringan
	var s: float = _open_progress * _open_progress * (3.0 - 2.0 * _open_progress)
	_panel_node.position = _closed_pos.lerp(_open_pos, s)

func _update_beacon() -> void:
	if _beacon_mat == null:
		return
	if _is_open:
		_beacon_mat.albedo_color = Color(0.24, 0.96, 0.48, 1.0)
	else:
		_beacon_mat.albedo_color = Color(0.96, 0.24, 0.22, 1.0)

func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, with_col: bool) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_col:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi
