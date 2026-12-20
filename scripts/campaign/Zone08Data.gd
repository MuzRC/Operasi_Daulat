extends RefCounted

# Data Kandungan Handcrafted — Zon 8: Kubu Konkrit (Fasa 8A — Pembuka Babak 3)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome concrete_citadel.

static func get_missions() -> Dictionary:
	return {
		"z08_s1": _build_s1(),
		"z08_s2": _build_s2(),
		"z08_s3": _build_s3(),
		"z08_s4": _build_s4(),
		"z08_c1": _build_c1(),
		"z08_c2": _build_c2(),
		"z08_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z08_s1", "z08_s2", "z08_s3", "z08_s4", "z08_c1", "z08_c2", "z08_c3"]

# S1 — RETAKAN PERTAMA (Penyusupan | Subuh Cerah)
static func _build_s1() -> Dictionary:
	return {
		"id": "z08_s1",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "story",
		"slot": 1,
		"title_key": "z8_s1_title",
		"brief_key": "z8_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "dawn_clear",
		"spawn_pos": Vector3(0.0, 0.15, 28.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 640,
		"bonus_xp": 380,
		"stealth_bonus_extra": 240,
		"objectives": [
			{"id": "obj_z8s1_turret", "kind": "sabotage", "pos": Vector3(-8.2, 0.0, -4.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z8s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 20.5), "waypoints": [Vector3(-6.0, 0.0, 21.5), Vector3(-2.5, 0.0, 18.5)], "alert": false},
			{"role": "guard", "pos": Vector3(4.8, 0.0, 21.0), "waypoints": [Vector3(5.8, 0.0, 22.0), Vector3(2.5, 0.0, 18.5)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 15.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z8_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z8_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z8_s1_obj2",
				"target_obj_id": "obj_z8s1_turret",
				"radio_sender": "HQ",
				"radio_key": "z8_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z8s1_turret"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(1.5, 0.0, -4.5), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(6.2, 0.0, -10.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z8_s1_obj3",
				"target_obj_id": "obj_z8s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z8_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z8s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -2.5)}
				]
			}
		]
	}

# S2 — DINDING KELULI (Serbuan Terbuka | Mendung)
static func _build_s2() -> Dictionary:
	return {
		"id": "z08_s2",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "story",
		"slot": 2,
		"title_key": "z8_s2_title",
		"brief_key": "z8_s2_brief",
		"tag_key": "tag_assault",
		"weather": "overcast",
		"spawn_pos": Vector3(0.0, 0.15, 21.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 700,
		"bonus_xp": 420,
		"objectives": [
			{"id": "obj_z8s2_east", "kind": "sabotage", "pos": Vector3(8.0, 0.0, -18.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z8s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -27.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, 3.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.5, 0.0, -3.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-2.5, 0.0, -12.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(4.5, 0.0, -23.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z8_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z8_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z8_s2_obj2",
				"target_obj_id": "obj_z8s2_east",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z8_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 4.0)},
					{"kind": "activate_obj", "obj_id": "obj_z8s2_east"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, -26.0), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z8_s2_obj3",
				"target_obj_id": "obj_z8s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z8_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z8s2_extract"},
					{"kind": "save_cp", "pos": Vector3(2.5, 0.15, -17.5)}
				]
			}
		]
	}

# S3 — AMBUSH KUBU (Operasi & Kejutan + Tebusan | Subuh Cerah -> Kecemasan Merah)
static func _build_s3() -> Dictionary:
	return {
		"id": "z08_s3",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "story",
		"slot": 3,
		"title_key": "z8_s3_title",
		"brief_key": "z8_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "dawn_clear",
		"spawn_pos": Vector3(14.0, 0.15, 22.0),
		"spawn_yaw": 0.689,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 780,
		"bonus_xp": 460,
		"objectives": [
			{"id": "obj_z8s3_demo", "kind": "hostage", "pos": Vector3(-3.8, 0.1, -40.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z8s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-3.5, 0.0, -26.0), "waypoints": [Vector3(-6.0, 0.0, -26.0), Vector3(3.0, 0.0, -26.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -36.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.1, -36.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z8_s3_obj1",
				"target_obj_id": "obj_z8s3_demo",
				"radio_sender": "HQ",
				"radio_key": "z8_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z8s3_demo"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z8_s3_obj2",
				"target_obj_id": "obj_z8s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z8_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.58},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -34.0)},
					{"kind": "activate_obj", "obj_id": "obj_z8s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -15.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-5.8, 0.0, -7.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — BENTENG TERAKHIR (Klimaks Zon 8 / Bos Komander Jagat | Mendung -> Ribut Senja)
static func _build_s4() -> Dictionary:
	return {
		"id": "z08_s4",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "story",
		"slot": 4,
		"title_key": "z8_s4_title",
		"brief_key": "z8_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "overcast",
		"spawn_pos": Vector3(0.0, 0.15, 21.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 1280,
		"bonus_xp": 740,
		"unlocks_zone": 9,
		"objectives": [
			{"id": "obj_z8s4_hyd", "kind": "sabotage", "pos": Vector3(-4.8, 0.0, -24.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z8s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 26.0), "radius": 5.5, "duration": 30.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.2, 0.0, 5.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -14.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z8_s4_obj1",
				"target_obj_id": "obj_z8s4_hyd",
				"radio_sender": "HQ",
				"radio_key": "z8_s4_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z8s4_hyd"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z8_s4_obj2",
				"radio_sender": "KOMANDER JAGAT",
				"radio_key": "z8_s4_r2",
				"radio_dur": 5.4,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "weather_shift", "weather_id": "storm_dusk", "shake": 0.62},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.8)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -40.0), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(7.0, 0.10, -38.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-7.0, 0.10, -37.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z8_s4_obj3",
				"duration": 30.0,
				"radio_sender": "HQ",
				"radio_key": "z8_s4_r3",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 21.0)},
					{"kind": "activate_obj", "obj_id": "obj_z8s4_hold"},
					{"kind": "start_hold_waves", "interval": 6.8, "spawns": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, 14.5)},
						{"role": "guard", "pos": Vector3(4.5, 0.0, 14.5)}
					]}
				]
			}
		]
	}

# C1 — MATA KUBU (Kontrak A — Sniper Overwatch | Subuh Cerah)
static func _build_c1() -> Dictionary:
	return {
		"id": "z08_c1",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "contract",
		"slot": 5,
		"title_key": "z8_c1_title",
		"brief_key": "z8_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "dawn_clear",
		"spawn_pos": Vector3(21.0, 4.35, -4.5),
		"spawn_yaw": 1.269,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 780,
		"bonus_xp": 430,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, -3.0), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -9.0), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(2.8, 0.0, -14.5), "waypoints": [], "alert": false},
			{"role": "rusher", "pos": Vector3(-4.0, 0.0, -19.5), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(-5.8, 0.0, -21.5), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z8_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z8_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — DUA MERIAM (Kontrak B — Sabotaj Senyap | Malam Cerah)
static func _build_c2() -> Dictionary:
	return {
		"id": "z08_c2",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "contract",
		"slot": 6,
		"title_key": "z8_c2_title",
		"brief_key": "z8_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(-19.0, 0.15, 21.5),
		"spawn_yaw": -0.841,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 680,
		"stealth_bonus_extra": 620,
		"bonus_xp": 440,
		"objectives": [
			{"id": "obj_z8c2_t1", "kind": "sabotage", "pos": Vector3(-8.2, 0.0, -4.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z8c2_t2", "kind": "sabotage", "pos": Vector3(8.0, 0.0, -18.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z8c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(3.0, 0.0, 15.0), "waypoints": [Vector3(3.0, 0.0, 18.5), Vector3(3.0, 0.0, 13.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -8.5), "waypoints": [Vector3(-1.5, 0.0, -3.5), Vector3(-1.5, 0.0, -14.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -25.5), "waypoints": [Vector3(-4.0, 0.0, -25.5), Vector3(4.0, 0.0, -25.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.2, 0.0, -10.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z8_c2_obj1",
				"target_obj_id": "obj_z8c2_t1",
				"radio_sender": "HQ",
				"radio_key": "z8_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z8c2_t1"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z8_c2_obj2",
				"target_obj_id": "obj_z8c2_t2",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z8_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -2.5)},
					{"kind": "activate_obj", "obj_id": "obj_z8c2_t2"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z8_c2_obj3",
				"target_obj_id": "obj_z8c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z8_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z8c2_extract"}
				]
			}
		]
	}

# C3 — RUANG BESI GELAP (Kontrak C — CQB | Bunker Gelap)
static func _build_c3() -> Dictionary:
	return {
		"id": "z08_c3",
		"zone_id": 8,
		"biome": "concrete_citadel",
		"type": "contract",
		"slot": 7,
		"title_key": "z8_c3_title",
		"brief_key": "z8_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "interior_dark",
		"spawn_pos": Vector3(0.0, 0.15, -26.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 55.0,
		"bonus_credits": 900,
		"bonus_xp": 480,
		"objectives": [
			{"id": "obj_z8c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -43.5), "radius": 3.8, "duration": 2.2}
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
				"label_key": "z8_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z8_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z8_c3_obj2",
				"target_obj_id": "obj_z8c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z8_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z8c3_bp"}
				]
			}
		]
	}
