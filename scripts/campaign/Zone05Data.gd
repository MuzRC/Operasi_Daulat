extends RefCounted

# Data Kandungan Handcrafted — Zon 5: Stesen Pemancar (Fasa 7A)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome relay_station.

static func get_missions() -> Dictionary:
	return {
		"z05_s1": _build_s1(),
		"z05_s2": _build_s2(),
		"z05_s3": _build_s3(),
		"z05_s4": _build_s4(),
		"z05_c1": _build_c1(),
		"z05_c2": _build_c2(),
		"z05_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z05_s1", "z05_s2", "z05_s3", "z05_s4", "z05_c1", "z05_c2", "z05_c3"]

# S1 — ISYARAT TERPUTUS (Penyusupan | Senja)
static func _build_s1() -> Dictionary:
	return {
		"id": "z05_s1",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "story",
		"slot": 1,
		"title_key": "z5_s1_title",
		"brief_key": "z5_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "dusk",
		"spawn_pos": Vector3(0.0, 0.15, 28.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 420,
		"bonus_xp": 240,
		"stealth_bonus_extra": 180,
		"objectives": [
			{"id": "obj_z5s1_dish", "kind": "sabotage", "pos": Vector3(-7.0, 0.0, -5.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z5s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 19.5), "waypoints": [Vector3(-6.0, 0.0, 20.5), Vector3(-2.5, 0.0, 18.0)], "alert": false},
			{"role": "guard", "pos": Vector3(4.8, 0.0, 19.5), "waypoints": [Vector3(5.8, 0.0, 21.0), Vector3(2.5, 0.0, 18.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 14.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z5_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z5_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z5_s1_obj2",
				"target_obj_id": "obj_z5s1_dish",
				"radio_sender": "HQ",
				"radio_key": "z5_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 13.5)},
					{"kind": "activate_obj", "obj_id": "obj_z5s1_dish"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(2.0, 0.0, -5.0), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(6.2, 0.0, -10.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z5_s1_obj3",
				"target_obj_id": "obj_z5s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z5_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z5s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -3.5)}
				]
			}
		]
	}

# S2 — FREKUENSI MERAH (Serbuan Terbuka | Malam Cerah)
static func _build_s2() -> Dictionary:
	return {
		"id": "z05_s2",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "story",
		"slot": 2,
		"title_key": "z5_s2_title",
		"brief_key": "z5_s2_brief",
		"tag_key": "tag_assault",
		"weather": "night_clear",
		"spawn_pos": Vector3(0.0, 0.15, 20.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 490,
		"bonus_xp": 280,
		"objectives": [
			{"id": "obj_z5s2_mast", "kind": "sabotage", "pos": Vector3(8.5, 0.0, -8.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z5s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -27.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-2.5, 0.0, 3.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.0, 0.0, -1.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -12.0), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-6.2, 0.0, -18.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z5_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z5_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z5_s2_obj2",
				"target_obj_id": "obj_z5s2_mast",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z5_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 4.0)},
					{"kind": "activate_obj", "obj_id": "obj_z5s2_mast"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(6.5, 0.0, -21.0), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-20.5, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z5_s2_obj3",
				"target_obj_id": "obj_z5s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z5_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z5s2_extract"},
					{"kind": "save_cp", "pos": Vector3(4.0, 0.15, -14.0)}
				]
			}
		]
	}

# S3 — MENARA BISU (Operasi & Kejutan + Tebusan | Subuh Berkabus -> Kecemasan Merah)
static func _build_s3() -> Dictionary:
	return {
		"id": "z05_s3",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "story",
		"slot": 3,
		"title_key": "z5_s3_title",
		"brief_key": "z5_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(14.0, 0.15, 22.0),
		"spawn_yaw": 0.689,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 560,
		"bonus_xp": 320,
		"objectives": [
			{"id": "obj_z5s3_tech", "kind": "hostage", "pos": Vector3(-3.8, 0.1, -40.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z5s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-3.5, 0.0, -25.5), "waypoints": [Vector3(-6.0, 0.0, -25.5), Vector3(3.0, 0.0, -25.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -36.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.1, -36.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z5_s3_obj1",
				"target_obj_id": "obj_z5s3_tech",
				"radio_sender": "HQ",
				"radio_key": "z5_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z5s3_tech"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z5_s3_obj2",
				"target_obj_id": "obj_z5s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z5_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.55},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -34.0)},
					{"kind": "activate_obj", "obj_id": "obj_z5s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -16.0), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-5.8, 0.0, -5.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-20.5, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — SUIS UTAMA (Klimaks Zon 5 / Bos Mejar Iskandar | Ribut Senja)
static func _build_s4() -> Dictionary:
	return {
		"id": "z05_s4",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "story",
		"slot": 4,
		"title_key": "z5_s4_title",
		"brief_key": "z5_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "storm_dusk",
		"spawn_pos": Vector3(0.0, 0.15, 21.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 880,
		"bonus_xp": 540,
		"unlocks_zone": 6,
		"objectives": [
			{"id": "obj_z5s4_gen", "kind": "sabotage", "pos": Vector3(-8.5, 0.0, -19.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z5s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 25.5), "radius": 5.5, "duration": 26.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.5, 0.0, 5.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -16.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-20.5, 4.2, -24.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z5_s4_obj1",
				"target_obj_id": "obj_z5s4_gen",
				"radio_sender": "HQ",
				"radio_key": "z5_s4_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z5s4_gen"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z5_s4_obj2",
				"radio_sender": "MEJAR ISKANDAR",
				"radio_key": "z5_s4_r2",
				"radio_dur": 5.4,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.0)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -39.5), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(7.0, 0.10, -38.0), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-7.0, 0.10, -37.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z5_s4_obj3",
				"duration": 26.0,
				"radio_sender": "HQ",
				"radio_key": "z5_s4_r3",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 20.5)},
					{"kind": "activate_obj", "obj_id": "obj_z5s4_hold"},
					{"kind": "start_hold_waves", "interval": 7.5, "spawns": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, 14.0)},
						{"role": "guard", "pos": Vector3(4.5, 0.0, 14.0)}
					]}
				]
			}
		]
	}

# C1 — MATA SATELIT (Kontrak A — Sniper Overwatch | Mendung)
static func _build_c1() -> Dictionary:
	return {
		"id": "z05_c1",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "contract",
		"slot": 5,
		"title_key": "z5_c1_title",
		"brief_key": "z5_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "overcast",
		"spawn_pos": Vector3(20.5, 4.35, -18.0),
		"spawn_yaw": 1.989,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 580,
		"bonus_xp": 300,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(0.0, 0.0, -3.5), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(0.5, 0.0, -10.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-2.5, 0.0, -16.0), "waypoints": [], "alert": false},
			{"role": "rusher", "pos": Vector3(4.0, 0.0, -19.5), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(-1.0, 0.0, -25.0), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-20.5, 4.2, -24.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z5_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z5_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — SABOTAJ BUKIT (Kontrak B — Sabotaj Senyap | Malam Cerah)
static func _build_c2() -> Dictionary:
	return {
		"id": "z05_c2",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "contract",
		"slot": 6,
		"title_key": "z5_c2_title",
		"brief_key": "z5_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(-19.0, 0.15, 21.0),
		"spawn_yaw": -0.841,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 480,
		"stealth_bonus_extra": 500,
		"bonus_xp": 310,
		"objectives": [
			{"id": "obj_z5c2_g1", "kind": "sabotage", "pos": Vector3(-8.5, 0.0, -19.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z5c2_g2", "kind": "sabotage", "pos": Vector3(7.5, 0.0, 1.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z5c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(3.0, 0.0, 14.5), "waypoints": [Vector3(3.0, 0.0, 18.0), Vector3(3.0, 0.0, 12.5)], "alert": false},
			{"role": "guard", "pos": Vector3(-2.5, 0.0, -9.0), "waypoints": [Vector3(-2.5, 0.0, -3.5), Vector3(-2.5, 0.0, -14.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -24.5), "waypoints": [Vector3(-4.0, 0.0, -24.5), Vector3(4.0, 0.0, -24.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.0, -7.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z5_c2_obj1",
				"target_obj_id": "obj_z5c2_g1",
				"radio_sender": "HQ",
				"radio_key": "z5_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z5c2_g1"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z5_c2_obj2",
				"target_obj_id": "obj_z5c2_g2",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z5_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z5c2_g2"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z5_c2_obj3",
				"target_obj_id": "obj_z5c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z5_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 13.5)},
					{"kind": "activate_obj", "obj_id": "obj_z5c2_extract"}
				]
			}
		]
	}

# C3 — BILIK KAWALAN MERAH (Kontrak C — CQB | Emergency Red)
static func _build_c3() -> Dictionary:
	return {
		"id": "z05_c3",
		"zone_id": 5,
		"biome": "relay_station",
		"type": "contract",
		"slot": 7,
		"title_key": "z5_c3_title",
		"brief_key": "z5_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "emergency_red",
		"spawn_pos": Vector3(0.0, 0.15, -26.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 45.0,
		"bonus_credits": 720,
		"bonus_xp": 360,
		"objectives": [
			{"id": "obj_z5c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -43.5), "radius": 3.8, "duration": 2.2}
		],
		"initial_enemies": [
			{"role": "rusher", "pos": Vector3(-5.8, 0.1, -34.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.8, 0.1, -34.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-7.5, 0.1, -40.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(7.5, 0.1, -40.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(0.0, 0.1, -41.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z5_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z5_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z5_c3_obj2",
				"target_obj_id": "obj_z5c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z5_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z5c3_bp"}
				]
			}
		]
	}
