extends RefCounted

# Data Kandungan Handcrafted — Zon 7: Kem Tebusan (Fasa 7B — Akhir Babak 2)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome hostage_compound.

static func get_missions() -> Dictionary:
	return {
		"z07_s1": _build_s1(),
		"z07_s2": _build_s2(),
		"z07_s3": _build_s3(),
		"z07_s4": _build_s4(),
		"z07_c1": _build_c1(),
		"z07_c2": _build_c2(),
		"z07_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z07_s1", "z07_s2", "z07_s3", "z07_s4", "z07_c1", "z07_c2", "z07_c3"]

# S1 — KAWAT BERDURI (Penyusupan | Malam Cerah)
static func _build_s1() -> Dictionary:
	return {
		"id": "z07_s1",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "story",
		"slot": 1,
		"title_key": "z7_s1_title",
		"brief_key": "z7_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(0.0, 0.15, 28.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 560,
		"bonus_xp": 320,
		"stealth_bonus_extra": 220,
		"objectives": [
			{"id": "obj_z7s1_list", "kind": "intel", "pos": Vector3(-7.5, 0.0, -3.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z7s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 20.0), "waypoints": [Vector3(-6.0, 0.0, 21.0), Vector3(-2.5, 0.0, 18.5)], "alert": false},
			{"role": "guard", "pos": Vector3(4.8, 0.0, 20.0), "waypoints": [Vector3(5.8, 0.0, 21.5), Vector3(2.5, 0.0, 18.5)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 15.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z7_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z7_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z7_s1_obj2",
				"target_obj_id": "obj_z7s1_list",
				"radio_sender": "HQ",
				"radio_key": "z7_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z7s1_list"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(2.0, 0.0, -3.5), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(5.8, 0.0, -10.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z7_s1_obj3",
				"target_obj_id": "obj_z7s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z7_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z7s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -2.0)}
				]
			}
		]
	}

# S2 — BLOK SEL (Serbuan Terbuka | Subuh Berkabus)
static func _build_s2() -> Dictionary:
	return {
		"id": "z07_s2",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "story",
		"slot": 2,
		"title_key": "z7_s2_title",
		"brief_key": "z7_s2_brief",
		"tag_key": "tag_assault",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(0.0, 0.15, 21.0),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 620,
		"bonus_xp": 360,
		"objectives": [
			{"id": "obj_z7s2_alarm", "kind": "sabotage", "pos": Vector3(7.6, 0.0, -18.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z7s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -27.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, 3.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -3.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-2.5, 0.0, -14.0), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(5.0, 0.0, -22.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z7_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z7_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z7_s2_obj2",
				"target_obj_id": "obj_z7s2_alarm",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z7_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 4.0)},
					{"kind": "activate_obj", "obj_id": "obj_z7s2_alarm"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-4.8, 0.0, -25.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z7_s2_obj3",
				"target_obj_id": "obj_z7s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z7_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z7s2_extract"},
					{"kind": "save_cp", "pos": Vector3(2.5, 0.15, -17.5)}
				]
			}
		]
	}

# S3 — RANTAI BESI (Operasi & Kejutan + Tebusan | Malam Cerah -> Kecemasan Merah)
static func _build_s3() -> Dictionary:
	return {
		"id": "z07_s3",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "story",
		"slot": 3,
		"title_key": "z7_s3_title",
		"brief_key": "z7_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "night_clear",
		"spawn_pos": Vector3(14.0, 0.15, 22.0),
		"spawn_yaw": 0.689,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 700,
		"bonus_xp": 410,
		"objectives": [
			{"id": "obj_z7s3_off", "kind": "hostage", "pos": Vector3(-3.8, 0.1, -40.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z7s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-3.5, 0.0, -26.0), "waypoints": [Vector3(-6.0, 0.0, -26.0), Vector3(3.0, 0.0, -26.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -36.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.1, -36.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z7_s3_obj1",
				"target_obj_id": "obj_z7s3_off",
				"radio_sender": "HQ",
				"radio_key": "z7_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z7s3_off"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z7_s3_obj2",
				"target_obj_id": "obj_z7s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z7_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.55},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -34.0)},
					{"kind": "activate_obj", "obj_id": "obj_z7s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -15.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-5.8, 0.0, -7.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — BEBAS DARI KEM (Klimaks Babak 2 / Bos Kolonel Wira | Subuh Berkabus -> Malam Hujan)
static func _build_s4() -> Dictionary:
	return {
		"id": "z07_s4",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "story",
		"slot": 4,
		"title_key": "z7_s4_title",
		"brief_key": "z7_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(0.0, 0.15, 21.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 1150,
		"bonus_xp": 680,
		"unlocks_zone": 8,
		"objectives": [
			{"id": "obj_z7s4_lock", "kind": "sabotage", "pos": Vector3(-5.0, 0.0, -24.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z7s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 26.0), "radius": 5.5, "duration": 28.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.0, 0.0, 5.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -14.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z7_s4_obj1",
				"target_obj_id": "obj_z7s4_lock",
				"radio_sender": "HQ",
				"radio_key": "z7_s4_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z7s4_lock"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z7_s4_obj2",
				"radio_sender": "KOLONEL WIRA",
				"radio_key": "z7_s4_r2",
				"radio_dur": 5.4,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "weather_shift", "weather_id": "night_rain", "shake": 0.60},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.5)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -40.0), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(7.0, 0.10, -38.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-7.0, 0.10, -37.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z7_s4_obj3",
				"duration": 28.0,
				"radio_sender": "HQ",
				"radio_key": "z7_s4_r3",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 21.0)},
					{"kind": "activate_obj", "obj_id": "obj_z7s4_hold"},
					{"kind": "start_hold_waves", "interval": 7.0, "spawns": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, 14.5)},
						{"role": "guard", "pos": Vector3(4.5, 0.0, 14.5)}
					]}
				]
			}
		]
	}

# C1 — MENARA SOROT (Kontrak A — Sniper Overwatch | Subuh Berkabus)
static func _build_c1() -> Dictionary:
	return {
		"id": "z07_c1",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "contract",
		"slot": 5,
		"title_key": "z7_c1_title",
		"brief_key": "z7_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(21.0, 4.35, -6.5),
		"spawn_yaw": 1.395,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 700,
		"bonus_xp": 380,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, -3.0), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -9.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(2.8, 0.0, -14.5), "waypoints": [], "alert": false},
			{"role": "rusher", "pos": Vector3(-4.0, 0.0, -18.5), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(-4.0, 0.0, -25.0), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z7_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z7_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — KUNCI SENYAP (Kontrak B — Sabotaj Senyap | Malam Cerah)
static func _build_c2() -> Dictionary:
	return {
		"id": "z07_c2",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "contract",
		"slot": 6,
		"title_key": "z7_c2_title",
		"brief_key": "z7_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(-19.0, 0.15, 21.5),
		"spawn_yaw": -0.841,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 600,
		"stealth_bonus_extra": 580,
		"bonus_xp": 390,
		"objectives": [
			{"id": "obj_z7c2_cb1", "kind": "sabotage", "pos": Vector3(-7.5, 0.0, -3.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z7c2_cb2", "kind": "sabotage", "pos": Vector3(7.6, 0.0, -18.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z7c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 28.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(3.0, 0.0, 15.0), "waypoints": [Vector3(3.0, 0.0, 18.5), Vector3(3.0, 0.0, 13.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-1.5, 0.0, -9.0), "waypoints": [Vector3(-1.5, 0.0, -3.5), Vector3(-1.5, 0.0, -14.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -25.0), "waypoints": [Vector3(-4.0, 0.0, -25.0), Vector3(4.0, 0.0, -25.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.2, 0.0, -11.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z7_c2_obj1",
				"target_obj_id": "obj_z7c2_cb1",
				"radio_sender": "HQ",
				"radio_key": "z7_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z7c2_cb1"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z7_c2_obj2",
				"target_obj_id": "obj_z7c2_cb2",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z7_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -1.5)},
					{"kind": "activate_obj", "obj_id": "obj_z7c2_cb2"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z7_c2_obj3",
				"target_obj_id": "obj_z7c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z7_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z7c2_extract"}
				]
			}
		]
	}

# C3 — SEL MERAH (Kontrak C — CQB | Emergency Red)
static func _build_c3() -> Dictionary:
	return {
		"id": "z07_c3",
		"zone_id": 7,
		"biome": "hostage_compound",
		"type": "contract",
		"slot": 7,
		"title_key": "z7_c3_title",
		"brief_key": "z7_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "emergency_red",
		"spawn_pos": Vector3(0.0, 0.15, -26.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 50.0,
		"bonus_credits": 840,
		"bonus_xp": 440,
		"objectives": [
			{"id": "obj_z7c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -43.5), "radius": 3.8, "duration": 2.2}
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
				"label_key": "z7_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z7_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z7_c3_obj2",
				"target_obj_id": "obj_z7c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z7_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z7c3_bp"}
				]
			}
		]
	}
