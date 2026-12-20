extends Node3D

# Pengurus VFX Ringan Gunfeel — Operasi Daulat (Fasa 5)
# Menjana percikan peluru, habuk impak, asap muncung & kelongsong melanting guna
# mesh low-poly berhad mengikut tetapan kualiti grafik & particles_enabled.

const MAX_ACTIVE_ITEMS: int = 38

var _items: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _box_mesh: BoxMesh
var _mat_spark: StandardMaterial3D
var _mat_dust: StandardMaterial3D
var _mat_blood: StandardMaterial3D
var _mat_head: StandardMaterial3D
var _mat_brass: StandardMaterial3D
var _mat_shell_red: StandardMaterial3D
var _mat_smoke: StandardMaterial3D

func _ready() -> void:
	_rng.randomize()
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3(1.0, 1.0, 1.0)

	_mat_spark = _make_unshaded(Color(1.0, 0.85, 0.34, 1.0))
	_mat_dust = _make_unshaded(Color(0.68, 0.66, 0.58, 0.82), true)
	_mat_blood = _make_unshaded(Color(0.86, 0.16, 0.14, 0.92), true)
	_mat_head = _make_unshaded(Color(1.0, 0.78, 0.18, 1.0), true)
	_mat_brass = _make_std(Color(0.86, 0.68, 0.24, 1.0), 0.32, 0.85)
	_mat_shell_red = _make_std(Color(0.82, 0.16, 0.14, 1.0), 0.45, 0.15)
	_mat_smoke = _make_unshaded(Color(0.80, 0.82, 0.84, 0.46), true)

func spawn_impact(world_pos: Vector3, normal: Vector3, is_enemy: bool, is_headshot: bool) -> void:
	if not SaveManager.get_setting_bool("particles_enabled", true):
		return
	var qual: int = SaveManager.get_setting_int("graphics_quality", 1)
	var count: int = 2 if qual == 0 else (4 if qual == 1 else 6)
	var base_mat: Material = _mat_dust
	if is_enemy:
		base_mat = _mat_head if is_headshot else _mat_blood
	for i: int in range(count):
		var mat_use: Material = base_mat
		if not is_enemy and i == 0 and qual > 0:
			mat_use = _mat_spark
		var sz: float = _rng.randf_range(0.04, 0.085)
		var vel: Vector3 = (normal * _rng.randf_range(1.6, 3.8)) + Vector3(
			_rng.randf_range(-2.2, 2.2),
			_rng.randf_range(0.8, 3.2),
			_rng.randf_range(-2.2, 2.2)
		)
		_spawn_item(world_pos + normal * 0.04, Vector3.ONE * sz, mat_use, vel, 13.5, _rng.randf_range(0.24, 0.44), true)

func spawn_shell_eject(origin: Vector3, eject_dir: Vector3, is_shotgun: bool) -> void:
	if not SaveManager.get_setting_bool("particles_enabled", true):
		return
	if SaveManager.get_setting_int("graphics_quality", 1) == 0:
		return
	var sz: Vector3 = Vector3(0.028, 0.028, 0.072) if is_shotgun else Vector3(0.014, 0.014, 0.042)
	var mat_use: Material = _mat_shell_red if is_shotgun else _mat_brass
	var vel: Vector3 = eject_dir.normalized() * _rng.randf_range(2.1, 3.2) + Vector3(0.0, _rng.randf_range(1.3, 2.2), 0.0)
	_spawn_item(origin, sz, mat_use, vel, 16.5, 0.65, false)

func spawn_muzzle_smoke(origin: Vector3, fwd_dir: Vector3) -> void:
	if not SaveManager.get_setting_bool("particles_enabled", true):
		return
	var vel: Vector3 = fwd_dir.normalized() * 0.9 + Vector3(_rng.randf_range(-0.2, 0.2), 0.55, _rng.randf_range(-0.2, 0.2))
	_spawn_item(origin, Vector3.ONE * 0.09, _mat_smoke, vel, -0.35, 0.34, true)

func _spawn_item(pos: Vector3, sz: Vector3, mat: Material, vel: Vector3, grav: float, life: float, shrink: bool) -> void:
	while _items.size() >= MAX_ACTIVE_ITEMS:
		var old: Dictionary = _items.pop_front() as Dictionary
		var old_m: MeshInstance3D = old["mesh"] as MeshInstance3D
		if is_instance_valid(old_m):
			old_m.queue_free()

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _box_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = sz
	add_child(mi)
	_items.append({
		"mesh": mi,
		"base_scale": sz,
		"vel": vel,
		"grav": grav,
		"spin": Vector3(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0)),
		"life": life,
		"max_life": life,
		"shrink": shrink
	})

func _process(delta: float) -> void:
	for i: int in range(_items.size() - 1, -1, -1):
		var it: Dictionary = _items[i]
		var life: float = float(it["life"]) - delta
		var mi: MeshInstance3D = it["mesh"] as MeshInstance3D
		if life <= 0.0 or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			_items.remove_at(i)
			continue
		var vel: Vector3 = it["vel"] as Vector3
		vel.y -= float(it["grav"]) * delta
		mi.position += vel * delta
		mi.rotation += (it["spin"] as Vector3) * delta
		if bool(it["shrink"]):
			var frac: float = clampf(life / maxf(0.01, float(it["max_life"])), 0.08, 1.0)
			mi.scale = (it["base_scale"] as Vector3) * frac
		it["vel"] = vel
		it["life"] = life

func _make_std(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _make_unshaded(col: Color, trans: bool = false) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if trans:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
