extends RefCounted

# Pembina Persekitaran Modular Low-Poly Berdetil — Operasi Daulat (Fasa 4A)
# Menyediakan modul seni bina taktikal (jeti, pos kawalan, menara tinjau, kontena kargo,
# gudang, guni pasir, penghalang konkrit, pokok tropika, batu, lampu jalan),
# palet 10 biome kempen, integrasi GateBarrier & DestructibleProp + cache material.

var _mat_cache: Dictionary = {}
var _prop_script: GDScript
var _gate_script: GDScript

func _init() -> void:
	_prop_script = load("res://scripts/world/DestructibleProp.gd") as GDScript
	_gate_script = load("res://scripts/world/GateBarrier.gd") as GDScript

func get_biome_palette(biome_id: String) -> Dictionary:
	if biome_id == "coastal_pier":
		return {"ground": Color(0.42, 0.39, 0.32, 1.0), "wall": Color(0.34, 0.38, 0.40, 1.0), "accent": Color(0.20, 0.46, 0.58, 1.0), "foliage": Color(0.18, 0.38, 0.22, 1.0)}
	elif biome_id == "border_village":
		return {"ground": Color(0.34, 0.38, 0.24, 1.0), "wall": Color(0.46, 0.39, 0.30, 1.0), "accent": Color(0.56, 0.36, 0.22, 1.0), "foliage": Color(0.16, 0.36, 0.18, 1.0)}
	elif biome_id == "logistics_bridge":
		return {"ground": Color(0.30, 0.32, 0.33, 1.0), "wall": Color(0.42, 0.44, 0.44, 1.0), "accent": Color(0.86, 0.62, 0.18, 1.0), "foliage": Color(0.20, 0.35, 0.20, 1.0)}
	elif biome_id == "highland_jungle":
		return {"ground": Color(0.24, 0.30, 0.18, 1.0), "wall": Color(0.36, 0.32, 0.26, 1.0), "accent": Color(0.44, 0.34, 0.20, 1.0), "foliage": Color(0.12, 0.32, 0.14, 1.0)}
	elif biome_id == "relay_station":
		return {"ground": Color(0.32, 0.35, 0.30, 1.0), "wall": Color(0.40, 0.43, 0.46, 1.0), "accent": Color(0.86, 0.28, 0.22, 1.0), "foliage": Color(0.18, 0.34, 0.20, 1.0)}
	elif biome_id == "power_plant":
		return {"ground": Color(0.28, 0.30, 0.31, 1.0), "wall": Color(0.38, 0.40, 0.39, 1.0), "accent": Color(0.92, 0.72, 0.16, 1.0), "foliage": Color(0.20, 0.30, 0.18, 1.0)}
	elif biome_id == "hostage_compound":
		return {"ground": Color(0.34, 0.32, 0.26, 1.0), "wall": Color(0.42, 0.38, 0.34, 1.0), "accent": Color(0.68, 0.26, 0.22, 1.0), "foliage": Color(0.16, 0.32, 0.18, 1.0)}
	elif biome_id == "concrete_citadel":
		return {"ground": Color(0.32, 0.33, 0.34, 1.0), "wall": Color(0.44, 0.46, 0.48, 1.0), "accent": Color(0.24, 0.56, 0.46, 1.0), "foliage": Color(0.18, 0.28, 0.18, 1.0)}
	elif biome_id == "bunker_tunnels":
		return {"ground": Color(0.18, 0.20, 0.21, 1.0), "wall": Color(0.26, 0.28, 0.29, 1.0), "accent": Color(0.88, 0.24, 0.20, 1.0), "foliage": Color(0.14, 0.22, 0.14, 1.0)}
	elif biome_id == "satellite_spire":
		return {"ground": Color(0.26, 0.28, 0.30, 1.0), "wall": Color(0.36, 0.39, 0.44, 1.0), "accent": Color(0.94, 0.75, 0.30, 1.0), "foliage": Color(0.16, 0.28, 0.22, 1.0)}
	return {"ground": Color(0.31, 0.35, 0.28, 1.0), "wall": Color(0.38, 0.41, 0.40, 1.0), "accent": Color(0.86, 0.66, 0.22, 1.0), "foliage": Color(0.16, 0.36, 0.19, 1.0)}

func get_test_arena_config() -> Dictionary:
	return {
		"biome": "coastal_pier",
		"weather": "morning_fog",
		"spawn_pos": Vector3(0.0, 0.15, 22.0),
		"spawn_yaw": 0.0
	}

func build_arena_from_config(cfg: Dictionary) -> Dictionary:
	var biome: String = str(cfg.get("biome", "coastal_pier"))
	if biome == "border_village":
		return _build_border_village_arena(cfg)
	elif biome == "logistics_bridge":
		return _build_logistics_bridge_arena(cfg)
	elif biome == "highland_jungle":
		return _build_highland_jungle_arena(cfg)
	elif biome == "relay_station":
		return _build_relay_station_arena(cfg)
	elif biome == "power_plant":
		return _build_power_plant_arena(cfg)
	elif biome == "hostage_compound":
		return _build_hostage_compound_arena(cfg)
	elif biome == "concrete_citadel":
		return _build_concrete_citadel_arena(cfg)
	elif biome == "bunker_tunnels":
		return _build_bunker_tunnels_arena(cfg)
	elif biome == "satellite_spire":
		return _build_satellite_spire_arena(cfg)
	return _build_coastal_pier_arena(cfg)

func _build_coastal_pier_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "ModularArena"
	var biome: String = str(cfg.get("biome", "coastal_pier"))
	var pal: Dictionary = get_biome_palette(biome)

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	# ==========================================================================
	# 1. LANTAI UTAMA, JALAN TAKTIKAL & DINDING PERIMETER
	# ==========================================================================
	var m_ground: Material = _mat("g_" + biome, pal["ground"] as Color, 0.94, 0.02)
	var m_road: Material = _mat("road_dark", Color(0.20, 0.22, 0.23, 1.0), 0.92, 0.04)
	var m_line: Material = _mat("road_line", Color(0.88, 0.72, 0.24, 1.0), 0.65, 0.05)
	var m_wall: Material = _mat("w_" + biome, pal["wall"] as Color, 0.88, 0.06)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	# Jalan tengah (corridor) & garisan kuning
	_add_box(root, Vector3(11.0, 0.04, 80.0), Vector3(0.0, 0.015, -10.0), m_road, false)
	for lz: int in range(-44, 28, 6):
		_add_box(root, Vector3(0.28, 0.05, 2.8), Vector3(0.0, 0.022, float(lz)), m_line, false)

	# Dinding perimeter berpilin
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# ==========================================================================
	# 2. SEKTOR SELATAN (Titik Mula: Jeti Pesisir & Pos Kawalan)
	# ==========================================================================
	build_coastal_pier(root, Vector3(0.0, 0.0, 30.0))
	var hut_l: Node3D = build_guard_hut(root, Vector3(-8.8, 0.0, 18.0), 0.15)
	_collect_lights(hut_l, night_lights)
	build_sandbag_wall(root, Vector3(-4.2, 0.0, 16.0), 0.0, 3.6)
	build_sandbag_wall(root, Vector3(4.5, 0.0, 16.0), 0.0, 3.6)
	build_jersey_barrier(root, Vector3(0.0, 0.0, 12.2), 0.0, 3.0)

	# Sekatan Dinding Pembahagi Selatan -> Tengah (dengan Gate A di laluan tengah)
	_add_box(root, Vector3(28.0, 4.0, 0.9), Vector3(-17.4, 2.0, 8.0), m_wall, true)
	_add_box(root, Vector3(28.0, 4.0, 0.9), Vector3(17.4, 2.0, 8.0), m_wall, true)
	_add_box(root, Vector3(28.4, 0.35, 1.15), Vector3(-17.4, 4.1, 8.0), m_cap, false)
	_add_box(root, Vector3(28.4, 0.35, 1.15), Vector3(17.4, 4.1, 8.0), m_cap, false)

	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.2, 3.5, false, Vector3(0.0, 0.0, 8.0), 0.0)
	gates["gate_a"] = gate_a

	# ==========================================================================
	# 3. SEKTOR TENGAH (Kontena Kargo, Tong Meletup Berantai & Kotak Pecah)
	# ==========================================================================
	build_shipping_container(root, Vector3(-11.5, 0.0, -3.5), 0.0, Color(0.18, 0.38, 0.44, 1.0))
	build_shipping_container(root, Vector3(11.8, 0.0, -9.0), 0.18, Color(0.56, 0.24, 0.18, 1.0))
	build_shipping_container(root, Vector3(-15.5, 0.0, -14.5), -0.10, Color(0.28, 0.36, 0.24, 1.0))
	build_concrete_pipe(root, Vector3(8.0, 0.0, 0.5), 0.35)
	build_sandbag_wall(root, Vector3(-4.0, 0.0, -1.5), 0.32, 3.2)
	build_jersey_barrier(root, Vector3(3.8, 0.0, -6.5), -0.22, 2.8)

	# Kumpulan Tong Meletup Berantai (untuk uji letupan domino!)
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.4, 0.0, -5.0)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-0.3, 0.0, -5.6)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(0.9, 0.0, -5.2)))
	# Pasangan tong depan pintu B & tepi kontena
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(6.8, 0.0, -11.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-7.6, 0.0, -12.0)))
	# Tong dekat pintu Gate A sebelah selatan (boleh terus test sebelum buka pintu!)
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.8, 0.0, 12.6)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-2.6, 0.0, 12.8)))

	# Kotak Kayu Pecah (sebahagian bawa tanda ammo / medkit!)
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(4.2, 0.0, 12.6)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(5.4, 0.0, 12.6)))
	props.append(_spawn_prop(root, "wooden_crate", "none", Vector3(-6.2, 0.0, -2.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(6.6, 0.0, -3.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(-9.0, 0.0, -16.5)))

	# Lampu jalan taktikal (aktif automatik waktu gelap/hujan/malam!)
	for lp: Vector3 in [Vector3(-6.2, 0.0, 21.0), Vector3(6.2, 0.0, 21.0), Vector3(-6.5, 0.0, -1.0), Vector3(6.5, 0.0, -14.0), Vector3(-6.5, 0.0, -34.0), Vector3(6.5, 0.0, -34.0)]:
		var lamp_lt: Light3D = build_street_lamp(root, lp)
		if lamp_lt != null:
			night_lights.append(lamp_lt)

	# ==========================================================================
	# 4. SEKTOR UTARA (Gudang / Bunker + Gate B + Menara Tinjau)
	# ==========================================================================
	var wh_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -36.0), 22.0, 16.0, 5.2)
	_collect_lights(wh_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "shutter", 5.6, 3.6, false, Vector3(0.0, 0.0, -28.0), 0.0)
	gates["gate_b"] = gate_b

	# Kotak bekalan & tong dalam gudang
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-6.8, 0.0, -39.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, -39.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.2, 0.0, -36.0)))

	# Menara Tinjau kiri & kanan belakang
	build_watchtower(root, Vector3(-22.0, 0.0, -24.0), 0.45)
	build_watchtower(root, Vector3(22.0, 0.0, -24.0), -0.45)

	# ==========================================================================
	# 5. FLORA TROPIKA & GUGUSAN BATU LOW-POLY (Keliling Perimeter)
	# ==========================================================================
	var fol_col: Color = pal["foliage"] as Color
	var tree_spots: Array[Vector3] = [
		Vector3(-23.0, 0.0, 22.0), Vector3(-26.0, 0.0, 14.0), Vector3(23.5, 0.0, 21.0),
		Vector3(26.0, 0.0, 13.0), Vector3(-25.0, 0.0, -4.0), Vector3(25.5, 0.0, -1.0),
		Vector3(-24.0, 0.0, -44.0), Vector3(24.0, 0.0, -44.0), Vector3(-16.0, 0.0, -49.0), Vector3(17.0, 0.0, -49.0)
	]
	for i: int in range(tree_spots.size()):
		build_tropical_tree(root, tree_spots[i], 0.9 + float(i % 3) * 0.18, fol_col)

	build_rock_cluster(root, Vector3(-20.0, 0.0, 14.0), 1.1)
	build_rock_cluster(root, Vector3(21.0, 0.0, 12.0), 1.25)
	build_rock_cluster(root, Vector3(22.0, 0.0, -37.0), 1.4)
	build_rock_cluster(root, Vector3(-24.0, 0.0, -37.0), 1.2)

	# ==========================================================================
	# 6. LOKASI SASARAN LATIHAN (TargetDummy)
	# ==========================================================================
	var target_spawns: Array[Dictionary] = [
		{"pos": Vector3(-5.0, 0.0, 14.0), "hp": 80.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Pos Selatan"},
		{"pos": Vector3(0.5, 0.0, -3.5), "hp": 110.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Depan Tong"},
		{"pos": Vector3(-5.5, 0.0, -11.0), "hp": 120.0, "strafe": true, "range": 2.6, "speed": 1.4, "phase": 0.0, "lbl": "Kontena Kiri"},
		{"pos": Vector3(5.8, 0.0, -17.0), "hp": 120.0, "strafe": true, "range": 2.4, "speed": 1.6, "phase": 1.3, "lbl": "Depan Gudang"},
		{"pos": Vector3(0.0, 0.0, -38.5), "hp": 150.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Dalam Gudang"},
		{"pos": Vector3(-22.0, 4.2, -24.0), "hp": 100.0, "strafe": false, "range": 0.0, "speed": 0.0, "phase": 0.0, "lbl": "Menara Kiri"}
	]

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 22.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": target_spawns,
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "morning_fog"))
	}


# ==============================================================================
# ARENA KHUSUS ZON 2: KAMPUNG SEMPADAN (border_village)
# ==============================================================================
func _build_border_village_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "VillageArena"
	var pal: Dictionary = get_biome_palette("border_village")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_border_village", pal["ground"] as Color, 0.96, 0.02)
	var m_dirt: Material = _mat("dirt_path", Color(0.45, 0.36, 0.24, 1.0), 0.96, 0.02)
	var m_stream: Material = _mat("stream_water", Color(0.14, 0.38, 0.44, 0.88), 0.22, 0.30)
	var m_wood_b: Material = _mat("bridge_plank", Color(0.42, 0.29, 0.16, 1.0), 0.92, 0.02)
	var m_fence: Material = _mat("bamboo_fence", Color(0.48, 0.39, 0.24, 1.0), 0.94, 0.02)

	# Tanah utama & laluan tanah merah kampung
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(9.5, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_dirt, false)
	_add_box(root, Vector3(44.0, 0.04, 7.2), Vector3(0.0, 0.016, -6.0), m_dirt, false)

	# Perimeter pagar buluh/kayu bertiang konkrit
	var m_wall: Material = _mat("w_border_village", pal["wall"] as Color, 0.90, 0.04)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Anak sungai cetek selatan & jambatan kayu kecil
	_add_box(root, Vector3(62.0, 0.05, 5.2), Vector3(0.0, 0.02, 24.0), m_stream, false)
	for px: int in range(8):
		_add_box(root, Vector3(6.8, 0.16, 0.68), Vector3(0.0, 0.14, 21.4 + float(px) * 0.76), m_wood_b, false)
	_add_box(root, Vector3(0.22, 0.88, 6.2), Vector3(-3.3, 0.48, 24.0), m_fence, true)
	_add_box(root, Vector3(0.22, 0.88, 6.2), Vector3(3.3, 0.48, 24.0), m_fence, true)

	# Sekatan Pagar Masuk Kampung (Gate A: roadblock di z=11.0)
	build_timber_fence(root, Vector3(-17.8, 0.0, 11.0), 27.6, 0.0)
	build_timber_fence(root, Vector3(17.8, 0.0, 11.0), 27.6, 0.0)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "roadblock", 6.4, 2.2, false, Vector3(0.0, 0.0, 11.0), 0.0)
	gates["gate_a"] = gate_a

	# Pos Pengawal & guni pasir selatan
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 16.5), 0.12)
	_collect_lights(hut_s, night_lights)
	build_sandbag_wall(root, Vector3(5.2, 0.0, 15.6), -0.15, 3.8)
	build_sandbag_wall(root, Vector3(-4.6, 0.0, 14.0), 0.10, 3.2)

	# 4 Rumah Kampung Bertiang Rendah (mengelilingi dataran tengah)
	var h1: Node3D = build_village_house(root, Vector3(-14.0, 0.0, 1.0), 0.0, Color(0.46, 0.34, 0.22, 1.0))
	_collect_lights(h1, night_lights)
	var h2: Node3D = build_village_house(root, Vector3(14.0, 0.0, 1.0), PI, Color(0.42, 0.32, 0.20, 1.0))
	_collect_lights(h2, night_lights)
	var h3: Node3D = build_village_house(root, Vector3(-14.5, 0.0, -16.0), 0.0, Color(0.40, 0.31, 0.21, 1.0))
	_collect_lights(h3, night_lights)
	var h4: Node3D = build_village_house(root, Vector3(14.5, 0.0, -15.5), PI, Color(0.48, 0.36, 0.24, 1.0))
	_collect_lights(h4, night_lights)

	# Gerai Pasar Desa di dataran tengah (pelindung rendah CQB)
	build_market_stall(root, Vector3(-5.8, 0.0, -6.0), 0.0, Color(0.76, 0.28, 0.22, 1.0))
	build_market_stall(root, Vector3(5.8, 0.0, -6.0), 0.0, Color(0.20, 0.48, 0.62, 1.0))
	build_sandbag_wall(root, Vector3(0.0, 0.0, 1.5), 0.0, 3.6)
	build_sandbag_wall(root, Vector3(0.0, 0.0, -14.5), 0.0, 3.8)
	build_concrete_pipe(root, Vector3(8.5, 0.0, -18.5), 0.25)

	# Tangki Air Kayu Tinggi (Timur — Titik Overwatch Kontrak A Z02_C1)
	build_water_tower(root, Vector3(23.0, 0.0, -6.0), 0.0)
	# Menara Tinjau Barat (Sniper Musuh)
	build_watchtower(root, Vector3(-23.0, 0.0, -24.0), 0.50)

	# Balai Raya / Pos Komando Kampung (Utara, Gate B shutter)
	var br_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -37.0), 22.0, 16.0, 5.0)
	_collect_lights(br_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "shutter", 5.6, 3.6, false, Vector3(0.0, 0.0, -29.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.2)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 6.0)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.4, 0.0, -10.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-2.3, 0.0, -10.9)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.2, 0.0, -21.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.4, 0.1, -36.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(4.5, 0.0, 17.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(5.8, 0.0, 17.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.0, -2.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -10.2)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-6.8, 0.1, -40.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.1, -40.5)))

	# Lampu jalan kampung
	for lp: Vector3 in [Vector3(-5.8, 0.0, 19.5), Vector3(5.8, 0.0, 19.5), Vector3(-5.8, 0.0, -0.5), Vector3(5.8, 0.0, -11.5), Vector3(-5.8, 0.0, -26.5), Vector3(5.8, 0.0, -26.5)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Flora tropika & dusun keliling kampung
	var fol_col: Color = pal["foliage"] as Color
	var trees: Array[Vector3] = [
		Vector3(-23.0, 0.0, 26.0), Vector3(-16.0, 0.0, 28.0), Vector3(22.0, 0.0, 26.0),
		Vector3(16.0, 0.0, 28.0), Vector3(-25.0, 0.0, 14.0), Vector3(25.0, 0.0, 14.0),
		Vector3(-26.0, 0.0, -4.0), Vector3(-26.0, 0.0, -15.0), Vector3(26.0, 0.0, -18.0),
		Vector3(-24.0, 0.0, -42.0), Vector3(24.0, 0.0, -42.0), Vector3(-14.0, 0.0, -50.0), Vector3(14.0, 0.0, -50.0)
	]
	for i: int in range(trees.size()):
		build_tropical_tree(root, trees[i], 0.92 + float(i % 3) * 0.2, fol_col)
	build_rock_cluster(root, Vector3(-21.0, 0.0, 16.5), 1.15)
	build_rock_cluster(root, Vector3(21.5, 0.0, 16.5), 1.2)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.22, 26.5)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "morning_fog"))
	}

# ==============================================================================
# ARENA KHUSUS ZON 3: JAMBATAN LOGISTIK (logistics_bridge)
# ==============================================================================
func _build_logistics_bridge_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "BridgeArena"
	var pal: Dictionary = get_biome_palette("logistics_bridge")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_logistics_bridge", pal["ground"] as Color, 0.92, 0.05)
	var m_road: Material = _mat("bridge_road", Color(0.21, 0.22, 0.24, 1.0), 0.90, 0.05)
	var m_line: Material = _mat("road_line", Color(0.88, 0.72, 0.24, 1.0), 0.65, 0.05)
	var m_river: Material = _mat("river_deep", Color(0.08, 0.24, 0.34, 0.92), 0.16, 0.38)
	var m_steel: Material = _mat("truss_steel", Color(0.26, 0.30, 0.33, 1.0), 0.48, 0.72)
	var m_conc: Material = _mat("pier_conc", Color(0.46, 0.47, 0.46, 1.0), 0.90, 0.04)
	var m_wall: Material = _mat("w_logistics_bridge", pal["wall"] as Color, 0.88, 0.08)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Tebing Selatan (z: +12 .. +36) & Tebing Utara (z: -56 .. -24) + Jurang Sungai Tengah
	_add_box(root, Vector3(64.0, 0.8, 24.0), Vector3(0.0, -0.4, 24.0), m_ground, true)
	_add_box(root, Vector3(64.0, 0.8, 32.0), Vector3(0.0, -0.4, -40.0), m_ground, true)
	# Permukaan sungai bawah jambatan
	_add_box(root, Vector3(64.0, 0.10, 36.0), Vector3(0.0, -1.65, -6.0), m_river, false)
	# Dinding tebing sungai kiri/kanan luar jambatan (cegah pemain terjatuh luar peta)
	_add_box(root, Vector3(18.0, 2.2, 0.6), Vector3(-22.0, 1.1, 12.0), m_conc, true)
	_add_box(root, Vector3(18.0, 2.2, 0.6), Vector3(22.0, 1.1, 12.0), m_conc, true)
	_add_box(root, Vector3(18.0, 2.2, 0.6), Vector3(-22.0, 1.1, -24.0), m_conc, true)
	_add_box(root, Vector3(18.0, 2.2, 0.6), Vector3(22.0, 1.1, -24.0), m_conc, true)

	# Perimeter penuh
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Dek Jambatan Utama (x: -13 .. +13, z: -24 .. +12) — termasuk koridor kaki lima tepi!
	_add_box(root, Vector3(26.0, 0.8, 36.0), Vector3(0.0, -0.4, -6.0), m_road, true)
	# Jalan sambungan di tebing selatan & utara
	_add_box(root, Vector3(18.0, 0.04, 24.0), Vector3(0.0, 0.015, 24.0), m_road, false)
	_add_box(root, Vector3(18.0, 0.04, 10.0), Vector3(0.0, 0.015, -28.0), m_road, false)
	for lz: int in range(-26, 32, 6):
		_add_box(root, Vector3(0.28, 0.05, 2.8), Vector3(0.0, 0.022, float(lz)), m_line, false)

	# Rel tepi jambatan & tiang gerbang kekuda keluli (Steel Truss Overhead)
	_add_box(root, Vector3(0.55, 1.35, 36.0), Vector3(-12.75, 0.675, -6.0), m_conc, true)
	_add_box(root, Vector3(0.55, 1.35, 36.0), Vector3(12.75, 0.675, -6.0), m_conc, true)
	for tz: float in [-20.0, -10.0, 0.0, 10.0]:
		_add_box(root, Vector3(0.52, 6.2, 0.52), Vector3(-12.5, 3.1, tz), m_steel, false)
		_add_box(root, Vector3(0.52, 6.2, 0.52), Vector3(12.5, 3.1, tz), m_steel, false)
		_add_box(root, Vector3(25.6, 0.55, 0.55), Vector3(0.0, 6.2, tz), m_steel, false)
	# Rasuk memanjang atas kekuda
	_add_box(root, Vector3(0.45, 0.45, 30.8), Vector3(-12.5, 6.2, -5.0), m_steel, false)
	_add_box(root, Vector3(0.45, 0.45, 30.8), Vector3(12.5, 6.2, -5.0), m_steel, false)
	# Tiang konkrit bawah jambatan
	for pz: float in [-14.0, 2.0]:
		_add_box(root, Vector3(2.8, 3.0, 2.4), Vector3(-8.5, -1.8, pz), m_conc, false)
		_add_box(root, Vector3(2.8, 3.0, 2.4), Vector3(8.5, -1.8, pz), m_conc, false)

	# Plaza Tol Selatan & Gate A (roadblock di z=12.0)
	var booth: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.0)
	_collect_lights(booth, night_lights)
	build_jersey_barrier(root, Vector3(4.5, 0.0, 17.0), 0.0, 3.2)
	build_sandbag_wall(root, Vector3(-4.2, 0.0, 15.6), 0.0, 3.6)
	_add_box(root, Vector3(9.4, 2.4, 0.65), Vector3(-8.2, 1.2, 12.0), m_conc, true)
	_add_box(root, Vector3(9.4, 2.4, 0.65), Vector3(8.2, 1.2, 12.0), m_conc, true)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "roadblock", 6.8, 2.4, false, Vector3(0.0, 0.0, 12.0), 0.0)
	gates["gate_a"] = gate_a

	# Trak Kargo Tentera di atas jambatan (pelindung dinamik 2 lorong + flank sisi!)
	build_cargo_truck(root, Vector3(-5.2, 0.0, 3.0), 0.06, Color(0.24, 0.30, 0.22, 1.0))
	build_cargo_truck(root, Vector3(5.6, 0.0, -7.5), -0.10, Color(0.36, 0.34, 0.26, 1.0))
	build_cargo_truck(root, Vector3(-4.8, 0.0, -16.5), 0.04, Color(0.22, 0.26, 0.28, 1.0))
	build_jersey_barrier(root, Vector3(1.2, 0.0, -1.8), 0.22, 2.8)
	build_sandbag_wall(root, Vector3(2.8, 0.0, -15.0), -0.15, 3.4)
	build_jersey_barrier(root, Vector3(-9.6, 0.0, -8.5), 0.0, 2.4)

	# Dinding Kepala Jambatan Utara & Gate B (blast_gate di z=-26.0)
	_add_box(root, Vector3(25.0, 2.2, 0.85), Vector3(-16.0, 1.1, -26.0), m_wall, true)
	_add_box(root, Vector3(25.0, 2.2, 0.85), Vector3(16.0, 1.1, -26.0), m_wall, true)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, -26.0), 0.0)
	gates["gate_b"] = gate_b

	# Depot & Bunker Radar Utara
	var depot_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -40.0), 24.0, 16.0, 5.2)
	_collect_lights(depot_info["root"] as Node3D, night_lights)

	# Menara Kawalan Utara (Timur: Spawn Sniper Overwatch C1) & Menara Barat
	build_watchtower(root, Vector3(18.5, 0.0, -30.0), 0.0)
	build_watchtower(root, Vector3(-18.5, 0.0, -30.0), 0.0)

	# Tong Meletup & Kotak Bekalan atas jambatan + plaza tol
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.4, 0.0, 5.2)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-0.3, 0.0, 4.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(2.8, 0.0, -5.0)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(1.8, 0.0, -5.6)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.4, 0.0, -14.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.0, 0.1, -39.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(6.2, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.4, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(8.5, 0.0, 0.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(-8.2, 0.0, -11.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.1, -43.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.1, -43.5)))

	# Lampu jambatan & tol
	for lp: Vector3 in [Vector3(-6.2, 0.0, 23.0), Vector3(6.2, 0.0, 23.0), Vector3(-10.5, 0.0, 4.0), Vector3(10.5, 0.0, -6.0), Vector3(-10.5, 0.0, -18.0), Vector3(6.5, 0.0, -30.5)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Pokok tebing sungai & batu
	var fol_col: Color = pal["foliage"] as Color
	for tp: Vector3 in [Vector3(-22.0, 0.0, 24.0), Vector3(22.0, 0.0, 24.0), Vector3(-25.0, 0.0, -45.0), Vector3(25.0, 0.0, -45.0)]:
		build_tropical_tree(root, tp, 1.05, fol_col)
	build_rock_cluster(root, Vector3(-18.0, 0.0, 19.0), 1.1)
	build_rock_cluster(root, Vector3(18.0, 0.0, 19.0), 1.2)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 25.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "overcast"))
	}


# ==============================================================================
# ARENA KHUSUS ZON 4: HUTAN BUKITAN (highland_jungle)
# ==============================================================================
func _build_highland_jungle_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "JungleArena"
	var pal: Dictionary = get_biome_palette("highland_jungle")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_highland_jungle", pal["ground"] as Color, 0.96, 0.02)
	var m_mud: Material = _mat("jungle_mud", Color(0.32, 0.25, 0.16, 1.0), 0.95, 0.02)
	var m_rock: Material = _mat("jungle_cliff", Color(0.30, 0.29, 0.25, 1.0), 0.94, 0.04)
	var m_cap: Material = _mat("jungle_cap", Color(0.20, 0.26, 0.18, 1.0), 0.92, 0.03)

	# Tanah bukit hutan & laluan denai berlumpur
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(8.5, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_mud, false)
	_add_box(root, Vector3(36.0, 0.04, 6.8), Vector3(0.0, 0.016, -7.5), m_mud, false)

	# Perimeter dinding tebing batu berlumut
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_rock, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_rock, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_rock, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_rock, m_cap)

	# Kem Tinjau Selatan & Sekatan Kayu Balak (Gate A roadblock di z=10.0)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 17.5), 0.18)
	_collect_lights(hut_s, night_lights)
	build_fallen_log(root, Vector3(-4.2, 0.0, 15.0), 0.12, 4.2)
	build_rock_cluster(root, Vector3(6.8, 0.0, 17.0), 1.05)
	build_sandbag_wall(root, Vector3(4.5, 0.0, 14.0), -0.18, 3.2)

	build_timber_fence(root, Vector3(-17.8, 0.0, 10.0), 27.6, 0.0)
	build_timber_fence(root, Vector3(17.8, 0.0, 10.0), 27.6, 0.0)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "roadblock", 6.4, 2.4, false, Vector3(0.0, 0.0, 10.0), 0.0)
	gates["gate_a"] = gate_a

	# Khemah Tentera & Balak Tumbang di laman tengah hutan
	var t1: Node3D = build_camp_tent(root, Vector3(-13.5, 0.0, -1.5), 0.0, Color(0.24, 0.30, 0.18, 1.0))
	_collect_lights(t1, night_lights)
	var t2: Node3D = build_camp_tent(root, Vector3(13.5, 0.0, -4.5), PI, Color(0.38, 0.34, 0.22, 1.0))
	_collect_lights(t2, night_lights)
	var t3: Node3D = build_camp_tent(root, Vector3(-14.5, 0.0, -16.5), 0.0, Color(0.26, 0.32, 0.20, 1.0))
	_collect_lights(t3, night_lights)

	build_fallen_log(root, Vector3(-4.2, 0.0, -3.5), 0.18, 4.0)
	build_fallen_log(root, Vector3(4.2, 0.0, -11.5), -0.22, 4.2)
	build_sandbag_wall(root, Vector3(0.0, 0.0, -19.5), 0.0, 3.8)
	build_rock_cluster(root, Vector3(10.2, 0.0, -18.5), 1.15)

	# Pelantar Overwatch Timur (Z04_C1) & Menara Tinjau Barat (Sniper Musuh)
	build_water_tower(root, Vector3(21.5, 0.0, -12.0), 0.0)
	build_watchtower(root, Vector3(-22.5, 0.0, -24.0), 0.45)

	# Bunker Markas Hutan Utara (Gate B shutter di z=-29.0)
	var hq_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -37.0), 22.0, 16.0, 5.0)
	_collect_lights(hq_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "shutter", 5.6, 3.6, false, Vector3(0.0, 0.0, -29.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-2.6, 0.0, 5.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.5, 0.0, 5.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.8, 0.0, -9.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-0.7, 0.0, -10.2)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.8, 0.0, -21.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.6, 0.1, -36.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.2, 0.0, 20.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.4, 0.0, 20.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-8.2, 0.0, -3.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -10.8)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.0, 0.1, -40.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.0, 0.1, -40.5)))

	# Lampu kem hutan (menyala masa kabus tebal/hujan lebat/malam)
	for lp: Vector3 in [Vector3(-5.8, 0.0, 21.0), Vector3(5.8, 0.0, 21.0), Vector3(-6.2, 0.0, -1.5), Vector3(6.2, 0.0, -12.5), Vector3(-6.0, 0.0, -26.5), Vector3(6.0, 0.0, -26.5)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Kanopi hutan bukitan tebal di sekeliling perimeter (elak ruang tengah & garis pandang)
	var fol_col: Color = pal["foliage"] as Color
	var trees: Array[Vector3] = [
		Vector3(-24.0, 0.0, 28.0), Vector3(-16.0, 0.0, 29.0), Vector3(16.0, 0.0, 29.0), Vector3(24.0, 0.0, 28.0),
		Vector3(-26.0, 0.0, 17.0), Vector3(-20.0, 0.0, 21.0), Vector3(24.5, 0.0, 18.0), Vector3(26.5, 0.0, 4.0),
		Vector3(-26.5, 0.0, 3.0), Vector3(-26.5, 0.0, -7.0), Vector3(-26.0, 0.0, -17.0), Vector3(26.5, 0.0, -21.0),
		Vector3(-24.5, 0.0, -40.0), Vector3(24.5, 0.0, -40.0), Vector3(-17.0, 0.0, -49.0), Vector3(17.0, 0.0, -49.0),
		Vector3(0.0, 0.0, -51.0)
	]
	for i: int in range(trees.size()):
		build_tropical_tree(root, trees[i], 1.12 + float(i % 4) * 0.16, fol_col)
	build_rock_cluster(root, Vector3(-21.0, 0.0, 13.0), 1.2)
	build_rock_cluster(root, Vector3(22.0, 0.0, 14.5), 1.25)
	build_rock_cluster(root, Vector3(-21.5, 0.0, -7.5), 1.1)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "morning_fog"))
	}

# ==============================================================================
# ARENA KHUSUS ZON 5: STESEN PEMANCAR (relay_station)
# ==============================================================================
func _build_relay_station_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "RelayArena"
	var pal: Dictionary = get_biome_palette("relay_station")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_relay_station", pal["ground"] as Color, 0.90, 0.06)
	var m_pad: Material = _mat("relay_pad", Color(0.28, 0.30, 0.32, 1.0), 0.88, 0.10)
	var m_hazard: Material = _mat("relay_hazard", Color(0.88, 0.64, 0.16, 1.0), 0.56, 0.18)
	var m_wall: Material = _mat("w_relay_station", pal["wall"] as Color, 0.86, 0.12)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Pelantar konkrit atas bukit & laluan servis kabel
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(12.0, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_pad, false)
	_add_box(root, Vector3(44.0, 0.04, 8.0), Vector3(0.0, 0.016, -6.0), m_pad, false)
	for lz: int in range(-28, 28, 8):
		_add_box(root, Vector3(0.32, 0.05, 3.0), Vector3(0.0, 0.022, float(lz)), m_hazard, false)

	# Perimeter konkrit keselamatan
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Pondok Kawalan Selatan & Sekatan Keselamatan (Gate A blast_gate di z=10.5)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.12)
	_collect_lights(hut_s, night_lights)
	build_jersey_barrier(root, Vector3(4.5, 0.0, 16.5), -0.10, 3.2)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, 15.0), 0.08, 3.2)

	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(-17.4, 1.8, 10.5), m_wall, true)
	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(17.4, 1.8, 10.5), m_wall, true)
	_add_box(root, Vector3(28.4, 0.26, 1.05), Vector3(-17.4, 3.7, 10.5), m_hazard, false)
	_add_box(root, Vector3(28.4, 0.26, 1.05), Vector3(17.4, 3.7, 10.5), m_hazard, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 10.5), 0.0)
	gates["gate_a"] = gate_a

	# Piring Satelit Besar, Menara Pemancar Merah-Putih & Bank Generator
	build_satellite_dish(root, Vector3(-12.5, 0.0, -5.0), 0.45)
	build_radio_mast(root, Vector3(14.5, 0.0, -8.5))
	build_generator_unit(root, Vector3(-13.5, 0.0, -19.5), 0.0)
	build_generator_unit(root, Vector3(12.5, 0.0, 1.5), PI * 0.5)

	# Pelindung tengah konkrit & guni pasir
	build_jersey_barrier(root, Vector3(0.0, 0.0, 2.0), 0.0, 3.4)
	build_sandbag_wall(root, Vector3(-4.8, 0.0, -11.5), 0.22, 3.2)
	build_sandbag_wall(root, Vector3(4.8, 0.0, -13.5), -0.22, 3.2)
	build_jersey_barrier(root, Vector3(0.0, 0.0, -22.5), 0.0, 3.6)

	# Menara Tinjau Overwatch Timur (Z05_C1) & Barat (Sniper Musuh)
	build_watchtower(root, Vector3(20.5, 0.0, -18.0), -0.42)
	build_watchtower(root, Vector3(-20.5, 0.0, -24.0), 0.45)

	# Bangunan Kawalan Utama Pemancar (Utara, Gate B blast_gate di z=-31.0)
	var ctrl_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.2)
	_collect_lights(ctrl_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.2)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 5.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-9.8, 0.0, -19.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(9.0, 0.0, 1.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.4, 0.0, -23.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.0, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.0)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.0)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, -1.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.4, 0.0, -10.0)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu kawasan stesen pemancar
	for lp: Vector3 in [Vector3(-6.0, 0.0, 22.0), Vector3(6.0, 0.0, 22.0), Vector3(-6.2, 0.0, 0.5), Vector3(6.2, 0.0, -16.0), Vector3(-6.2, 0.0, -28.0), Vector3(6.2, 0.0, -28.0)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Pokok bukit & batu sekeliling
	var fol_col: Color = pal["foliage"] as Color
	for tp: Vector3 in [Vector3(-23.0, 0.0, 26.0), Vector3(23.0, 0.0, 26.0), Vector3(-25.0, 0.0, -45.0), Vector3(25.0, 0.0, -45.0), Vector3(-26.0, 0.0, 2.0), Vector3(26.0, 0.0, 2.0)]:
		build_tropical_tree(root, tp, 0.95, fol_col)
	build_rock_cluster(root, Vector3(-22.0, 0.0, 18.0), 1.3)
	build_rock_cluster(root, Vector3(22.0, 0.0, 18.0), 1.25)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "dusk"))
	}


# ==============================================================================
# ARENA KHUSUS ZON 6: LOJI KUASA (power_plant)
# ==============================================================================
func _build_power_plant_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "PowerPlantArena"
	var pal: Dictionary = get_biome_palette("power_plant")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_power_plant", pal["ground"] as Color, 0.90, 0.08)
	var m_slab: Material = _mat("pp_slab", Color(0.24, 0.26, 0.27, 1.0), 0.88, 0.12)
	var m_hazard: Material = _mat("pp_hazard", Color(0.92, 0.72, 0.16, 1.0), 0.54, 0.16)
	var m_wall: Material = _mat("w_power_plant", pal["wall"] as Color, 0.86, 0.14)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Lantai konkrit industri & laluan servis berkuning
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(11.5, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_slab, false)
	_add_box(root, Vector3(44.0, 0.04, 7.6), Vector3(0.0, 0.016, -8.5), m_slab, false)
	for lz: int in range(-28, 28, 6):
		_add_box(root, Vector3(0.30, 0.05, 2.6), Vector3(0.0, 0.022, float(lz)), m_hazard, false)

	# Perimeter dinding industri bertulang
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Pos Kawalan Selatan & Sekatan Blast Gate A (z=10.5)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.12)
	_collect_lights(hut_s, night_lights)
	build_jersey_barrier(root, Vector3(4.6, 0.0, 16.5), -0.08, 3.2)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, 15.0), 0.06, 3.2)

	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(-17.4, 1.8, 10.5), m_wall, true)
	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(17.4, 1.8, 10.5), m_wall, true)
	_add_box(root, Vector3(28.4, 0.28, 1.08), Vector3(-17.4, 3.72, 10.5), m_hazard, false)
	_add_box(root, Vector3(28.4, 0.28, 1.08), Vector3(17.4, 3.72, 10.5), m_hazard, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 10.5), 0.0)
	gates["gate_a"] = gate_a

	# 2 Transformer Besar (Pencawang Barat & Timur) + Paip Wap Overhead
	build_transformer_bank(root, Vector3(-13.0, 0.0, -4.5), 0.0)
	build_transformer_bank(root, Vector3(12.5, 0.0, -18.5), PI)
	build_steam_gantry(root, Vector3(0.0, 0.0, -10.5), 26.0)
	build_generator_unit(root, Vector3(-13.2, 0.0, -20.5), 0.0)

	# Pelindung rendah konkrit, paip konkrit & guni pasir
	build_jersey_barrier(root, Vector3(-4.2, 0.0, 2.2), 0.14, 3.0)
	build_concrete_pipe(root, Vector3(7.6, 0.0, 0.2), 0.30)
	build_sandbag_wall(root, Vector3(3.8, 0.0, -12.5), -0.18, 3.4)
	build_jersey_barrier(root, Vector3(-3.8, 0.0, -23.0), 0.0, 3.2)

	# 2 Menara Penyejuk Besar (Mercu tanda industri belakang dewan turbin!)
	build_cooling_tower(root, Vector3(-20.5, 0.0, -42.5))
	build_cooling_tower(root, Vector3(20.5, 0.0, -42.5))

	# Menara Tinjau Overwatch Timur (Z06_C1) & Menara Sniper Barat
	build_watchtower(root, Vector3(20.5, 0.0, -4.5), -0.38)
	build_watchtower(root, Vector3(-20.5, 0.0, -24.0), 0.45)

	# Dewan Turbin Utama Utara (Gate B shutter di z=-31.0)
	var turb_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.2)
	_collect_lights(turb_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "shutter", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.2)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 5.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-7.6, 0.0, -4.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(7.2, 0.0, -18.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.2, 0.0, -24.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.0, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.0)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.0)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, 1.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -9.0)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu kawasan loji kuasa
	for lp: Vector3 in [Vector3(-6.0, 0.0, 22.0), Vector3(6.0, 0.0, 22.0), Vector3(-6.2, 0.0, 0.0), Vector3(6.2, 0.0, -15.5), Vector3(-6.2, 0.0, -28.0), Vector3(6.2, 0.0, -28.0)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Sedikit batu & pokok pinggir zon perindustrian
	var fol_col: Color = pal["foliage"] as Color
	for tp: Vector3 in [Vector3(-25.0, 0.0, 27.0), Vector3(25.0, 0.0, 27.0), Vector3(-26.5, 0.0, 4.0), Vector3(26.5, 0.0, 6.0)]:
		build_tropical_tree(root, tp, 0.90, fol_col)
	build_rock_cluster(root, Vector3(-22.0, 0.0, 18.0), 1.15)
	build_rock_cluster(root, Vector3(22.0, 0.0, 18.0), 1.2)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "noon_clear"))
	}

# ==============================================================================
# ARENA KHUSUS ZON 7: KEM TEBUSAN (hostage_compound)
# ==============================================================================
func _build_hostage_compound_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "CompoundArena"
	var pal: Dictionary = get_biome_palette("hostage_compound")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_hostage_compound", pal["ground"] as Color, 0.95, 0.02)
	var m_yard: Material = _mat("hc_yard", Color(0.29, 0.27, 0.24, 1.0), 0.92, 0.05)
	var m_trim: Material = _mat("hc_trim", Color(0.76, 0.24, 0.20, 1.0), 0.58, 0.14)
	var m_wall: Material = _mat("w_hostage_compound", pal["wall"] as Color, 0.90, 0.08)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Laman tahanan berdebu & laluan perbarisan tengah
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(13.0, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_yard, false)
	_add_box(root, Vector3(44.0, 0.04, 7.6), Vector3(0.0, 0.016, -9.5), m_yard, false)
	for lz: int in range(-28, 28, 7):
		_add_box(root, Vector3(0.30, 0.05, 2.4), Vector3(0.0, 0.022, float(lz)), m_trim, false)

	# Dinding kubu tinggi kem tahanan
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Pondok Keselamatan Selatan & Pagar Masuk Utama (Gate A blast_gate di z=11.0)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.10)
	_collect_lights(hut_s, night_lights)
	build_jersey_barrier(root, Vector3(4.6, 0.0, 17.0), -0.08, 3.2)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, 15.5), 0.08, 3.2)

	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(-17.4, 1.8, 11.0), m_wall, true)
	_add_box(root, Vector3(28.0, 3.6, 0.9), Vector3(17.4, 1.8, 11.0), m_wall, true)
	_add_box(root, Vector3(28.4, 0.24, 1.05), Vector3(-17.4, 3.7, 11.0), m_trim, false)
	_add_box(root, Vector3(28.4, 0.24, 1.05), Vector3(17.4, 3.7, 11.0), m_trim, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 11.0), 0.0)
	gates["gate_a"] = gate_a

	# 2 Blok Sel Tahanan (susun atur selang-seli CQB) + Pagar Kawat Berduri
	var cb1: Node3D = build_cell_block(root, Vector3(-14.0, 0.0, -3.5), 0.0)
	_collect_lights(cb1, night_lights)
	var cb2: Node3D = build_cell_block(root, Vector3(13.8, 0.0, -18.0), PI)
	_collect_lights(cb2, night_lights)

	build_wire_fence(root, Vector3(12.2, 0.0, 1.5), 7.6, 0.0)
	build_wire_fence(root, Vector3(-12.2, 0.0, -17.5), 7.6, 0.0)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, 2.0), 0.14, 3.2)
	build_jersey_barrier(root, Vector3(3.8, 0.0, -6.5), -0.18, 3.0)
	build_sandbag_wall(root, Vector3(0.0, 0.0, -21.5), 0.0, 3.6)

	# Menara Sorot Overwatch Timur (Z07_C1) & Menara Sniper Barat
	build_watchtower(root, Vector3(21.0, 0.0, -6.5), -0.40)
	build_watchtower(root, Vector3(-21.0, 0.0, -24.5), 0.45)

	# Blok Tahanan Utama Utara (Gate B blast_gate di z=-31.0)
	var main_blk: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.2)
	_collect_lights(main_blk["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 6.4)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-8.2, 0.0, -3.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(8.2, 0.0, -18.0)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.4, 0.0, -24.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.0, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, 3.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.4, 0.0, -9.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu sorot kem tahanan
	for lp: Vector3 in [Vector3(-6.0, 0.0, 22.0), Vector3(6.0, 0.0, 22.0), Vector3(-6.2, 0.0, 0.0), Vector3(6.2, 0.0, -13.5), Vector3(-6.2, 0.0, -28.0), Vector3(6.2, 0.0, -28.0)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Flora kering perimeter & batu
	var fol_col: Color = pal["foliage"] as Color
	for tp: Vector3 in [Vector3(-24.0, 0.0, 27.0), Vector3(24.0, 0.0, 27.0), Vector3(-25.0, 0.0, -45.0), Vector3(25.0, 0.0, -45.0)]:
		build_tropical_tree(root, tp, 0.94, fol_col)
	build_rock_cluster(root, Vector3(-22.0, 0.0, 17.5), 1.15)
	build_rock_cluster(root, Vector3(22.0, 0.0, 17.5), 1.2)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "night_clear"))
	}


# ==============================================================================
# ARENA KHUSUS ZON 8: KUBU KONKRIT (concrete_citadel)
# ==============================================================================
func _build_concrete_citadel_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "CitadelArena"
	var pal: Dictionary = get_biome_palette("concrete_citadel")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_concrete_citadel", pal["ground"] as Color, 0.90, 0.08)
	var m_slab: Material = _mat("cc_slab", Color(0.24, 0.26, 0.28, 1.0), 0.88, 0.14)
	var m_trim: Material = _mat("cc_teal", pal["accent"] as Color, 0.56, 0.24)
	var m_wall: Material = _mat("w_concrete_citadel", pal["wall"] as Color, 0.88, 0.12)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Laman konkrit berkubu & laluan serbuan tengah
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(13.0, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_slab, false)
	_add_box(root, Vector3(44.0, 0.04, 7.6), Vector3(0.0, 0.016, -9.5), m_slab, false)
	for lz: int in range(-28, 28, 7):
		_add_box(root, Vector3(0.32, 0.05, 2.6), Vector3(0.0, 0.022, float(lz)), m_trim, false)

	# Dinding kubu bertulang luar
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Pondok Pos Selatan, Perangkap Kereta Kebal & Gate A (blast_gate di z=11.0)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.08)
	_collect_lights(hut_s, night_lights)
	build_czech_hedgehog(root, Vector3(-4.2, 0.0, 15.8), 0.35)
	build_czech_hedgehog(root, Vector3(4.5, 0.0, 15.8), -0.25)
	build_jersey_barrier(root, Vector3(4.8, 0.0, 19.2), -0.06, 3.2)

	_add_box(root, Vector3(28.0, 3.8, 1.0), Vector3(-17.4, 1.9, 11.0), m_wall, true)
	_add_box(root, Vector3(28.0, 3.8, 1.0), Vector3(17.4, 1.9, 11.0), m_wall, true)
	_add_box(root, Vector3(28.4, 0.28, 1.16), Vector3(-17.4, 3.92, 11.0), m_trim, false)
	_add_box(root, Vector3(28.4, 0.28, 1.16), Vector3(17.4, 3.92, 11.0), m_trim, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 11.0), 0.0)
	gates["gate_a"] = gate_a

	# 2 Bastion Konkrit + Meriam Anti-Udara / Turret (Barat & Timur) + Gerbang Laluan Atas
	build_citadel_turret(root, Vector3(-14.0, 0.0, -4.5), 0.18)
	build_citadel_turret(root, Vector3(13.8, 0.0, -18.5), -0.22)
	build_citadel_arch(root, Vector3(0.0, 0.0, -11.5), 28.0)

	# Perangkap keluli & pelindung konkrit di halaman kubu
	build_czech_hedgehog(root, Vector3(-4.2, 0.0, 2.2), 0.40)
	build_jersey_barrier(root, Vector3(4.2, 0.0, -2.5), -0.18, 3.2)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, -15.0), 0.16, 3.4)
	build_jersey_barrier(root, Vector3(0.0, 0.0, -23.0), 0.0, 3.6)

	# Menara Tinjau Overwatch Timur (Z08_C1) & Menara Sniper Barat
	build_watchtower(root, Vector3(21.0, 0.0, -4.5), -0.38)
	build_watchtower(root, Vector3(-21.0, 0.0, -24.5), 0.45)

	# Kubu Komando Utama Utara (Gate B blast_gate di z=-31.0)
	var cmd_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.2)
	_collect_lights(cmd_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 6.4)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-8.4, 0.0, -4.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(8.2, 0.0, -18.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.6, 0.0, -24.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.2, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, 3.0)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -8.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu kawasan kubu konkrit
	for lp: Vector3 in [Vector3(-6.0, 0.0, 22.0), Vector3(6.0, 0.0, 22.0), Vector3(-6.2, 0.0, -0.5), Vector3(6.2, 0.0, -14.5), Vector3(-6.2, 0.0, -28.0), Vector3(6.2, 0.0, -28.0)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Batu & pokok lasak pinggir kubu
	var fol_col: Color = pal["foliage"] as Color
	for tp: Vector3 in [Vector3(-24.5, 0.0, 27.5), Vector3(24.5, 0.0, 27.5), Vector3(-25.5, 0.0, -45.0), Vector3(25.5, 0.0, -45.0)]:
		build_tropical_tree(root, tp, 0.90, fol_col)
	build_rock_cluster(root, Vector3(-22.5, 0.0, 17.5), 1.25)
	build_rock_cluster(root, Vector3(22.5, 0.0, 17.5), 1.25)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "dawn_clear"))
	}

# ==============================================================================
# ARENA KHUSUS ZON 9: TEROWONG BUNKER (bunker_tunnels)
# ==============================================================================
func _build_bunker_tunnels_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "BunkerTunnelsArena"
	var pal: Dictionary = get_biome_palette("bunker_tunnels")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_bunker_tunnels", pal["ground"] as Color, 0.90, 0.14)
	var m_lane: Material = _mat("bt_lane", Color(0.28, 0.30, 0.32, 1.0), 0.84, 0.18)
	var m_red: Material = _mat("bt_red", pal["accent"] as Color, 0.50, 0.22)
	var m_wall: Material = _mat("w_bunker_tunnels", pal["wall"] as Color, 0.88, 0.16)
	var m_cap: Material = _mat("bt_rib", Color(0.14, 0.16, 0.18, 1.0), 0.72, 0.42)
	var m_strip: Material = _mat_unshaded("bt_strip", Color(1.0, 0.78, 0.42, 1.0))

	# Lantai konkrit bawah tanah & jalur panduan merah
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(13.5, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_lane, false)
	for lz: int in range(-28, 28, 6):
		_add_box(root, Vector3(0.32, 0.05, 2.8), Vector3(0.0, 0.022, float(lz)), m_red, false)

	# Dinding bunker tinggi (8.6m) & bumbung kebal (tinggi 8.8m supaya kamera menara selamat!)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	# Sambungan dinding atas & rasuk bumbung terowong
	_add_box(root, Vector3(64.0, 0.6, 92.0), Vector3(0.0, 8.9, -10.0), m_cap, false)
	for rz: int in range(-48, 34, 10):
		_add_box(root, Vector3(64.0, 0.72, 1.0), Vector3(0.0, 8.3, float(rz)), m_wall, false)
		_add_box(root, Vector3(3.2, 0.14, 0.36), Vector3(0.0, 7.88, float(rz)), m_strip, false)
		var clt: OmniLight3D = OmniLight3D.new()
		clt.light_color = Color(1.0, 0.84, 0.58, 1.0)
		clt.light_energy = 2.4
		clt.omni_range = 17.0
		clt.position = Vector3(0.0, 7.3, float(rz))
		root.add_child(clt)
		night_lights.append(clt)

	# Bilik Kedap Udara Selatan (Airlock) & Gate A (blast_gate di z=11.0)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-9.5, 0.0, 18.0), 0.10)
	_collect_lights(hut_s, night_lights)
	build_ammo_rack(root, Vector3(11.8, 0.0, 18.0), PI * 0.5)
	build_jersey_barrier(root, Vector3(-3.8, 0.0, 15.2), 0.08, 3.0)
	build_jersey_barrier(root, Vector3(4.2, 0.0, 15.6), -0.08, 3.0)

	_add_box(root, Vector3(28.0, 4.4, 1.1), Vector3(-17.4, 2.2, 11.0), m_wall, true)
	_add_box(root, Vector3(28.0, 4.4, 1.1), Vector3(17.4, 2.2, 11.0), m_wall, true)
	_add_box(root, Vector3(28.4, 0.28, 1.25), Vector3(-17.4, 4.5, 11.0), m_red, false)
	_add_box(root, Vector3(28.4, 0.28, 1.25), Vector3(17.4, 4.5, 11.0), m_red, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 11.0), 0.0)
	gates["gate_a"] = gate_a

	# Tiang Sokongan Terowong Besar & Rak Peluru (laluan tengah bebas untuk LOS & serbuan!)
	build_bunker_pillar(root, Vector3(-12.5, 0.0, 0.5))
	build_bunker_pillar(root, Vector3(12.5, 0.0, 0.5))
	build_bunker_pillar(root, Vector3(-12.5, 0.0, -17.5))
	build_bunker_pillar(root, Vector3(12.5, 0.0, -17.5))
	build_ammo_rack(root, Vector3(-13.8, 0.0, -8.5), 0.0)
	build_ammo_rack(root, Vector3(13.8, 0.0, -9.5), PI)

	# Pelindung rendah konkrit & paip dalam koridor terowong
	build_jersey_barrier(root, Vector3(-4.2, 0.0, 2.5), 0.14, 3.0)
	build_concrete_pipe(root, Vector3(7.8, 0.0, 0.5), 0.22)
	build_sandbag_wall(root, Vector3(4.0, 0.0, -12.5), -0.18, 3.2)
	build_jersey_barrier(root, Vector3(-3.8, 0.0, -23.0), 0.0, 3.2)

	# Balkoni Overwatch Timur (Z09_C1 — y=4.2) & Menara Sniper Barat (bawah siling 8.9m)
	build_water_tower(root, Vector3(21.0, 0.0, -5.5), 0.0)
	build_watchtower(root, Vector3(-21.0, 0.0, -24.5), 0.45)

	# Bilik Teras Hulu Utara (Gate B blast_gate di z=-31.0)
	var core_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.2)
	_collect_lights(core_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 6.4)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-8.4, 0.0, -8.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(8.2, 0.0, -9.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.4, 0.0, -24.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.0, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, 2.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -14.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu dinding bunker (aktif dalam interior_dark & bertukar merah dalam emergency_red)
	for lp: Vector3 in [Vector3(-6.0, 0.0, 22.0), Vector3(6.0, 0.0, 22.0), Vector3(-6.4, 0.0, -5.0), Vector3(6.4, 0.0, -18.5)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 28.0)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "interior_dark"))
	}


# ==============================================================================
# ARENA KHUSUS ZON 10: MENARA SATELIT (satellite_spire — Klimaks Akhir)
# ==============================================================================
func _build_satellite_spire_arena(cfg: Dictionary) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "SatelliteSpireArena"
	var pal: Dictionary = get_biome_palette("satellite_spire")

	var gates: Dictionary = {}
	var props: Array[Node3D] = []
	var night_lights: Array[Light3D] = []

	var m_ground: Material = _mat("g_satellite_spire", pal["ground"] as Color, 0.88, 0.14)
	var m_deck: Material = _mat("ss_deck", Color(0.20, 0.22, 0.26, 1.0), 0.84, 0.20)
	var m_gold: Material = _mat("ss_gold", pal["accent"] as Color, 0.45, 0.42)
	var m_wall: Material = _mat("w_satellite_spire", pal["wall"] as Color, 0.84, 0.18)
	var m_cap: Material = _mat("wall_cap", Color(0.22, 0.24, 0.25, 1.0), 0.80, 0.15)

	# Dek puncak menara logam & laluan tengah bertrim emas
	_add_box(root, Vector3(64.0, 0.8, 92.0), Vector3(0.0, -0.4, -10.0), m_ground, true)
	_add_box(root, Vector3(14.0, 0.04, 78.0), Vector3(0.0, 0.015, -10.0), m_deck, false)
	_add_box(root, Vector3(44.0, 0.04, 7.6), Vector3(0.0, 0.016, -9.5), m_deck, false)
	for lz: int in range(-28, 22, 7):
		_add_box(root, Vector3(0.32, 0.05, 2.6), Vector3(0.0, 0.022, float(lz)), m_gold, false)

	# Perimeter kubu puncak dengan pagar tinggi keluli
	_build_perimeter_wall(root, Vector3(0.0, 0.0, -56.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(0.0, 0.0, 36.0), 64.0, 0.0, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(-32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)
	_build_perimeter_wall(root, Vector3(32.0, 0.0, -10.0), 92.0, PI * 0.5, m_wall, m_cap)

	# Helipad Pendaratan Selatan (Titik Mula & Ekstrak Akhir)
	var hpad: Node3D = build_helipad_pad(root, Vector3(0.0, 0.0, 26.5))
	_collect_lights(hpad, night_lights)
	var hut_s: Node3D = build_guard_hut(root, Vector3(-10.5, 0.0, 17.8), 0.08)
	_collect_lights(hut_s, night_lights)
	build_jersey_barrier(root, Vector3(4.8, 0.0, 16.2), -0.08, 3.2)
	build_sandbag_wall(root, Vector3(-4.2, 0.0, 15.2), 0.08, 3.2)

	# Dinding Blast Gate A (z=11.0)
	_add_box(root, Vector3(28.0, 3.8, 1.0), Vector3(-17.4, 1.9, 11.0), m_wall, true)
	_add_box(root, Vector3(28.0, 3.8, 1.0), Vector3(17.4, 1.9, 11.0), m_wall, true)
	_add_box(root, Vector3(28.4, 0.28, 1.16), Vector3(-17.4, 3.92, 11.0), m_gold, false)
	_add_box(root, Vector3(28.4, 0.28, 1.16), Vector3(17.4, 3.92, 11.0), m_gold, false)
	var gate_a: Node3D = _spawn_gate(root, "gate_a", "blast_gate", 6.4, 3.5, false, Vector3(0.0, 0.0, 11.0), 0.0)
	gates["gate_a"] = gate_a

	# 2 Susunan Radar Besar (Barat & Timur) + Pelindung Dek Puncak
	build_radar_array(root, Vector3(-13.8, 0.0, -4.5), 0.28)
	build_radar_array(root, Vector3(13.8, 0.0, -18.5), -0.28)
	build_generator_unit(root, Vector3(-13.2, 0.0, -20.5), 0.0)
	build_czech_hedgehog(root, Vector3(-4.2, 0.0, 2.2), 0.35)
	build_jersey_barrier(root, Vector3(4.2, 0.0, -2.5), -0.18, 3.2)
	build_sandbag_wall(root, Vector3(-3.8, 0.0, -14.8), 0.16, 3.4)
	build_jersey_barrier(root, Vector3(0.0, 0.0, -23.0), 0.0, 3.6)

	# Menara Tinjau Overwatch Timur (Z10_C1) & Menara Sniper Barat
	build_watchtower(root, Vector3(21.0, 0.0, -4.5), -0.38)
	build_watchtower(root, Vector3(-21.0, 0.0, -24.5), 0.45)

	# Teras Menara Satelit Utara (Gate B blast_gate di z=-31.0) + Puncak Menara 24m!
	var spire_info: Dictionary = build_warehouse_shell(root, Vector3(0.0, 0.0, -39.0), 24.0, 16.0, 5.4)
	_collect_lights(spire_info["root"] as Node3D, night_lights)
	var gate_b: Node3D = _spawn_gate(root, "gate_b", "blast_gate", 5.6, 3.6, false, Vector3(0.0, 0.0, -31.0), 0.0)
	gates["gate_b"] = gate_b
	build_satellite_spire_tower(root, Vector3(0.0, 0.0, -50.8))

	# Tong Meletup Berantai & Kotak Bekalan
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-3.0, 0.0, 6.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-1.9, 0.0, 6.4)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-8.4, 0.0, -4.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(8.2, 0.0, -18.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(3.6, 0.0, -24.8)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(4.2, 0.1, -38.5)))
	props.append(_spawn_prop(root, "explosive_barrel", "none", Vector3(-4.2, 0.1, -38.5)))

	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(5.6, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(6.8, 0.0, 21.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.6, 0.0, 3.0)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.6, 0.0, -8.5)))
	props.append(_spawn_prop(root, "wooden_crate", "ammo", Vector3(-7.8, 0.1, -42.5)))
	props.append(_spawn_prop(root, "wooden_crate", "medkit", Vector3(7.8, 0.1, -42.5)))

	# Lampu sorot puncak menara
	for lp: Vector3 in [Vector3(-6.4, 0.0, 22.0), Vector3(6.4, 0.0, 22.0), Vector3(-6.2, 0.0, -0.5), Vector3(6.2, 0.0, -14.5), Vector3(-6.2, 0.0, -28.0), Vector3(6.2, 0.0, -28.0)]:
		var lt: Light3D = build_street_lamp(root, lp)
		if lt != null:
			night_lights.append(lt)

	# Gugusan batu puncak gunung
	build_rock_cluster(root, Vector3(-23.0, 0.0, 17.5), 1.3)
	build_rock_cluster(root, Vector3(23.0, 0.0, 17.5), 1.3)
	build_rock_cluster(root, Vector3(-23.5, 0.0, -44.0), 1.45)
	build_rock_cluster(root, Vector3(23.5, 0.0, -44.0), 1.45)

	return {
		"root": root,
		"spawn_pos": cfg.get("spawn_pos", Vector3(0.0, 0.15, 27.5)),
		"spawn_yaw": float(cfg.get("spawn_yaw", 0.0)),
		"gates": gates,
		"props": props,
		"target_spawns": [],
		"night_lights": night_lights,
		"weather_id": str(cfg.get("weather", "storm_dusk"))
	}

# ==============================================================================
# MODUL STRUKTUR BAHARU FASA 8B (Menara Satelit & Helipad Akhir)
# ==============================================================================
func build_helipad_pad(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_pad: Material = _mat("hp_conc", Color(0.22, 0.24, 0.28, 1.0), 0.90, 0.12)
	var m_gold: Material = _mat("ss_gold", Color(0.94, 0.75, 0.30, 1.0), 0.45, 0.42)
	var m_beacon: Material = _mat_unshaded("hp_beacon", Color(0.28, 0.96, 0.56, 1.0))

	_add_cyl(holder, 5.2, 5.4, 0.10, Vector3(0.0, 0.04, 0.0), m_pad, 16)
	# Tanda huruf H emas atas helipad
	_add_box(holder, Vector3(0.45, 0.12, 3.6), Vector3(-1.3, 0.06, 0.0), m_gold, false)
	_add_box(holder, Vector3(0.45, 0.12, 3.6), Vector3(1.3, 0.06, 0.0), m_gold, false)
	_add_box(holder, Vector3(2.8, 0.12, 0.45), Vector3(0.0, 0.06, 0.0), m_gold, false)
	# 4 lampu penanda sudut
	for sx: float in [-4.0, 4.0]:
		for sz: float in [-4.0, 4.0]:
			_add_box(holder, Vector3(0.28, 0.22, 0.28), Vector3(sx, 0.14, sz), m_beacon, false)
	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(0.32, 0.95, 0.62, 1.0)
	lt.light_energy = 1.9
	lt.omni_range = 11.0
	lt.position = Vector3(0.0, 1.4, 0.0)
	holder.add_child(lt)
	return holder

func build_radar_array(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_base: Material = _mat("ra_base", Color(0.28, 0.30, 0.34, 1.0), 0.88, 0.18)
	var m_steel: Material = _mat("ra_steel", Color(0.18, 0.20, 0.24, 1.0), 0.48, 0.72)
	var m_gold: Material = _mat("ss_gold", Color(0.94, 0.75, 0.30, 1.0), 0.45, 0.42)
	var m_red: Material = _mat_unshaded("beacon_red", Color(1.0, 0.18, 0.16, 1.0))

	_add_box(holder, Vector3(5.6, 0.45, 4.8), Vector3(0.0, 0.225, 0.0), m_base, false)
	_add_cyl(holder, 0.70, 0.95, 2.5, Vector3(0.0, 1.65, 0.0), m_steel, 10)
	_add_box(holder, Vector3(4.8, 1.85, 0.40), Vector3(0.0, 3.25, 0.0), m_steel, false)
	_add_box(holder, Vector3(4.9, 0.18, 0.46), Vector3(0.0, 4.10, 0.0), m_gold, false)
	_add_box(holder, Vector3(4.9, 0.18, 0.46), Vector3(0.0, 2.40, 0.0), m_gold, false)
	_add_box(holder, Vector3(0.28, 0.28, 0.28), Vector3(0.0, 4.45, 0.0), m_red, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(5.4, 4.2, 4.4)
	cs.shape = sh
	cs.position = Vector3(0.0, 2.1, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_satellite_spire_tower(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_dark: Material = _mat("sp_dark", Color(0.18, 0.20, 0.24, 1.0), 0.56, 0.65)
	var m_slate: Material = _mat("sp_slate", Color(0.32, 0.35, 0.40, 1.0), 0.62, 0.38)
	var m_gold: Material = _mat("ss_gold", Color(0.94, 0.75, 0.30, 1.0), 0.45, 0.42)
	var m_red: Material = _mat_unshaded("beacon_red", Color(1.0, 0.18, 0.16, 1.0))

	_add_box(holder, Vector3(7.2, 5.2, 5.2), Vector3(0.0, 2.6, 0.0), m_slate, false)
	_add_box(holder, Vector3(5.2, 7.2, 4.0), Vector3(0.0, 8.8, 0.0), m_dark, false)
	_add_box(holder, Vector3(5.6, 0.5, 4.4), Vector3(0.0, 12.6, 0.0), m_gold, false)
	_add_cyl(holder, 1.15, 2.15, 6.2, Vector3(0.0, 15.9, 0.0), m_slate, 12)
	_add_cyl(holder, 3.2, 0.7, 0.9, Vector3(0.0, 19.3, 0.0), m_dark, 14)
	_add_cyl(holder, 0.14, 0.36, 5.8, Vector3(0.0, 22.5, 0.0), m_gold, 8)
	_add_box(holder, Vector3(0.65, 0.65, 0.65), Vector3(0.0, 25.5, 0.0), m_red, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(7.4, 12.0, 5.4)
	cs.shape = sh
	cs.position = Vector3(0.0, 6.0, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

# ==============================================================================
# MODUL STRUKTUR BAHARU FASA 8A (Kubu Konkrit & Terowong Bunker)
# ==============================================================================
func build_citadel_turret(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_conc: Material = _mat("ct_pillbox", Color(0.38, 0.40, 0.42, 1.0), 0.90, 0.10)
	var m_dark: Material = _mat("ct_gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.45, 0.72)
	var m_teal: Material = _mat("cc_teal", Color(0.24, 0.56, 0.46, 1.0), 0.56, 0.24)

	_add_box(holder, Vector3(5.8, 2.35, 5.8), Vector3(0.0, 1.175, 0.0), m_conc, false)
	_add_box(holder, Vector3(6.2, 0.26, 6.2), Vector3(0.0, 2.48, 0.0), m_teal, false)
	_add_cyl(holder, 1.65, 1.95, 1.15, Vector3(0.0, 3.12, 0.0), m_dark, 10)
	# Laras berkembar anti-udara / artileri
	var b1: MeshInstance3D = _add_cyl(holder, 0.14, 0.18, 3.6, Vector3(-0.45, 3.55, 1.85), m_dark, 8)
	b1.rotation_degrees.x = 68.0
	var b2: MeshInstance3D = _add_cyl(holder, 0.14, 0.18, 3.6, Vector3(0.45, 3.55, 1.85), m_dark, 8)
	b2.rotation_degrees.x = 68.0

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(6.0, 3.6, 6.0)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.8, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_citadel_arch(parent: Node3D, pos: Vector3, span: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_conc: Material = _mat("ct_pillbox", Color(0.38, 0.40, 0.42, 1.0), 0.90, 0.10)
	var m_teal: Material = _mat("cc_teal", Color(0.24, 0.56, 0.46, 1.0), 0.56, 0.24)
	var hw: float = span * 0.5
	_add_box(holder, Vector3(1.4, 6.4, 2.2), Vector3(-hw, 3.2, 0.0), m_conc, true)
	_add_box(holder, Vector3(1.4, 6.4, 2.2), Vector3(hw, 3.2, 0.0), m_conc, true)
	_add_box(holder, Vector3(span + 2.0, 0.95, 2.4), Vector3(0.0, 6.6, 0.0), m_conc, false)
	_add_box(holder, Vector3(span + 2.2, 0.22, 2.52), Vector3(0.0, 7.18, 0.0), m_teal, false)
	return holder

func build_czech_hedgehog(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_rust: Material = _mat("hh_iron", Color(0.24, 0.22, 0.20, 1.0), 0.72, 0.68)
	var b1: MeshInstance3D = _add_box(holder, Vector3(0.22, 1.65, 0.22), Vector3(0.0, 0.72, 0.0), m_rust, false)
	b1.rotation_degrees = Vector3(38.0, 0.0, 38.0)
	var b2: MeshInstance3D = _add_box(holder, Vector3(0.22, 1.65, 0.22), Vector3(0.0, 0.72, 0.0), m_rust, false)
	b2.rotation_degrees = Vector3(-38.0, 0.0, 38.0)
	var b3: MeshInstance3D = _add_box(holder, Vector3(0.22, 1.65, 0.22), Vector3(0.0, 0.72, 0.0), m_rust, false)
	b3.rotation_degrees = Vector3(0.0, 0.0, -45.0)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(1.45, 1.32, 1.45)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.66, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_bunker_pillar(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_conc: Material = _mat("bp_conc", Color(0.28, 0.30, 0.32, 1.0), 0.90, 0.14)
	var m_red: Material = _mat("bt_red", Color(0.88, 0.24, 0.20, 1.0), 0.50, 0.22)
	_add_box(holder, Vector3(2.8, 8.6, 2.8), Vector3(0.0, 4.3, 0.0), m_conc, true)
	_add_box(holder, Vector3(3.0, 0.35, 3.0), Vector3(0.0, 1.45, 0.0), m_red, false)
	_add_box(holder, Vector3(3.15, 0.55, 3.15), Vector3(0.0, 0.275, 0.0), m_conc, false)
	return holder

func build_ammo_rack(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_frame: Material = _mat("ar_frame", Color(0.18, 0.20, 0.22, 1.0), 0.60, 0.72)
	var m_case: Material = _mat("ar_case", Color(0.24, 0.34, 0.22, 1.0), 0.80, 0.20)
	_add_box(holder, Vector3(1.6, 2.3, 4.4), Vector3(0.0, 1.15, 0.0), m_frame, false)
	for sz: float in [-1.3, 0.0, 1.3]:
		_add_box(holder, Vector3(1.75, 0.62, 1.05), Vector3(0.0, 0.62, sz), m_case, false)
		_add_box(holder, Vector3(1.75, 0.62, 1.05), Vector3(0.0, 1.52, sz), m_case, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(1.85, 2.4, 4.55)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.2, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

# ==============================================================================
# MODUL STRUKTUR BAHARU FASA 7B (Loji Kuasa & Kem Tebusan)
# ==============================================================================
func build_cooling_tower(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_conc: Material = _mat("ct_conc", Color(0.54, 0.56, 0.55, 1.0), 0.90, 0.06)
	var m_band: Material = _mat("ct_band", Color(0.76, 0.22, 0.18, 1.0), 0.62, 0.12)
	var m_wht: Material = _mat("ct_wht", Color(0.84, 0.86, 0.86, 1.0), 0.62, 0.08)
	var m_dark: Material = _mat("ct_dark", Color(0.18, 0.20, 0.22, 1.0), 0.85, 0.20)

	# Tapak & profil menara penyejuk bertingkat (hiperbolik low-poly)
	_add_cyl(holder, 4.9, 5.5, 4.2, Vector3(0.0, 2.1, 0.0), m_conc, 14)
	_add_cyl(holder, 3.6, 4.9, 4.8, Vector3(0.0, 6.6, 0.0), m_conc, 14)
	_add_cyl(holder, 3.5, 3.6, 2.0, Vector3(0.0, 10.0, 0.0), m_band, 14)
	_add_cyl(holder, 3.9, 3.5, 2.6, Vector3(0.0, 12.3, 0.0), m_wht, 14)
	_add_cyl(holder, 4.1, 3.9, 1.1, Vector3(0.0, 14.1, 0.0), m_band, 14)
	_add_cyl(holder, 3.2, 3.2, 0.35, Vector3(0.0, 14.55, 0.0), m_dark, 12)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: CylinderShape3D = CylinderShape3D.new()
	sh.radius = 5.3
	sh.height = 10.0
	cs.shape = sh
	cs.position = Vector3(0.0, 5.0, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_transformer_bank(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_pad: Material = _mat("tf_pad", Color(0.32, 0.34, 0.35, 1.0), 0.90, 0.10)
	var m_body: Material = _mat("tf_body", Color(0.24, 0.30, 0.33, 1.0), 0.56, 0.58)
	var m_fin: Material = _mat("tf_fin", Color(0.16, 0.20, 0.22, 1.0), 0.52, 0.70)
	var m_ins: Material = _mat("tf_ins", Color(0.76, 0.68, 0.52, 1.0), 0.42, 0.12)
	var m_haz: Material = _mat("pp_hazard", Color(0.92, 0.72, 0.16, 1.0), 0.54, 0.16)

	_add_box(holder, Vector3(5.6, 0.30, 4.4), Vector3(0.0, 0.15, 0.0), m_pad, false)
	_add_box(holder, Vector3(4.2, 2.35, 2.8), Vector3(0.0, 1.47, 0.0), m_body, false)
	_add_box(holder, Vector3(4.32, 0.22, 2.92), Vector3(0.0, 0.58, 0.0), m_haz, false)
	# Sirip penyejuk & penebat seramik tinggi di atas
	for sx: float in [-1.5, -0.5, 0.5, 1.5]:
		_add_box(holder, Vector3(0.24, 1.75, 3.15), Vector3(sx, 1.42, 0.0), m_fin, false)
	for ix: float in [-1.2, 0.0, 1.2]:
		_add_cyl(holder, 0.14, 0.20, 1.35, Vector3(ix, 3.30, 0.0), m_ins, 8)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(5.4, 2.9, 4.2)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.45, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_steam_gantry(parent: Node3D, pos: Vector3, span: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_steel: Material = _mat("truss_steel", Color(0.26, 0.30, 0.33, 1.0), 0.48, 0.72)
	var m_pipe: Material = _mat("steam_pipe", Color(0.68, 0.70, 0.72, 1.0), 0.44, 0.65)
	var m_band: Material = _mat("steam_band", Color(0.86, 0.30, 0.16, 1.0), 0.56, 0.18)

	var hw: float = span * 0.5
	_add_box(holder, Vector3(0.55, 5.2, 0.55), Vector3(-hw, 2.6, 0.0), m_steel, true)
	_add_box(holder, Vector3(0.55, 5.2, 0.55), Vector3(hw, 2.6, 0.0), m_steel, true)
	_add_box(holder, Vector3(span + 0.6, 0.32, 0.90), Vector3(0.0, 4.85, 0.0), m_steel, false)
	var p1: MeshInstance3D = _add_cyl(holder, 0.34, 0.34, span, Vector3(0.0, 5.32, -0.25), m_pipe, 10)
	p1.rotation.z = PI * 0.5
	var p2: MeshInstance3D = _add_cyl(holder, 0.24, 0.24, span, Vector3(0.0, 5.25, 0.32), m_pipe, 10)
	p2.rotation.z = PI * 0.5
	for bx: float in [-hw * 0.5, 0.0, hw * 0.5]:
		var b: MeshInstance3D = _add_cyl(holder, 0.37, 0.37, 0.36, Vector3(bx, 5.32, -0.25), m_band, 10)
		b.rotation.z = PI * 0.5
	return holder

func build_cell_block(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_wall: Material = _mat("cb_wall", Color(0.40, 0.37, 0.34, 1.0), 0.90, 0.06)
	var m_bar: Material = _mat("cb_bar", Color(0.14, 0.16, 0.18, 1.0), 0.55, 0.72)
	var m_trim: Material = _mat("hc_trim", Color(0.76, 0.24, 0.20, 1.0), 0.58, 0.14)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.90, 0.64, 1.0))

	_add_box(holder, Vector3(6.0, 3.3, 8.0), Vector3(0.0, 1.65, 0.0), m_wall, false)
	_add_box(holder, Vector3(6.5, 0.28, 8.5), Vector3(0.0, 3.44, 0.0), m_bar, false)
	_add_box(holder, Vector3(6.14, 0.22, 8.14), Vector3(0.0, 2.95, 0.0), m_trim, false)
	# Tingkap berjeriji sisi timur (menghadap laman)
	for wz: float in [-2.0, 2.0]:
		_add_box(holder, Vector3(0.16, 0.95, 1.85), Vector3(3.02, 2.15, wz), m_bar, false)
		for bx: float in [-0.55, 0.0, 0.55]:
			_add_box(holder, Vector3(0.20, 0.96, 0.08), Vector3(3.05, 2.15, wz + bx), m_wall, false)
	_add_box(holder, Vector3(0.24, 0.14, 0.24), Vector3(3.22, 2.98, 0.0), m_bulb, false)
	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.86, 0.60, 1.0)
	lt.light_energy = 2.3
	lt.omni_range = 9.5
	lt.position = Vector3(3.4, 2.85, 0.0)
	holder.add_child(lt)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(6.2, 3.6, 8.2)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.8, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_wire_fence(parent: Node3D, pos: Vector3, width: float, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_post: Material = _mat("wf_post", Color(0.22, 0.24, 0.25, 1.0), 0.58, 0.68)
	var m_mesh: Material = _mat("wf_mesh", Color(0.32, 0.35, 0.36, 0.58), 0.55, 0.62)
	var posts: int = maxi(2, int(width / 2.5))
	for i: int in range(posts + 1):
		var px: float = -width * 0.5 + (width * float(i) / float(posts))
		_add_box(holder, Vector3(0.14, 2.25, 0.14), Vector3(px, 1.125, 0.0), m_post, false)
	_add_box(holder, Vector3(width, 0.10, 0.12), Vector3(0.0, 2.22, 0.0), m_post, false)
	_add_box(holder, Vector3(width, 0.10, 0.12), Vector3(0.0, 1.15, 0.0), m_post, false)
	_add_box(holder, Vector3(width, 2.0, 0.06), Vector3(0.0, 1.05, 0.0), m_mesh, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(width, 2.2, 0.22)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.1, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

# ==============================================================================
# MODUL STRUKTUR BAHARU FASA 7A (Hutan Bukitan & Stesen Pemancar)
# ==============================================================================
func build_camp_tent(parent: Node3D, pos: Vector3, rot_y: float, canvas_col: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var ckey: String = "tent_" + canvas_col.to_html(false)
	var m_canvas: Material = _mat(ckey, canvas_col, 0.92, 0.02)
	var m_dark: Material = _mat("tent_pole", Color(0.22, 0.18, 0.14, 1.0), 0.90, 0.12)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.90, 0.62, 1.0))

	# Tiang khemah + dinding kanvas + bumbung A-frame dua condong
	_add_box(holder, Vector3(5.6, 1.85, 6.6), Vector3(0.0, 0.925, 0.0), m_canvas, false)
	for sx: float in [-2.85, 2.85]:
		for sz: float in [-3.35, 3.35]:
			_add_box(holder, Vector3(0.18, 2.15, 0.18), Vector3(sx, 1.075, sz), m_dark, false)
	var rf_l: MeshInstance3D = _add_box(holder, Vector3(3.8, 0.18, 7.1), Vector3(-1.42, 2.48, 0.0), m_canvas, false)
	rf_l.rotation_degrees.z = 28.0
	var rf_r: MeshInstance3D = _add_box(holder, Vector3(3.8, 0.18, 7.1), Vector3(1.42, 2.48, 0.0), m_canvas, false)
	rf_r.rotation_degrees.z = -28.0
	_add_box(holder, Vector3(0.24, 0.16, 0.24), Vector3(2.98, 1.75, 0.0), m_bulb, false)
	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.84, 0.54, 1.0)
	lt.light_energy = 2.0
	lt.omni_range = 8.5
	lt.position = Vector3(3.2, 1.75, 0.0)
	holder.add_child(lt)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(5.8, 3.1, 6.8)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.55, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_fallen_log(parent: Node3D, pos: Vector3, rot_y: float, length: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_bark: Material = _mat("log_bark", Color(0.28, 0.20, 0.13, 1.0), 0.96, 0.02)
	var m_moss: Material = _mat("log_moss", Color(0.18, 0.34, 0.16, 1.0), 0.94, 0.02)
	var log_m: MeshInstance3D = _add_cyl(holder, 0.46, 0.50, length, Vector3(0.0, 0.45, 0.0), m_bark, 9)
	log_m.rotation.z = PI * 0.5
	_add_box(holder, Vector3(length * 0.65, 0.12, 0.42), Vector3(-0.2, 0.88, 0.0), m_moss, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(length, 0.94, 0.94)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.47, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_satellite_dish(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_pad: Material = _mat("dish_pad", Color(0.38, 0.40, 0.42, 1.0), 0.88, 0.10)
	var m_white: Material = _mat("dish_white", Color(0.84, 0.86, 0.88, 1.0), 0.52, 0.26)
	var m_steel: Material = _mat("dish_steel", Color(0.24, 0.27, 0.30, 1.0), 0.52, 0.68)
	var m_red: Material = _mat_unshaded("beacon_red", Color(1.0, 0.18, 0.16, 1.0))

	_add_box(holder, Vector3(6.4, 0.42, 6.4), Vector3(0.0, 0.21, 0.0), m_pad, true)
	_add_cyl(holder, 0.58, 0.86, 2.35, Vector3(0.0, 1.55, 0.0), m_steel, 10)
	# Mangkuk piring satelit condong ke langit
	var dish: MeshInstance3D = _add_cyl(holder, 2.75, 0.42, 0.88, Vector3(0.0, 3.65, 0.2), m_white, 14)
	dish.rotation_degrees.x = 52.0
	_add_cyl(holder, 0.08, 0.10, 1.95, Vector3(0.0, 4.35, 1.25), m_steel, 6)
	_add_box(holder, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 5.25, 1.35), m_red, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(4.6, 4.8, 4.6)
	cs.shape = sh
	cs.position = Vector3(0.0, 2.4, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_radio_mast(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_red: Material = _mat("mast_red", Color(0.78, 0.18, 0.16, 1.0), 0.55, 0.35)
	var m_wht: Material = _mat("mast_wht", Color(0.88, 0.90, 0.90, 1.0), 0.55, 0.30)
	var m_pad: Material = _mat("dish_pad", Color(0.38, 0.40, 0.42, 1.0), 0.88, 0.10)
	var m_beacon: Material = _mat_unshaded("beacon_red", Color(1.0, 0.18, 0.16, 1.0))

	_add_box(holder, Vector3(5.2, 0.45, 5.2), Vector3(0.0, 0.225, 0.0), m_pad, true)
	# 4 segmen menara pemancar jalur merah-putih setinggi 14.5m
	for s: int in range(5):
		var sy: float = 1.6 + float(s) * 2.6
		var w_seg: float = maxf(0.9, 2.8 - float(s) * 0.42)
		var m_use: Material = m_red if (s % 2 == 0) else m_wht
		_add_box(holder, Vector3(w_seg, 2.6, w_seg), Vector3(0.0, sy, 0.0), m_use, false)
	_add_cyl(holder, 0.08, 0.16, 3.2, Vector3(0.0, 14.6, 0.0), m_wht, 6)
	_add_box(holder, Vector3(0.45, 0.45, 0.45), Vector3(0.0, 16.3, 0.0), m_beacon, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(3.4, 8.0, 3.4)
	cs.shape = sh
	cs.position = Vector3(0.0, 4.0, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_generator_unit(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_body: Material = _mat("gen_body", Color(0.28, 0.34, 0.36, 1.0), 0.56, 0.54)
	var m_trim: Material = _mat("relay_hazard", Color(0.88, 0.64, 0.16, 1.0), 0.56, 0.18)
	var m_dark: Material = _mat("gen_dark", Color(0.14, 0.16, 0.18, 1.0), 0.65, 0.65)

	_add_box(holder, Vector3(4.6, 0.28, 2.8), Vector3(0.0, 0.14, 0.0), m_dark, false)
	_add_box(holder, Vector3(4.1, 1.95, 2.2), Vector3(0.0, 1.25, 0.0), m_body, false)
	_add_box(holder, Vector3(4.18, 0.24, 2.28), Vector3(0.0, 0.52, 0.0), m_trim, false)
	for rx: float in [-1.2, 0.0, 1.2]:
		_add_box(holder, Vector3(0.62, 0.92, 2.28), Vector3(rx, 1.38, 0.0), m_dark, false)
	_add_cyl(holder, 0.14, 0.14, 1.1, Vector3(-1.4, 2.75, 0.0), m_dark, 8)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(4.6, 2.35, 2.8)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.175, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

# ==============================================================================
# MODUL BANGUNAN & KENDERAAN BAHARU FASA 6B (Kampung & Jambatan)
# ==============================================================================
func build_timber_fence(parent: Node3D, pos: Vector3, width: float, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_wood: Material = _mat("fence_wood", Color(0.42, 0.31, 0.18, 1.0), 0.94, 0.02)
	var m_post: Material = _mat("fence_post", Color(0.28, 0.21, 0.14, 1.0), 0.94, 0.04)
	_add_box(holder, Vector3(width, 2.55, 0.32), Vector3(0.0, 1.275, 0.0), m_wood, true)
	var posts: int = maxi(2, int(width / 4.2))
	for i: int in range(posts + 1):
		var px: float = -width * 0.5 + (width * float(i) / float(posts))
		_add_box(holder, Vector3(0.36, 3.0, 0.44), Vector3(px, 1.5, 0.0), m_post, false)
	return holder

func build_village_house(parent: Node3D, pos: Vector3, rot_y: float, wood_col: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var wkey: String = "vh_" + wood_col.to_html(false)
	var m_wood: Material = _mat(wkey, wood_col, 0.90, 0.03)
	var m_dark: Material = _mat("vh_dark", Color(0.24, 0.17, 0.12, 1.0), 0.92, 0.04)
	var m_roof: Material = _mat("vh_zinc", Color(0.36, 0.38, 0.40, 1.0), 0.56, 0.52)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.92, 0.65, 1.0))

	# Tiang rumah kampung (stilt) + lantai papan + badan dinding
	for sx: float in [-2.6, 0.0, 2.6]:
		for sz: float in [-2.8, 2.8]:
			_add_box(holder, Vector3(0.28, 0.85, 0.28), Vector3(sx, 0.425, sz), m_dark, false)
	_add_box(holder, Vector3(6.2, 0.24, 6.8), Vector3(0.0, 0.88, 0.0), m_dark, false)
	_add_box(holder, Vector3(5.8, 2.75, 6.0), Vector3(0.0, 2.32, 0.0), m_wood, false)
	# Tingkap bertutup & jalur kayu hiasan
	_add_box(holder, Vector3(0.18, 0.92, 1.35), Vector3(2.94, 2.55, -1.0), m_dark, false)
	_add_box(holder, Vector3(0.18, 0.92, 1.35), Vector3(2.94, 2.55, 1.4), m_dark, false)
	# Beranda & tangga sisi + lampu beranda
	_add_box(holder, Vector3(1.6, 0.18, 2.4), Vector3(3.4, 0.88, 0.0), m_dark, false)
	_add_box(holder, Vector3(0.24, 0.16, 0.24), Vector3(3.6, 3.35, 0.0), m_bulb, false)
	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.84, 0.56, 1.0)
	lt.light_energy = 2.2
	lt.omni_range = 9.0
	lt.position = Vector3(3.6, 3.1, 0.0)
	holder.add_child(lt)
	# Bumbung zink dua condong
	var rf_l: MeshInstance3D = _add_box(holder, Vector3(4.3, 0.18, 7.6), Vector3(-1.82, 4.25, 0.0), m_roof, false)
	rf_l.rotation_degrees.z = 22.0
	var rf_r: MeshInstance3D = _add_box(holder, Vector3(4.3, 0.18, 7.6), Vector3(1.82, 4.25, 0.0), m_roof, false)
	rf_r.rotation_degrees.z = -22.0

	# Kotak perlanggaran tunggal yang kukuh
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(6.2, 4.6, 6.8)
	cs.shape = sh
	cs.position = Vector3(0.0, 2.3, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_market_stall(parent: Node3D, pos: Vector3, rot_y: float, tarp_col: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_wood: Material = _mat("stall_wood", Color(0.42, 0.30, 0.18, 1.0), 0.92, 0.02)
	var tkey: String = "tarp_" + tarp_col.to_html(false)
	var m_tarp: Material = _mat(tkey, tarp_col, 0.78, 0.04)

	_add_box(holder, Vector3(3.8, 1.02, 1.6), Vector3(0.0, 0.51, 0.0), m_wood, true)
	for sx: float in [-1.75, 1.75]:
		for sz: float in [-0.68, 0.68]:
			_add_box(holder, Vector3(0.14, 2.55, 0.14), Vector3(sx, 1.275, sz), m_wood, false)
	var canopy: MeshInstance3D = _add_box(holder, Vector3(4.3, 0.14, 2.3), Vector3(0.0, 2.60, 0.0), m_tarp, false)
	canopy.rotation_degrees.x = 7.0
	return holder

func build_water_tower(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_wood: Material = _mat("wt_wood", Color(0.42, 0.31, 0.19, 1.0), 0.88, 0.04)
	var m_tank: Material = _mat("water_tank", Color(0.24, 0.44, 0.50, 1.0), 0.56, 0.42)
	var m_steel: Material = _mat("wt_steel", Color(0.22, 0.25, 0.26, 1.0), 0.56, 0.62)

	for sx: float in [-2.0, 2.0]:
		for sz: float in [-2.0, 2.0]:
			_add_box(holder, Vector3(0.28, 4.1, 0.28), Vector3(sx, 2.05, sz), m_wood, true)
	_add_box(holder, Vector3(4.8, 0.28, 4.8), Vector3(0.0, 4.06, 0.0), m_wood, true)
	# Pagar rendah 0.82m (selamat & tidak sekat pandangan tembak!)
	_add_box(holder, Vector3(4.8, 0.82, 0.18), Vector3(0.0, 4.61, -2.3), m_steel, true)
	_add_box(holder, Vector3(4.8, 0.82, 0.18), Vector3(0.0, 4.61, 2.3), m_steel, true)
	_add_box(holder, Vector3(0.18, 0.82, 4.8), Vector3(-2.3, 4.61, 0.0), m_steel, true)
	_add_box(holder, Vector3(0.18, 0.82, 4.8), Vector3(2.3, 4.61, 0.0), m_steel, true)
	# Tangki air biru kecil di sudut belakang kanan supaya tidak halang pandangan Barat/Utara
	_add_cyl(holder, 0.85, 0.88, 1.85, Vector3(1.4, 5.12, 1.35), m_tank, 12)
	return holder

func build_cargo_truck(parent: Node3D, pos: Vector3, rot_y: float, cab_col: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var ckey: String = "trk_" + cab_col.to_html(false)
	var m_cab: Material = _mat(ckey, cab_col, 0.65, 0.35)
	var m_canvas: Material = _mat("trk_canvas", Color(0.38, 0.37, 0.28, 1.0), 0.90, 0.04)
	var m_dark: Material = _mat("trk_dark", Color(0.12, 0.13, 0.14, 1.0), 0.80, 0.25)
	var m_glass: Material = _mat("trk_glass", Color(0.18, 0.26, 0.32, 0.90), 0.16, 0.72)

	# Casis & roda (4 tayar + bampar depan)
	_add_box(holder, Vector3(2.35, 0.55, 6.2), Vector3(0.0, 0.68, 0.0), m_dark, false)
	for sx: float in [-1.18, 1.18]:
		for sz: float in [-2.05, 1.65]:
			var wh: MeshInstance3D = _add_cyl(holder, 0.48, 0.48, 0.36, Vector3(sx, 0.48, sz), m_dark, 10)
			wh.rotation.z = PI * 0.5
	# Kabin depan (+Z menghadap selatan)
	_add_box(holder, Vector3(2.38, 1.75, 2.0), Vector3(0.0, 1.78, 2.1), m_cab, false)
	_add_box(holder, Vector3(2.12, 0.68, 0.12), Vector3(0.0, 2.12, 3.08), m_glass, false)
	# Ruang kargo bertutup kanvas belakang
	_add_box(holder, Vector3(2.44, 2.05, 4.1), Vector3(0.0, 1.98, -1.0), m_canvas, false)
	# Kotak perlanggaran tunggal
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(2.50, 2.85, 6.35)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.425, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

# ==============================================================================
# MODUL SENI BINA & PERSEKITARAN LOW-POLY BERDETIL
# ==============================================================================
func _build_perimeter_wall(parent: Node3D, pos: Vector3, length: float, rot_y: float, m_wall: Material, m_cap: Material) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	_add_box(holder, Vector3(length, 3.8, 1.0), Vector3(0.0, 1.9, 0.0), m_wall, true)
	_add_box(holder, Vector3(length + 0.4, 0.35, 1.25), Vector3(0.0, 3.9, 0.0), m_cap, false)
	var pillar_count: int = maxi(2, int(length / 16.0))
	for i: int in range(pillar_count + 1):
		var px: float = -length * 0.5 + (length * float(i) / float(pillar_count))
		_add_box(holder, Vector3(1.3, 4.4, 1.35), Vector3(px, 2.2, 0.0), m_cap, false)

func build_sandbag_wall(parent: Node3D, pos: Vector3, rot_y: float, width: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_bag_a: Material = _mat("sandbag_a", Color(0.56, 0.48, 0.34, 1.0), 0.96, 0.02)
	var m_bag_b: Material = _mat("sandbag_b", Color(0.50, 0.43, 0.30, 1.0), 0.96, 0.02)
	var m_post: Material = _mat("wood_post", Color(0.32, 0.23, 0.14, 1.0), 0.92, 0.03)

	var cols: int = maxi(2, int(round(width / 0.72)))
	var bag_w: float = width / float(cols)
	for row: int in range(4):
		var offset_x: float = (bag_w * 0.22) if (row % 2 == 1) else 0.0
		for c: int in range(cols):
			var bx: float = -width * 0.5 + (float(c) + 0.5) * bag_w + offset_x * (0.35 if c == cols - 1 else 0.5)
			var by: float = 0.14 + float(row) * 0.26
			var bm: Material = m_bag_a if ((row + c) % 2 == 0) else m_bag_b
			_add_box(holder, Vector3(bag_w * 0.94, 0.26, 0.54), Vector3(bx, by, 0.0), bm, false)

	_add_box(holder, Vector3(0.12, 1.24, 0.12), Vector3(-width * 0.5 - 0.05, 0.62, 0.22), m_post, false)
	_add_box(holder, Vector3(0.12, 1.24, 0.12), Vector3(width * 0.5 + 0.05, 0.62, 0.22), m_post, false)

	# Kotak perlanggaran tunggal yang kemas untuk prestasi pantas
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(width + 0.15, 1.12, 0.60)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.56, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_jersey_barrier(parent: Node3D, pos: Vector3, rot_y: float, width: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_conc: Material = _mat("jersey_conc", Color(0.56, 0.57, 0.56, 1.0), 0.92, 0.04)
	var m_red: Material = _mat("stripe_red", Color(0.84, 0.22, 0.18, 1.0), 0.55, 0.08)
	var m_white: Material = _mat("stripe_white", Color(0.92, 0.92, 0.90, 1.0), 0.55, 0.05)

	_add_box(holder, Vector3(width, 0.34, 0.72), Vector3(0.0, 0.17, 0.0), m_conc, false)
	_add_box(holder, Vector3(width, 0.56, 0.44), Vector3(0.0, 0.60, 0.0), m_conc, false)
	_add_box(holder, Vector3(width, 0.24, 0.28), Vector3(0.0, 0.98, 0.0), m_conc, false)
	# Jalur pemantul merah-putih
	var segs: int = maxi(2, int(width / 0.55))
	var sw: float = width / float(segs)
	for i: int in range(segs):
		var sx: float = -width * 0.5 + (float(i) + 0.5) * sw
		var sm: Material = m_red if (i % 2 == 0) else m_white
		_add_box(holder, Vector3(sw * 0.96, 0.14, 0.31), Vector3(sx, 0.96, 0.0), sm, false)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(width, 1.12, 0.68)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.56, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_guard_hut(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_base: Material = _mat("hut_base", Color(0.32, 0.34, 0.34, 1.0), 0.90, 0.05)
	var m_wall: Material = _mat("hut_wall", Color(0.28, 0.34, 0.30, 1.0), 0.85, 0.10)
	var m_roof: Material = _mat("hut_roof", Color(0.20, 0.23, 0.25, 1.0), 0.58, 0.55)
	var m_trim: Material = _mat("hut_trim", Color(0.88, 0.68, 0.22, 1.0), 0.50, 0.15)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.92, 0.65, 1.0))

	_add_box(holder, Vector3(3.4, 0.22, 3.4), Vector3(0.0, 0.11, 0.0), m_base, true)
	# Dinding separuh kiri, kanan, belakang
	_add_box(holder, Vector3(3.2, 1.15, 0.22), Vector3(0.0, 0.78, -1.5), m_wall, true)
	_add_box(holder, Vector3(0.22, 1.15, 3.0), Vector3(-1.5, 0.78, 0.0), m_wall, true)
	_add_box(holder, Vector3(0.22, 1.15, 3.0), Vector3(1.5, 0.78, 0.0), m_wall, true)
	# 4 tiang sudut
	for sx: float in [-1.5, 1.5]:
		for sz: float in [-1.5, 1.5]:
			_add_box(holder, Vector3(0.22, 2.75, 0.22), Vector3(sx, 1.56, sz), m_roof, true)
	# Bumbung seng condong
	var roof: MeshInstance3D = _add_box(holder, Vector3(4.1, 0.18, 4.1), Vector3(0.0, 3.02, 0.0), m_roof, true)
	roof.rotation_degrees.x = 6.0
	_add_box(holder, Vector3(3.25, 0.14, 0.14), Vector3(0.0, 1.38, 1.52), m_trim, false)
	_add_box(holder, Vector3(0.28, 0.10, 0.28), Vector3(0.0, 2.86, 0.6), m_bulb, false)

	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.88, 0.62, 1.0)
	lt.light_energy = 2.6
	lt.omni_range = 10.5
	lt.position = Vector3(0.0, 2.55, 0.6)
	holder.add_child(lt)
	return holder

func build_watchtower(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_steel: Material = _mat("wt_steel", Color(0.22, 0.25, 0.26, 1.0), 0.56, 0.62)
	var m_wood: Material = _mat("wt_wood", Color(0.42, 0.31, 0.19, 1.0), 0.88, 0.04)
	var m_roof: Material = _mat("wt_roof", Color(0.20, 0.26, 0.22, 1.0), 0.72, 0.28)

	# 4 kaki menara + palang melintang
	for sx: float in [-1.8, 1.8]:
		for sz: float in [-1.8, 1.8]:
			_add_box(holder, Vector3(0.26, 4.1, 0.26), Vector3(sx, 2.05, sz), m_steel, true)
	# Palang pengukuh tengah
	_add_box(holder, Vector3(3.8, 0.18, 0.18), Vector3(0.0, 2.0, -1.8), m_steel, false)
	_add_box(holder, Vector3(3.8, 0.18, 0.18), Vector3(0.0, 2.0, 1.8), m_steel, false)
	_add_box(holder, Vector3(0.18, 0.18, 3.8), Vector3(-1.8, 2.0, 0.0), m_steel, false)
	_add_box(holder, Vector3(0.18, 0.18, 3.8), Vector3(1.8, 2.0, 0.0), m_steel, false)
	# Pelantar atas y=4.2
	_add_box(holder, Vector3(4.4, 0.28, 4.4), Vector3(0.0, 4.06, 0.0), m_wood, true)
	# Pagar keselamatan separuh dada
	_add_box(holder, Vector3(4.4, 0.95, 0.18), Vector3(0.0, 4.65, -2.1), m_steel, true)
	_add_box(holder, Vector3(4.4, 0.95, 0.18), Vector3(0.0, 4.65, 2.1), m_steel, true)
	_add_box(holder, Vector3(0.18, 0.95, 4.4), Vector3(-2.1, 4.65, 0.0), m_steel, true)
	_add_box(holder, Vector3(0.18, 0.95, 4.4), Vector3(2.1, 4.65, 0.0), m_steel, true)
	# Tiang & bumbung atas
	for sx: float in [-1.95, 1.95]:
		for sz: float in [-1.95, 1.95]:
			_add_box(holder, Vector3(0.18, 2.6, 0.18), Vector3(sx, 5.45, sz), m_steel, false)
	_add_box(holder, Vector3(5.0, 0.22, 5.0), Vector3(0.0, 6.82, 0.0), m_roof, false)
	return holder

func build_shipping_container(parent: Node3D, pos: Vector3, rot_y: float, tint: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var key: String = "cont_" + tint.to_html(false)
	var m_body: Material = _mat(key, tint, 0.62, 0.42)
	var m_rib: Material = _mat(key + "_r", tint.darkened(0.22), 0.66, 0.46)
	var m_trim: Material = _mat("cont_trim", Color(0.16, 0.18, 0.19, 1.0), 0.50, 0.72)

	_add_box(holder, Vector3(2.8, 2.75, 6.6), Vector3(0.0, 1.375, 0.0), m_body, true)
	# Rusuk beralun sisi
	for i: int in range(-3, 4):
		_add_box(holder, Vector3(2.92, 2.48, 0.22), Vector3(0.0, 1.38, float(i) * 0.85), m_rib, false)
	# Bingkai penjuru & palang kunci pintu depan
	for sx: float in [-1.42, 1.42]:
		for sz: float in [-3.30, 3.30]:
			_add_box(holder, Vector3(0.18, 2.86, 0.18), Vector3(sx, 1.43, sz), m_trim, false)
	_add_box(holder, Vector3(0.10, 2.45, 0.12), Vector3(-0.42, 1.36, 3.34), m_trim, false)
	_add_box(holder, Vector3(0.10, 2.45, 0.12), Vector3(0.42, 1.36, 3.34), m_trim, false)
	return holder

func build_warehouse_shell(parent: Node3D, pos: Vector3, width: float, depth: float, height: float) -> Dictionary:
	var holder: Node3D = Node3D.new()
	holder.name = "WarehouseShell"
	holder.position = pos
	parent.add_child(holder)

	var m_wall: Material = _mat("wh_wall", Color(0.32, 0.35, 0.35, 1.0), 0.90, 0.10)
	var m_trim: Material = _mat("wh_trim", Color(0.20, 0.23, 0.25, 1.0), 0.56, 0.60)
	var m_floor: Material = _mat("wh_floor", Color(0.24, 0.26, 0.26, 1.0), 0.92, 0.06)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.92, 0.65, 1.0))

	var hw: float = width * 0.5
	var hd: float = depth * 0.5
	var door_w: float = 5.6

	_add_box(holder, Vector3(width, 0.12, depth), Vector3(0.0, 0.04, 0.0), m_floor, true)
	# Dinding belakang, kiri, kanan
	_add_box(holder, Vector3(width, height, 0.55), Vector3(0.0, height * 0.5, -hd), m_wall, true)
	_add_box(holder, Vector3(0.55, height, depth), Vector3(-hw, height * 0.5, 0.0), m_wall, true)
	_add_box(holder, Vector3(0.55, height, depth), Vector3(hw, height * 0.5, 0.0), m_wall, true)
	# Dinding hadapan dengan ruang pintu tengah untuk GateBarrier
	var side_w: float = (width - door_w) * 0.5
	_add_box(holder, Vector3(side_w, height, 0.55), Vector3(-hw + side_w * 0.5, height * 0.5, hd), m_wall, true)
	_add_box(holder, Vector3(side_w, height, 0.55), Vector3(hw - side_w * 0.5, height * 0.5, hd), m_wall, true)
	_add_box(holder, Vector3(door_w + 0.4, height - 3.6, 0.55), Vector3(0.0, 3.6 + (height - 3.6) * 0.5, hd), m_wall, true)
	# Bumbung + rasuk keluli
	_add_box(holder, Vector3(width + 0.8, 0.35, depth + 0.8), Vector3(0.0, height + 0.16, 0.0), m_trim, true)
	for rz: float in [-hd * 0.5, 0.0, hd * 0.5]:
		_add_box(holder, Vector3(width - 0.8, 0.32, 0.32), Vector3(0.0, height - 0.22, rz), m_trim, false)
	# Lampu siling dalam gudang
	_add_box(holder, Vector3(1.6, 0.12, 0.24), Vector3(0.0, height - 0.35, 0.0), m_bulb, false)
	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.90, 0.68, 1.0)
	lt.light_energy = 3.2
	lt.omni_range = 16.0
	lt.position = Vector3(0.0, height - 0.8, 0.0)
	holder.add_child(lt)
	return {"root": holder}

func build_coastal_pier(parent: Node3D, pos: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_water: Material = _mat("sea_water", Color(0.10, 0.30, 0.42, 0.88), 0.18, 0.35)
	var m_wood_a: Material = _mat("pier_wood_a", Color(0.42, 0.30, 0.18, 1.0), 0.92, 0.02)
	var m_wood_b: Material = _mat("pier_wood_b", Color(0.36, 0.26, 0.15, 1.0), 0.92, 0.02)
	var m_pile: Material = _mat("pier_pile", Color(0.24, 0.18, 0.12, 1.0), 0.94, 0.02)
	var m_iron: Material = _mat("pier_iron", Color(0.16, 0.18, 0.20, 1.0), 0.50, 0.72)

	# Lapisan air hiasan di hujung selatan
	_add_box(holder, Vector3(62.0, 0.06, 9.5), Vector3(0.0, 0.03, 1.0), m_water, false)
	# Dek papan kayu jeti
	for i: int in range(10):
		var pz: float = -3.2 + float(i) * 0.78
		_add_box(holder, Vector3(7.6, 0.16, 0.72), Vector3(0.0, 0.20, pz), m_wood_a if (i % 2 == 0) else m_wood_b, false)
	# Tiang cerucuk + bollard tambat bot
	for sx: float in [-3.4, 3.4]:
		for sz: float in [-2.6, 0.4, 3.4]:
			_add_cyl(holder, 0.20, 0.22, 1.45, Vector3(sx, 0.38, sz), m_pile, 8)
			_add_cyl(holder, 0.14, 0.14, 0.24, Vector3(sx, 1.15, sz), m_iron, 8)
	return holder

func build_tropical_tree(parent: Node3D, pos: Vector3, scale_f: float, foliage_col: Color) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_trunk: Material = _mat("tree_trunk", Color(0.32, 0.22, 0.14, 1.0), 0.94, 0.02)
	var fkey: String = "fol_" + foliage_col.to_html(false)
	var m_leaf_a: Material = _mat(fkey + "_a", foliage_col, 0.88, 0.02)
	var m_leaf_b: Material = _mat(fkey + "_b", foliage_col.lightened(0.14), 0.88, 0.02)

	_add_cyl(holder, 0.20 * scale_f, 0.34 * scale_f, 4.4 * scale_f, Vector3(0.0, 2.2 * scale_f, 0.0), m_trunk, 7)
	# 3 tingkat kanopi low-poly berlapis
	_add_cyl(holder, 0.25 * scale_f, 2.35 * scale_f, 1.85 * scale_f, Vector3(0.0, 4.4 * scale_f, 0.0), m_leaf_a, 7)
	_add_cyl(holder, 0.20 * scale_f, 1.90 * scale_f, 1.65 * scale_f, Vector3(0.0, 5.55 * scale_f, 0.0), m_leaf_b, 7)
	_add_cyl(holder, 0.10 * scale_f, 1.25 * scale_f, 1.35 * scale_f, Vector3(0.0, 6.55 * scale_f, 0.0), m_leaf_a, 6)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: CylinderShape3D = CylinderShape3D.new()
	sh.radius = 0.34 * scale_f
	sh.height = 3.2 * scale_f
	cs.shape = sh
	cs.position = Vector3(0.0, 1.6 * scale_f, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_rock_cluster(parent: Node3D, pos: Vector3, scale_f: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_rock: Material = _mat("rock_gray", Color(0.36, 0.37, 0.36, 1.0), 0.94, 0.04)
	var m_rock_d: Material = _mat("rock_dark", Color(0.28, 0.29, 0.30, 1.0), 0.95, 0.04)
	_add_box(holder, Vector3(2.2, 1.35, 1.8) * scale_f, Vector3(0.0, 0.65 * scale_f, 0.0), m_rock, true)
	var r2: MeshInstance3D = _add_box(holder, Vector3(1.5, 1.05, 1.4) * scale_f, Vector3(1.15 * scale_f, 0.45 * scale_f, 0.55 * scale_f), m_rock_d, false)
	r2.rotation_degrees = Vector3(12.0, 28.0, -8.0)
	var r3: MeshInstance3D = _add_box(holder, Vector3(1.1, 0.85, 1.1) * scale_f, Vector3(-0.95 * scale_f, 0.38 * scale_f, -0.45 * scale_f), m_rock_d, false)
	r3.rotation_degrees = Vector3(-10.0, -18.0, 14.0)
	return holder

func build_concrete_pipe(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var m_pipe: Material = _mat("conc_pipe", Color(0.46, 0.47, 0.46, 1.0), 0.92, 0.04)
	var cyl: MeshInstance3D = _add_cyl(holder, 0.92, 0.92, 3.2, Vector3(0.0, 0.92, 0.0), m_pipe, 12)
	cyl.rotation.z = PI * 0.5
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(3.2, 1.72, 1.68)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.86, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func build_street_lamp(parent: Node3D, pos: Vector3) -> Light3D:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var m_pole: Material = _mat("lamp_pole", Color(0.18, 0.20, 0.22, 1.0), 0.55, 0.72)
	var m_bulb: Material = _mat_unshaded("lamp_bulb", Color(1.0, 0.92, 0.65, 1.0))

	_add_cyl(holder, 0.08, 0.12, 4.6, Vector3(0.0, 2.3, 0.0), m_pole, 8)
	_add_box(holder, Vector3(0.95, 0.10, 0.14), Vector3(0.40, 4.55, 0.0), m_pole, false)
	_add_box(holder, Vector3(0.36, 0.10, 0.22), Vector3(0.75, 4.46, 0.0), m_bulb, false)

	var lt: OmniLight3D = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.90, 0.68, 1.0)
	lt.light_energy = 2.6
	lt.omni_range = 12.0
	lt.position = Vector3(0.75, 4.15, 0.0)
	holder.add_child(lt)
	return lt

func _spawn_prop(parent: Node3D, kind: String, drop: String, pos: Vector3) -> Node3D:
	var p: Node3D = _prop_script.new() as Node3D
	p.position = pos
	p.call("configure_prop", kind, drop)
	parent.add_child(p)
	return p

func _spawn_gate(parent: Node3D, gid: String, style: String, w: float, h: float, start_open: bool, pos: Vector3, rot_y: float) -> Node3D:
	var g: Node3D = _gate_script.new() as Node3D
	g.position = pos
	g.rotation.y = rot_y
	g.call("configure_gate", gid, style, w, h, start_open)
	parent.add_child(g)
	return g

func _collect_lights(root: Node3D, out_list: Array[Light3D]) -> void:
	for c: Node in root.get_children():
		if c is Light3D:
			out_list.append(c as Light3D)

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

func _mat(key: String, col: Color, rough: float, metal: float) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_mat_cache[key] = m
	return m

func _mat_unshaded(key: String, col: Color) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache[key] = m
	return m
