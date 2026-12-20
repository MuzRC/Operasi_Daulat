extends Node3D

# Pengawal Cuaca & Waktu Dinamik (12 Preset MissionDatabase) — Operasi Daulat (Fasa 4A)
# Menggunakan MultiMeshInstance3D (1 draw call sahaja) untuk hujan ringan di Android.

signal weather_changed(weather_id: String, is_dark: bool)

const WEATHER_ORDER: Array[String] = [
	"noon_clear",
	"morning_fog",
	"dawn_clear",
	"fog_dawn",
	"overcast",
	"dusk",
	"night_clear",
	"night_rain",
	"heavy_rain",
	"storm_dusk",
	"interior_dark",
	"emergency_red"
]

const RAIN_COUNT: int = 72
const RAIN_BOX_XZ: float = 28.0
const RAIN_HEIGHT: float = 16.0

var _world_env: WorldEnvironment
var _env_res: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _follow_target: Node3D = null
var _night_lights: Array[Light3D] = []

var _current_weather: String = "morning_fog"
var _nvg_active: bool = false
var _is_rain: bool = false
var _is_storm: bool = false
var _is_dark: bool = false
var _base_sun_energy: float = 1.25
var _base_amb_energy: float = 0.65
var _lightning_timer: float = 4.0
var _lightning_flash: float = 0.0

var _rain_mmi: MultiMeshInstance3D
var _rain_mm: MultiMesh
var _rain_offsets: Array[Vector3] = []
var _rain_speeds: Array[float] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_setup_environment()
	_setup_rain_multimesh()
	apply_weather(_current_weather)

func set_follow_target(node: Node3D) -> void:
	_follow_target = node

func register_night_lights(lights: Array[Light3D]) -> void:
	_night_lights = lights
	_sync_night_lights()

func get_current_weather() -> String:
	return _current_weather

func is_dark_weather() -> bool:
	return _is_dark

func cycle_weather() -> String:
	var idx: int = WEATHER_ORDER.find(_current_weather)
	var next_id: String = WEATHER_ORDER[(idx + 1) % WEATHER_ORDER.size()]
	apply_weather(next_id)
	return next_id

func set_nvg_override(active: bool) -> void:
	_nvg_active = active
	apply_weather(_current_weather)

func get_weather_label(weather_id: String) -> String:
	return Localization.t("w_" + weather_id, weather_id)

func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	_env_res = Environment.new()
	var sky: Sky = Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = _sky_mat
	_env_res.sky = sky
	_env_res.background_mode = Environment.BG_SKY
	_env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env_res.fog_enabled = true
	_world_env.environment = _env_res
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	var qual: int = SaveManager.get_setting_int("graphics_quality", 1)
	_sun.shadow_enabled = SaveManager.get_setting_bool("shadows_enabled", true) and qual > 0
	add_child(_sun)

func _setup_rain_multimesh() -> void:
	_rain_mmi = MultiMeshInstance3D.new()
	_rain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_mm = MultiMesh.new()
	_rain_mm.transform_format = MultiMesh.TRANSFORM_3D
	_rain_mm.instance_count = RAIN_COUNT

	var drop_box: BoxMesh = BoxMesh.new()
	drop_box.size = Vector3(0.025, 0.95, 0.025)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.76, 0.86, 0.96, 0.34)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_box.material = drop_mat

	_rain_mm.mesh = drop_box
	_rain_mmi.multimesh = _rain_mm
	_rain_mmi.visible = false
	add_child(_rain_mmi)

	_rain_offsets.clear()
	_rain_speeds.clear()
	for _i: int in range(RAIN_COUNT):
		_rain_offsets.append(Vector3(
			_rng.randf_range(-RAIN_BOX_XZ * 0.5, RAIN_BOX_XZ * 0.5),
			_rng.randf_range(0.0, RAIN_HEIGHT),
			_rng.randf_range(-RAIN_BOX_XZ * 0.5, RAIN_BOX_XZ * 0.5)
		))
		_rain_speeds.append(_rng.randf_range(21.0, 29.0))
	var init_tilt: Basis = Basis.from_euler(Vector3(0.08, 0.0, 0.06))
	for j: int in range(RAIN_COUNT):
		_rain_mm.set_instance_transform(j, Transform3D(init_tilt, _rain_offsets[j]))

func apply_weather(weather_id: String) -> void:
	_current_weather = weather_id if WEATHER_ORDER.has(weather_id) else "morning_fog"
	var p: Dictionary = _get_preset(_current_weather)

	_is_rain = bool(p["rain"])
	_is_storm = bool(p["storm"])
	_is_dark = bool(p["dark"])
	_lightning_flash = 0.0
	_base_sun_energy = float(p["sun_energy"])
	_base_amb_energy = float(p["amb_energy"])
	_sun.rotation_degrees = p["sun_rot"] as Vector3

	if _nvg_active:
		_env_res.ambient_light_color = Color(0.42, 0.92, 0.50, 1.0)
		_env_res.ambient_light_energy = 1.60
		_env_res.fog_light_color = Color(0.18, 0.44, 0.24, 1.0)
		_env_res.fog_density = clampf(float(p["fog_density"]) * 0.75, 0.005, 0.022)
		_sun.light_color = Color(0.65, 1.0, 0.72, 1.0)
		_sun.light_energy = 0.90
		_sky_mat.sky_top_color = Color(0.08, 0.26, 0.12, 1.0)
		_sky_mat.sky_horizon_color = Color(0.16, 0.42, 0.22, 1.0)
	else:
		_env_res.ambient_light_color = p["amb_col"] as Color
		_env_res.ambient_light_energy = _base_amb_energy
		_env_res.fog_light_color = p["fog_col"] as Color
		_env_res.fog_density = float(p["fog_density"])
		_sun.light_color = p["sun_col"] as Color
		_sun.light_energy = _base_sun_energy
		_sky_mat.sky_top_color = p["sky_top"] as Color
		_sky_mat.sky_horizon_color = p["sky_hor"] as Color

	var particles_ok: bool = SaveManager.get_setting_bool("particles_enabled", true)
	_rain_mmi.visible = _is_rain and particles_ok
	_sync_night_lights()
	weather_changed.emit(_current_weather, _is_dark)

func _sync_night_lights() -> void:
	for lt: Light3D in _night_lights:
		if is_instance_valid(lt):
			lt.visible = _is_dark
			if _current_weather == "emergency_red" and lt is OmniLight3D:
				(lt as OmniLight3D).light_color = Color(1.0, 0.22, 0.18, 1.0)
			elif lt is OmniLight3D:
				(lt as OmniLight3D).light_color = Color(1.0, 0.90, 0.68, 1.0)

func _process(delta: float) -> void:
	if _rain_mmi != null and _rain_mmi.visible:
		var center: Vector3 = Vector3.ZERO
		if _follow_target != null and is_instance_valid(_follow_target):
			center = _follow_target.global_position
		_rain_mmi.global_position = Vector3(center.x, 0.0, center.z)
		var rain_tilt: Basis = Basis.from_euler(Vector3(0.08, 0.0, 0.06))
		for i: int in range(RAIN_COUNT):
			var off: Vector3 = _rain_offsets[i]
			off.y -= _rain_speeds[i] * delta
			if off.y < -0.5:
				off.y = RAIN_HEIGHT
				off.x = _rng.randf_range(-RAIN_BOX_XZ * 0.5, RAIN_BOX_XZ * 0.5)
				off.z = _rng.randf_range(-RAIN_BOX_XZ * 0.5, RAIN_BOX_XZ * 0.5)
			_rain_offsets[i] = off
			_rain_mm.set_instance_transform(i, Transform3D(rain_tilt, off))

	# Kilat lembut jauh semasa ribut atau hujan malam
	if _is_storm and not _nvg_active:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_flash = 1.0
			_lightning_timer = _rng.randf_range(5.5, 11.5)
		if _lightning_flash > 0.0:
			_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.8)
			_sun.light_energy = _base_sun_energy + _lightning_flash * 2.2
			_env_res.ambient_light_energy = _base_amb_energy + _lightning_flash * 0.65

func _get_preset(id: String) -> Dictionary:
	if id == "noon_clear":
		return {"sun_rot": Vector3(-68.0, -25.0, 0.0), "sun_col": Color(1.0, 0.97, 0.88, 1.0), "sun_energy": 1.65, "amb_col": Color(0.76, 0.84, 0.88, 1.0), "amb_energy": 0.78, "fog_col": Color(0.72, 0.82, 0.88, 1.0), "fog_density": 0.004, "sky_top": Color(0.24, 0.52, 0.80, 1.0), "sky_hor": Color(0.72, 0.84, 0.90, 1.0), "rain": false, "storm": false, "dark": false}
	elif id == "dawn_clear":
		return {"sun_rot": Vector3(-18.0, -68.0, 0.0), "sun_col": Color(1.0, 0.74, 0.52, 1.0), "sun_energy": 1.15, "amb_col": Color(0.62, 0.56, 0.62, 1.0), "amb_energy": 0.56, "fog_col": Color(0.78, 0.64, 0.58, 1.0), "fog_density": 0.009, "sky_top": Color(0.20, 0.28, 0.48, 1.0), "sky_hor": Color(0.92, 0.62, 0.46, 1.0), "rain": false, "storm": false, "dark": false}
	elif id == "fog_dawn":
		return {"sun_rot": Vector3(-22.0, -52.0, 0.0), "sun_col": Color(0.94, 0.80, 0.68, 1.0), "sun_energy": 0.85, "amb_col": Color(0.58, 0.62, 0.66, 1.0), "amb_energy": 0.58, "fog_col": Color(0.68, 0.70, 0.72, 1.0), "fog_density": 0.024, "sky_top": Color(0.32, 0.38, 0.48, 1.0), "sky_hor": Color(0.74, 0.72, 0.70, 1.0), "rain": false, "storm": false, "dark": false}
	elif id == "overcast":
		return {"sun_rot": Vector3(-48.0, -30.0, 0.0), "sun_col": Color(0.84, 0.87, 0.90, 1.0), "sun_energy": 0.80, "amb_col": Color(0.58, 0.62, 0.64, 1.0), "amb_energy": 0.68, "fog_col": Color(0.58, 0.62, 0.64, 1.0), "fog_density": 0.012, "sky_top": Color(0.36, 0.40, 0.44, 1.0), "sky_hor": Color(0.60, 0.64, 0.66, 1.0), "rain": false, "storm": false, "dark": false}
	elif id == "dusk":
		return {"sun_rot": Vector3(-16.0, 56.0, 0.0), "sun_col": Color(1.0, 0.58, 0.32, 1.0), "sun_energy": 1.10, "amb_col": Color(0.46, 0.38, 0.44, 1.0), "amb_energy": 0.48, "fog_col": Color(0.58, 0.40, 0.36, 1.0), "fog_density": 0.011, "sky_top": Color(0.14, 0.16, 0.30, 1.0), "sky_hor": Color(0.86, 0.44, 0.28, 1.0), "rain": false, "storm": false, "dark": true}
	elif id == "night_clear":
		return {"sun_rot": Vector3(-38.0, 42.0, 0.0), "sun_col": Color(0.48, 0.62, 0.88, 1.0), "sun_energy": 0.28, "amb_col": Color(0.14, 0.18, 0.28, 1.0), "amb_energy": 0.26, "fog_col": Color(0.06, 0.08, 0.14, 1.0), "fog_density": 0.012, "sky_top": Color(0.03, 0.05, 0.12, 1.0), "sky_hor": Color(0.10, 0.14, 0.24, 1.0), "rain": false, "storm": false, "dark": true}
	elif id == "night_rain":
		return {"sun_rot": Vector3(-42.0, 38.0, 0.0), "sun_col": Color(0.38, 0.48, 0.72, 1.0), "sun_energy": 0.20, "amb_col": Color(0.11, 0.15, 0.22, 1.0), "amb_energy": 0.24, "fog_col": Color(0.06, 0.08, 0.12, 1.0), "fog_density": 0.022, "sky_top": Color(0.02, 0.04, 0.09, 1.0), "sky_hor": Color(0.08, 0.11, 0.18, 1.0), "rain": true, "storm": false, "dark": true}
	elif id == "heavy_rain":
		return {"sun_rot": Vector3(-50.0, -18.0, 0.0), "sun_col": Color(0.68, 0.74, 0.82, 1.0), "sun_energy": 0.56, "amb_col": Color(0.38, 0.44, 0.48, 1.0), "amb_energy": 0.52, "fog_col": Color(0.36, 0.42, 0.46, 1.0), "fog_density": 0.028, "sky_top": Color(0.18, 0.22, 0.28, 1.0), "sky_hor": Color(0.38, 0.44, 0.48, 1.0), "rain": true, "storm": false, "dark": true}
	elif id == "storm_dusk":
		return {"sun_rot": Vector3(-18.0, 48.0, 0.0), "sun_col": Color(0.86, 0.52, 0.42, 1.0), "sun_energy": 0.46, "amb_col": Color(0.24, 0.22, 0.28, 1.0), "amb_energy": 0.34, "fog_col": Color(0.18, 0.18, 0.24, 1.0), "fog_density": 0.025, "sky_top": Color(0.08, 0.09, 0.16, 1.0), "sky_hor": Color(0.42, 0.26, 0.28, 1.0), "rain": true, "storm": true, "dark": true}
	elif id == "interior_dark":
		return {"sun_rot": Vector3(-55.0, 0.0, 0.0), "sun_col": Color(0.24, 0.28, 0.34, 1.0), "sun_energy": 0.10, "amb_col": Color(0.09, 0.10, 0.12, 1.0), "amb_energy": 0.16, "fog_col": Color(0.04, 0.05, 0.06, 1.0), "fog_density": 0.018, "sky_top": Color(0.02, 0.02, 0.03, 1.0), "sky_hor": Color(0.04, 0.05, 0.06, 1.0), "rain": false, "storm": false, "dark": true}
	elif id == "emergency_red":
		return {"sun_rot": Vector3(-48.0, 0.0, 0.0), "sun_col": Color(0.75, 0.16, 0.14, 1.0), "sun_energy": 0.22, "amb_col": Color(0.26, 0.06, 0.06, 1.0), "amb_energy": 0.24, "fog_col": Color(0.14, 0.03, 0.03, 1.0), "fog_density": 0.020, "sky_top": Color(0.08, 0.01, 0.01, 1.0), "sky_hor": Color(0.22, 0.04, 0.04, 1.0), "rain": false, "storm": false, "dark": true}
	# Lalai: morning_fog
	return {"sun_rot": Vector3(-34.0, -32.0, 0.0), "sun_col": Color(1.0, 0.92, 0.78, 1.0), "sun_energy": 1.25, "amb_col": Color(0.68, 0.74, 0.72, 1.0), "amb_energy": 0.68, "fog_col": Color(0.70, 0.76, 0.74, 1.0), "fog_density": 0.016, "sky_top": Color(0.30, 0.50, 0.68, 1.0), "sky_hor": Color(0.76, 0.82, 0.80, 1.0), "rain": false, "storm": false, "dark": false}
