extends RefCounted

# Data Kandungan Handcrafted — Zon 3: Jambatan Logistik (Fasa 6B — Akhir Babak 1)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome logistics_bridge.

static func get_missions() -> Dictionary:
	return {
		"z03_s1": _build_s1(),
		"z03_s2": _build_s2(),
		"z03_s3": _build_s3(),
		"z03_s4": _build_s4(),
		"z03_c1": _build_c1(),
		"z03_c2": _build_c2(),
		"z03_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z03_s1", "z03_s2", "z03_s3", "z03_s4", "z03_c1", "z03_c2", "z03_c3"]

# S1 — TOL PERTAMA (Penyusupan | Mendung)
static func _build_s1() -> Dictionary:
	return {
		"id": "z03_s1",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "story",
		"slot": 1,
		"title_key": "z3_s1_title",
		"brief_key": "z3_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "overcast",
		"spawn_pos": Vector3(0.0, 0.15, 29.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 280,
		"bonus_xp": 160,
		"stealth_bonus_extra": 140,
		"objectives": [
			{"id": "obj_z3s1_jammer", "kind": "sabotage", "pos": Vector3(0.0, 0.0, -3.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z3s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -22.5), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 21.0), "waypoints": [Vector3(-6.0, 0.0, 22.0), Vector3(-2.5, 0.0, 19.5)], "alert": false},
			{"role": "guard", "pos": Vector3(4.5, 0.0, 20.5), "waypoints": [Vector3(5.8, 0.0, 22.5), Vector3(2.8, 0.0, 19.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 16.0), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, 14.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z3_s1_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z3_s1_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z3_s1_obj2",
				"target_obj_id": "obj_z3s1_jammer",
				"radio_sender": "HQ",
				"radio_key": "z3_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3s1_jammer"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(1.5, 0.0, -7.5), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(-8.5, 0.0, -10.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z3_s1_obj3",
				"target_obj_id": "obj_z3s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z3_s1_r3",
				"radio_dur": 4.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z3s1_extract"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -3.5)}
				]
			}
		]
	}

# S2 — KONVOI TERHENTI (Serbuan Terbuka | Tengah Hari Cerah)
static func _build_s2() -> Dictionary:
	return {
		"id": "z03_s2",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "story",
		"slot": 2,
		"title_key": "z3_s2_title",
		"brief_key": "z3_s2_brief",
		"tag_key": "tag_assault",
		"weather": "noon_clear",
		"spawn_pos": Vector3(0.0, 0.15, 22.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 340,
		"bonus_xp": 190,
		"objectives": [
			{"id": "obj_z3s2_fuel", "kind": "sabotage", "pos": Vector3(1.5, 0.0, -18.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z3s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -24.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.0, 0.0, 3.0), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(8.0, 0.0, 2.0), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-1.5, 0.0, -8.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(6.2, 0.0, -18.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z3_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z3_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z3_s2_obj2",
				"target_obj_id": "obj_z3s2_fuel",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z3_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 6.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3s2_fuel"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-8.5, 0.0, -21.0), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-18.5, 4.2, -30.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z3_s2_obj3",
				"target_obj_id": "obj_z3s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z3_s2_r3",
				"radio_dur": 4.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z3s2_extract"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -16.0)}
				]
			}
		]
	}

# S3 — ASAP DI ATAS SUNGAI (Operasi & Kejutan + Tebusan | Subuh Berkabus -> Ribut Senja)
static func _build_s3() -> Dictionary:
	return {
		"id": "z03_s3",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "story",
		"slot": 3,
		"title_key": "z3_s3_title",
		"brief_key": "z3_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(9.5, 0.15, 22.0),
		"spawn_yaw": 0.486,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 420,
		"bonus_xp": 230,
		"objectives": [
			{"id": "obj_z3s3_eng", "kind": "hostage", "pos": Vector3(-3.8, 0.1, -41.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z3s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -21.5), "waypoints": [Vector3(-4.0, 0.0, -21.5), Vector3(3.0, 0.0, -21.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -37.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.1, -37.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z3_s3_obj1",
				"target_obj_id": "obj_z3s3_eng",
				"radio_sender": "HQ",
				"radio_key": "z3_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z3s3_eng"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z3_s3_obj2",
				"target_obj_id": "obj_z3s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z3_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "storm_dusk", "shake": 0.55},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -34.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -14.0), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(7.5, 0.0, -1.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-18.5, 4.2, -30.0), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — RUNTUH JAMBATAN (Klimaks Babak 1 / Bos Mejar Bakri | Senja -> Kecemasan Merah)
static func _build_s4() -> Dictionary:
	return {
		"id": "z03_s4",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "story",
		"slot": 4,
		"title_key": "z3_s4_title",
		"brief_key": "z3_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "dusk",
		"spawn_pos": Vector3(0.0, 0.15, 22.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 680,
		"bonus_xp": 420,
		"unlocks_zone": 4,
		"objectives": [
			{"id": "obj_z3s4_ctrl", "kind": "sabotage", "pos": Vector3(0.0, 0.0, -21.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z3s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 26.5), "radius": 5.5, "duration": 25.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, 2.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(-8.5, 0.0, -7.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-18.5, 4.2, -30.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z3_s4_obj1",
				"target_obj_id": "obj_z3s4_ctrl",
				"radio_sender": "HQ",
				"radio_key": "z3_s4_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z3s4_ctrl"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z3_s4_obj2",
				"radio_sender": "MEJAR BAKRI",
				"radio_key": "z3_s4_r2",
				"radio_dur": 5.4,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.60},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -21.5)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -40.5), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(-7.0, 0.10, -38.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(7.0, 0.10, -38.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z3_s4_obj3",
				"duration": 25.0,
				"radio_sender": "HQ",
				"radio_key": "z3_s4_r3",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 22.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3s4_hold"},
					{"kind": "start_hold_waves", "interval": 7.5, "spawns": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, 14.5)},
						{"role": "guard", "pos": Vector3(4.5, 0.0, 14.5)}
					]}
				]
			}
		]
	}

# C1 — LANGIT BESI (Kontrak A — Sniper Overwatch | Tengah Hari Cerah)
static func _build_c1() -> Dictionary:
	return {
		"id": "z03_c1",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "contract",
		"slot": 5,
		"title_key": "z3_c1_title",
		"brief_key": "z3_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "noon_clear",
		"spawn_pos": Vector3(18.5, 4.35, -30.0),
		"spawn_yaw": 2.523,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 440,
		"bonus_xp": 225,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-2.2, 0.0, -2.5), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(0.5, 0.0, -7.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-1.0, 0.0, -14.0), "waypoints": [], "alert": false},
			{"role": "rusher", "pos": Vector3(5.5, 0.0, -19.0), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(0.5, 0.0, -18.5), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-18.5, 4.2, -30.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z3_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z3_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — SABOTAJ KONVOI (Kontrak B — Sabotaj Senyap | Malam Hujan)
static func _build_c2() -> Dictionary:
	return {
		"id": "z03_c2",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "contract",
		"slot": 6,
		"title_key": "z3_c2_title",
		"brief_key": "z3_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_rain",
		"spawn_pos": Vector3(-9.8, 0.15, 9.5),
		"spawn_yaw": -0.564,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 360,
		"stealth_bonus_extra": 420,
		"bonus_xp": 240,
		"objectives": [
			{"id": "obj_z3c2_t1", "kind": "sabotage", "pos": Vector3(-1.2, 0.0, 2.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z3c2_t2", "kind": "sabotage", "pos": Vector3(1.5, 0.0, -9.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z3c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(4.5, 0.0, 5.5), "waypoints": [Vector3(4.5, 0.0, 8.0), Vector3(4.5, 0.0, 1.5)], "alert": false},
			{"role": "guard", "pos": Vector3(-2.5, 0.0, -8.0), "waypoints": [Vector3(-2.5, 0.0, -3.0), Vector3(-2.5, 0.0, -13.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(2.0, 0.0, -18.5), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(-6.0, 0.0, -21.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z3_c2_obj1",
				"target_obj_id": "obj_z3c2_t1",
				"radio_sender": "HQ",
				"radio_key": "z3_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z3c2_t1"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z3_c2_obj2",
				"target_obj_id": "obj_z3c2_t2",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z3_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-2.0, 0.15, 0.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3c2_t2"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z3_c2_obj3",
				"target_obj_id": "obj_z3c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z3_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z3c2_extract"}
				]
			}
		]
	}

# C3 — TEROWONG UTARA (Kontrak C — CQB Depot Kecemasan Merah | Emergency Red)
static func _build_c3() -> Dictionary:
	return {
		"id": "z03_c3",
		"zone_id": 3,
		"biome": "logistics_bridge",
		"type": "contract",
		"slot": 7,
		"title_key": "z3_c3_title",
		"brief_key": "z3_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "emergency_red",
		"spawn_pos": Vector3(0.0, 0.15, -24.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 40.0,
		"bonus_credits": 580,
		"bonus_xp": 280,
		"objectives": [
			{"id": "obj_z3c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -44.5), "radius": 3.8, "duration": 2.2}
		],
		"initial_enemies": [
			{"role": "rusher", "pos": Vector3(-5.8, 0.1, -35.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.8, 0.1, -35.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-7.5, 0.1, -41.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(7.5, 0.1, -41.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(0.0, 0.1, -42.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z3_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z3_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z3_c3_obj2",
				"target_obj_id": "obj_z3c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z3_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z3c3_bp"}
				]
			}
		]
	}
