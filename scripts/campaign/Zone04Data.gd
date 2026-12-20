extends RefCounted

# Data Kandungan Handcrafted — Zon 4: Hutan Bukitan (Fasa 7A — Pembuka Babak 2)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome highland_jungle.

static func get_missions() -> Dictionary:
	return {
		"z04_s1": _build_s1(),
		"z04_s2": _build_s2(),
		"z04_s3": _build_s3(),
		"z04_s4": _build_s4(),
		"z04_c1": _build_c1(),
		"z04_c2": _build_c2(),
		"z04_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z04_s1", "z04_s2", "z04_s3", "z04_s4", "z04_c1", "z04_c2", "z04_c3"]

# S1 — DENAI KABUS (Penyusupan | Pagi Berkabus)
static func _build_s1() -> Dictionary:
	return {
		"id": "z04_s1",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "story",
		"slot": 1,
		"title_key": "z4_s1_title",
		"brief_key": "z4_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "morning_fog",
		"spawn_pos": Vector3(0.0, 0.15, 28.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 360,
		"bonus_xp": 210,
		"stealth_bonus_extra": 160,
		"objectives": [
			{"id": "obj_z4s1_map", "kind": "intel", "pos": Vector3(-7.0, 0.0, -7.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z4s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 19.0), "waypoints": [Vector3(-6.0, 0.0, 20.0), Vector3(-2.5, 0.0, 17.5)], "alert": false},
			{"role": "guard", "pos": Vector3(4.2, 0.0, 19.5), "waypoints": [Vector3(5.2, 0.0, 21.0), Vector3(2.5, 0.0, 17.5)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 13.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z4_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z4_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z4_s1_obj2",
				"target_obj_id": "obj_z4s1_map",
				"radio_sender": "HQ",
				"radio_key": "z4_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 13.0)},
					{"kind": "activate_obj", "obj_id": "obj_z4s1_map"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(1.0, 0.0, -5.0), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(5.8, 0.0, -10.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z4_s1_obj3",
				"target_obj_id": "obj_z4s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z4_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z4s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -5.0)}
				]
			}
		]
	}

# S2 — HUJAN PELURU (Serbuan Terbuka | Hujan Lebat)
static func _build_s2() -> Dictionary:
	return {
		"id": "z04_s2",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "story",
		"slot": 2,
		"title_key": "z4_s2_title",
		"brief_key": "z4_s2_brief",
		"tag_key": "tag_assault",
		"weather": "heavy_rain",
		"spawn_pos": Vector3(0.0, 0.15, 20.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 420,
		"bonus_xp": 240,
		"objectives": [
			{"id": "obj_z4s2_ammo", "kind": "sabotage", "pos": Vector3(0.0, 0.0, -15.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z4s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -25.5), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.5, 0.0, 1.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.0, 0.0, -1.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.0, -11.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(6.2, 0.0, -16.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z4_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z4_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z4_s2_obj2",
				"target_obj_id": "obj_z4s2_ammo",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z4_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 2.5)},
					{"kind": "activate_obj", "obj_id": "obj_z4s2_ammo"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-5.5, 0.0, -22.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-22.5, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z4_s2_obj3",
				"target_obj_id": "obj_z4s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z4_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z4s2_extract"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -14.0)}
				]
			}
		]
	}

# S3 — RIMBA GELAP (Operasi & Kejutan + Tebusan | Subuh Berkabus -> Ribut Senja)
static func _build_s3() -> Dictionary:
	return {
		"id": "z04_s3",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "story",
		"slot": 3,
		"title_key": "z4_s3_title",
		"brief_key": "z4_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(13.5, 0.15, 21.0),
		"spawn_yaw": 0.701,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 490,
		"bonus_xp": 280,
		"objectives": [
			{"id": "obj_z4s3_scout", "kind": "hostage", "pos": Vector3(-3.2, 0.1, -38.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z4s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, -22.5), "waypoints": [Vector3(-6.5, 0.0, -22.5), Vector3(3.0, 0.0, -22.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.2, 0.1, -34.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.2, 0.1, -34.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z4_s3_obj1",
				"target_obj_id": "obj_z4s3_scout",
				"radio_sender": "HQ",
				"radio_key": "z4_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z4s3_scout"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z4_s3_obj2",
				"target_obj_id": "obj_z4s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z4_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "storm_dusk", "shake": 0.50},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -31.5)},
					{"kind": "activate_obj", "obj_id": "obj_z4s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -14.0), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(5.8, 0.0, -6.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-22.5, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — TARING HUTAN (Klimaks Zon 4 / Bos Komander Guntur | Malam Hujan)
static func _build_s4() -> Dictionary:
	return {
		"id": "z04_s4",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "story",
		"slot": 4,
		"title_key": "z4_s4_title",
		"brief_key": "z4_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "night_rain",
		"spawn_pos": Vector3(0.0, 0.15, 20.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 760,
		"bonus_xp": 460,
		"unlocks_zone": 5,
		"objectives": [
			{"id": "obj_z4s4_gen", "kind": "sabotage", "pos": Vector3(-5.0, 0.0, -23.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z4s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 25.5), "radius": 5.5, "duration": 26.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-2.0, 0.0, 2.0), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -14.0), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-22.5, 4.2, -24.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z4_s4_obj1",
				"target_obj_id": "obj_z4s4_gen",
				"radio_sender": "HQ",
				"radio_key": "z4_s4_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z4s4_gen"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z4_s4_obj2",
				"radio_sender": "KOMANDER GUNTUR",
				"radio_key": "z4_s4_r2",
				"radio_dur": 5.4,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -21.5)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -37.0), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(6.2, 0.10, -36.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-5.8, 0.10, -34.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z4_s4_obj3",
				"duration": 26.0,
				"radio_sender": "HQ",
				"radio_key": "z4_s4_r3",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 20.5)},
					{"kind": "activate_obj", "obj_id": "obj_z4s4_hold"},
					{"kind": "start_hold_waves", "interval": 7.5, "spawns": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, 14.0)},
						{"role": "guard", "pos": Vector3(4.5, 0.0, 14.0)}
					]}
				]
			}
		]
	}

# C1 — PEMBURU RIMBA (Kontrak A — Sniper Overwatch | Pagi Berkabus)
static func _build_c1() -> Dictionary:
	return {
		"id": "z04_c1",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "contract",
		"slot": 5,
		"title_key": "z4_c1_title",
		"brief_key": "z4_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "morning_fog",
		"spawn_pos": Vector3(21.5, 4.35, -12.0),
		"spawn_yaw": 1.739,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 500,
		"bonus_xp": 260,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(0.0, 0.0, -2.5), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(1.5, 0.0, -9.0), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-3.5, 0.0, -14.5), "waypoints": [], "alert": false},
			{"role": "rusher", "pos": Vector3(2.8, 0.0, -18.5), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(-1.5, 0.0, -22.0), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-22.5, 4.2, -24.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z4_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z4_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — JEJAK BAYANG (Kontrak B — Sabotaj Senyap | Senja)
static func _build_c2() -> Dictionary:
	return {
		"id": "z04_c2",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "contract",
		"slot": 6,
		"title_key": "z4_c2_title",
		"brief_key": "z4_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "dusk",
		"spawn_pos": Vector3(-19.0, 0.15, 22.0),
		"spawn_yaw": -0.841,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 420,
		"stealth_bonus_extra": 460,
		"bonus_xp": 280,
		"objectives": [
			{"id": "obj_z4c2_tent", "kind": "sabotage", "pos": Vector3(-7.8, 0.0, -10.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z4c2_bunk", "kind": "sabotage", "pos": Vector3(5.0, 0.1, -37.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z4c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(3.2, 0.0, 16.0), "waypoints": [Vector3(3.2, 0.0, 19.0), Vector3(3.2, 0.0, 13.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -7.0), "waypoints": [Vector3(-1.5, 0.0, -2.0), Vector3(-1.5, 0.0, -12.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.1, -34.0), "waypoints": [Vector3(-4.0, 0.1, -34.0), Vector3(4.0, 0.1, -34.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-5.0, 0.1, -40.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z4_c2_obj1",
				"target_obj_id": "obj_z4c2_tent",
				"radio_sender": "HQ",
				"radio_key": "z4_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z4c2_tent"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z4_c2_obj2",
				"target_obj_id": "obj_z4c2_bunk",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z4_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -7.5)},
					{"kind": "activate_obj", "obj_id": "obj_z4c2_bunk"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z4_c2_obj3",
				"target_obj_id": "obj_z4c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z4_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.0)},
					{"kind": "activate_obj", "obj_id": "obj_z4c2_extract"}
				]
			}
		]
	}

# C3 — GUA KOMANDO (Kontrak C — CQB Bunker Hutan | Bunker Gelap)
static func _build_c3() -> Dictionary:
	return {
		"id": "z04_c3",
		"zone_id": 4,
		"biome": "highland_jungle",
		"type": "contract",
		"slot": 7,
		"title_key": "z4_c3_title",
		"brief_key": "z4_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "interior_dark",
		"spawn_pos": Vector3(0.0, 0.15, -24.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 45.0,
		"bonus_credits": 650,
		"bonus_xp": 320,
		"objectives": [
			{"id": "obj_z4c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -41.5), "radius": 3.8, "duration": 2.2}
		],
		"initial_enemies": [
			{"role": "rusher", "pos": Vector3(-5.0, 0.1, -33.0), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.0, 0.1, -33.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-6.2, 0.1, -38.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(6.2, 0.1, -38.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(0.0, 0.1, -40.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z4_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z4_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z4_c3_obj2",
				"target_obj_id": "obj_z4c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z4_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z4c3_bp"}
				]
			}
		]
	}
