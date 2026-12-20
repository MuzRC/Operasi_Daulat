extends RefCounted

# Data Kandungan Handcrafted — Zon 10: Menara Satelit (Fasa 8B — Klimaks Akhir)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik) pada biome satellite_spire.
# Bos Akhir: Komander Daris (Unit Alpha vs Barisan Besi).

static func get_missions() -> Dictionary:
	return {
		"z10_s1": _build_s1(),
		"z10_s2": _build_s2(),
		"z10_s3": _build_s3(),
		"z10_s4": _build_s4(),
		"z10_c1": _build_c1(),
		"z10_c2": _build_c2(),
		"z10_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z10_s1", "z10_s2", "z10_s3", "z10_s4", "z10_c1", "z10_c2", "z10_c3"]

# S1 — TANGGA RIBUT (Penyusupan | Ribut Senja)
static func _build_s1() -> Dictionary:
	return {
		"id": "z10_s1",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "story",
		"slot": 1,
		"title_key": "z10_s1_title",
		"brief_key": "z10_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "storm_dusk",
		"spawn_pos": Vector3(0.0, 0.15, 27.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 820,
		"bonus_xp": 480,
		"stealth_bonus_extra": 300,
		"objectives": [
			{"id": "obj_z10s1_radw", "kind": "sabotage", "pos": Vector3(-8.2, 0.0, -4.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z10s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 27.5), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, 20.0), "waypoints": [Vector3(-6.0, 0.0, 21.0), Vector3(-2.5, 0.0, 18.0)], "alert": false},
			{"role": "guard", "pos": Vector3(4.8, 0.0, 20.5), "waypoints": [Vector3(5.8, 0.0, 21.5), Vector3(2.5, 0.0, 18.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 14.8), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z10_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z10_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z10_s1_obj2",
				"target_obj_id": "obj_z10s1_radw",
				"radio_sender": "HQ",
				"radio_key": "z10_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z10s1_radw"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(1.5, 0.0, -4.5), "waypoints": [], "alert": false},
						{"role": "rusher", "pos": Vector3(6.2, 0.0, -10.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z10_s1_obj3",
				"target_obj_id": "obj_z10s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z10_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z10s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -2.5)}
				]
			}
		]
	}

# S2 — GARIS KILAT (Serbuan Terbuka | Hujan Lebat)
static func _build_s2() -> Dictionary:
	return {
		"id": "z10_s2",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "story",
		"slot": 2,
		"title_key": "z10_s2_title",
		"brief_key": "z10_s2_brief",
		"tag_key": "tag_assault",
		"weather": "heavy_rain",
		"spawn_pos": Vector3(0.0, 0.15, 21.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 900,
		"bonus_xp": 540,
		"objectives": [
			{"id": "obj_z10s2_rade", "kind": "sabotage", "pos": Vector3(8.0, 0.0, -18.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z10s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -27.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(1.5, 0.0, 3.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.5, 0.0, -3.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-2.5, 0.0, -12.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(4.5, 0.0, -23.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z10_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z10_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z10_s2_obj2",
				"target_obj_id": "obj_z10s2_rade",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z10_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 4.0)},
					{"kind": "activate_obj", "obj_id": "obj_z10s2_rade"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-4.5, 0.0, -26.0), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z10_s2_obj3",
				"target_obj_id": "obj_z10s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z10_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z10s2_extract"},
					{"kind": "save_cp", "pos": Vector3(2.5, 0.15, -17.5)}
				]
			}
		]
	}

# S3 — KUNCI AKHIR (Operasi & Kejutan + Tebusan | Malam Cerah -> Emergency Red)
static func _build_s3() -> Dictionary:
	return {
		"id": "z10_s3",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "story",
		"slot": 3,
		"title_key": "z10_s3_title",
		"brief_key": "z10_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "night_clear",
		"spawn_pos": Vector3(14.0, 0.15, 22.0),
		"spawn_yaw": 0.689,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 980,
		"bonus_xp": 590,
		"objectives": [
			{"id": "obj_z10s3_spec", "kind": "hostage", "pos": Vector3(-3.8, 0.1, -40.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_z10s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 27.5), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-3.5, 0.0, -26.0), "waypoints": [Vector3(-6.0, 0.0, -26.0), Vector3(3.0, 0.0, -26.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -36.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.8, 0.1, -36.5), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z10_s3_obj1",
				"target_obj_id": "obj_z10s3_spec",
				"radio_sender": "HQ",
				"radio_key": "z10_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z10s3_spec"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z10_s3_obj2",
				"target_obj_id": "obj_z10s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z10_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.65},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -34.0)},
					{"kind": "activate_obj", "obj_id": "obj_z10s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -15.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(-5.8, 0.0, -7.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# S4 — OPERASI DAULAT: JAM TERAKHIR (Klimaks Penuh & Bos Akhir Komander Daris)
static func _build_s4() -> Dictionary:
	return {
		"id": "z10_s4",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "story",
		"slot": 4,
		"title_key": "z10_s4_title",
		"brief_key": "z10_s4_brief",
		"tag_key": "tag_final_boss",
		"weather": "storm_dusk",
		"spawn_pos": Vector3(0.0, 0.15, 21.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"armor_boost": 30.0,
		"bonus_credits": 2200,
		"bonus_xp": 1500,
		"campaign_finale": true,
		"objectives": [
			{"id": "obj_z10s4_core", "kind": "sabotage", "pos": Vector3(-4.8, 0.0, -24.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z10s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.15, 26.5), "radius": 5.8, "duration": 35.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-1.2, 0.0, 5.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.2, 0.0, -14.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(-4.8, 0.0, -17.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-21.0, 4.2, -24.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z10_s4_obj1",
				"target_obj_id": "obj_z10s4_core",
				"radio_sender": "HQ",
				"radio_key": "z10_s4_r1",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z10s4_core"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z10_s4_obj2",
				"radio_sender": "KOMANDER DARIS",
				"radio_key": "z10_s4_r2",
				"radio_dur": 5.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.72},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.8)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -40.5), "waypoints": [], "alert": true, "vip": true},
						{"role": "heavy", "pos": Vector3(-6.8, 0.10, -37.5), "waypoints": [], "alert": true},
						{"role": "radio_op", "pos": Vector3(7.0, 0.10, -38.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(4.5, 0.10, -34.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z10_s4_obj3",
				"duration": 35.0,
				"radio_sender": "HQ",
				"radio_key": "z10_s4_r3",
				"radio_dur": 5.5,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 21.0)},
					{"kind": "activate_obj", "obj_id": "obj_z10s4_hold"},
					{"kind": "start_hold_waves", "interval": 6.5, "spawns": [
						{"role": "rusher", "pos": Vector3(-5.0, 0.0, 14.5)},
						{"role": "guard", "pos": Vector3(5.0, 0.0, 14.5)},
						{"role": "rusher", "pos": Vector3(0.0, 0.0, 13.0)}
					]}
				]
			}
		]
	}

# C1 — LANGIT RIBUT (Kontrak A — Sniper Overwatch | Senja)
static func _build_c1() -> Dictionary:
	return {
		"id": "z10_c1",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "contract",
		"slot": 5,
		"title_key": "z10_c1_title",
		"brief_key": "z10_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "dusk",
		"spawn_pos": Vector3(21.0, 4.35, -4.5),
		"spawn_yaw": 1.269,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 960,
		"bonus_xp": 540,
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
				"label_key": "z10_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z10_c1_r1",
				"radio_dur": 5.0
			}
		]
	}

# C2 — OPERASI HENING (Kontrak B — Sabotaj Senyap | Malam Cerah)
static func _build_c2() -> Dictionary:
	return {
		"id": "z10_c2",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "contract",
		"slot": 6,
		"title_key": "z10_c2_title",
		"brief_key": "z10_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(-19.0, 0.15, 21.5),
		"spawn_yaw": -0.841,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 860,
		"stealth_bonus_extra": 750,
		"bonus_xp": 560,
		"objectives": [
			{"id": "obj_z10c2_rw", "kind": "sabotage", "pos": Vector3(-8.2, 0.0, -4.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z10c2_re", "kind": "sabotage", "pos": Vector3(8.0, 0.0, -18.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_z10c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, 27.5), "radius": 4.0, "duration": 1.0}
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
				"label_key": "z10_c2_obj1",
				"target_obj_id": "obj_z10c2_rw",
				"radio_sender": "HQ",
				"radio_key": "z10_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_z10c2_rw"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z10_c2_obj2",
				"target_obj_id": "obj_z10c2_re",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z10_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-5.0, 0.15, -2.5)},
					{"kind": "activate_obj", "obj_id": "obj_z10c2_re"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z10_c2_obj3",
				"target_obj_id": "obj_z10c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z10_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 14.0)},
					{"kind": "activate_obj", "obj_id": "obj_z10c2_extract"}
				]
			}
		]
	}

# C3 — TERAS DARIS (Kontrak C — CQB Elit Akhir | Emergency Red)
static func _build_c3() -> Dictionary:
	return {
		"id": "z10_c3",
		"zone_id": 10,
		"biome": "satellite_spire",
		"type": "contract",
		"slot": 7,
		"title_key": "z10_c3_title",
		"brief_key": "z10_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "emergency_red",
		"spawn_pos": Vector3(0.0, 0.15, -26.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 60.0,
		"bonus_credits": 1200,
		"bonus_xp": 600,
		"objectives": [
			{"id": "obj_z10c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -43.5), "radius": 3.8, "duration": 2.2}
		],
		"initial_enemies": [
			{"role": "rusher", "pos": Vector3(-5.8, 0.1, -34.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.8, 0.1, -34.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(-7.5, 0.1, -40.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(7.5, 0.1, -40.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(0.0, 0.1, -41.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z10_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z10_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z10_c3_obj2",
				"target_obj_id": "obj_z10c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z10_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_z10c3_bp"}
				]
			}
		]
	}
