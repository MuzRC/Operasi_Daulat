extends RefCounted

# Data Kandungan Handcrafted — Zon 1: Pesisir & Jeti (Fasa 6A)
# Mengandungi 7 misi berbeza (4 Misi Cerita Wajib + 3 Kontrak Unik).
# Setiap misi ada titik mula, cuaca, status pintu, musuh, objektif, twist & dialog radio tersendiri.
# Tiada had masa / countdown 72 jam.

static func get_missions() -> Dictionary:
	return {
		"z01_s1": _build_s1(),
		"z01_s2": _build_s2(),
		"z01_s3": _build_s3(),
		"z01_s4": _build_s4(),
		"z01_c1": _build_c1(),
		"z01_c2": _build_c2(),
		"z01_c3": _build_c3()
	}

static func get_mission_order() -> Array[String]:
	return ["z01_s1", "z01_s2", "z01_s3", "z01_s4", "z01_c1", "z01_c2", "z01_c3"]

# ------------------------------------------------------------------------------
# S1 — PENDARATAN GELAP (Penyusupan | Malam Hujan)
# ------------------------------------------------------------------------------
static func _build_s1() -> Dictionary:
	return {
		"id": "z01_s1",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "story",
		"slot": 1,
		"title_key": "z1_s1_title",
		"brief_key": "z1_s1_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_rain",
		"spawn_pos": Vector3(0.0, 0.35, 29.2),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": false},
		"bonus_credits": 120,
		"bonus_xp": 80,
		"stealth_bonus_extra": 100,
		"objectives": [
			{"id": "obj_s1_intel", "kind": "intel", "pos": Vector3(-5.8, 0.0, 1.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_s1_extract", "kind": "extract", "pos": Vector3(0.0, 0.28, 29.0), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.2, 0.0, 18.8), "waypoints": [Vector3(-6.2, 0.0, 20.0), Vector3(-2.4, 0.0, 18.5)], "alert": false},
			{"role": "guard", "pos": Vector3(5.2, 0.0, 18.2), "waypoints": [Vector3(5.8, 0.0, 20.5), Vector3(3.0, 0.0, 17.5)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, 14.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z1_s1_obj1",
				"required_kills": 3,
				"radio_sender": "HQ",
				"radio_key": "z1_s1_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z1_s1_obj2",
				"target_obj_id": "obj_s1_intel",
				"radio_sender": "HQ",
				"radio_key": "z1_s1_r2",
				"radio_dur": 4.8,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_a"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 11.2)},
					{"kind": "activate_obj", "obj_id": "obj_s1_intel"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "guard", "pos": Vector3(-5.0, 0.0, -3.5), "waypoints": [Vector3(-6.0, 0.0, -1.0), Vector3(-2.5, 0.0, -4.5)], "alert": false},
						{"role": "rusher", "pos": Vector3(5.6, 0.0, -8.5), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z1_s1_obj3",
				"target_obj_id": "obj_s1_extract",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z1_s1_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_s1_extract"},
					{"kind": "save_cp", "pos": Vector3(-4.0, 0.15, 2.0)}
				]
			}
		]
	}

# ------------------------------------------------------------------------------
# S2 — GARIS SEKATAN (Serbuan Terbuka | Subuh Berkabus)
# ------------------------------------------------------------------------------
static func _build_s2() -> Dictionary:
	return {
		"id": "z01_s2",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "story",
		"slot": 2,
		"title_key": "z1_s2_title",
		"brief_key": "z1_s2_brief",
		"tag_key": "tag_assault",
		"weather": "fog_dawn",
		"spawn_pos": Vector3(-4.2, 0.15, 19.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 180,
		"bonus_xp": 110,
		"objectives": [
			{"id": "obj_s2_c4", "kind": "sabotage", "pos": Vector3(0.0, 0.0, -14.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_s2_extract", "kind": "extract", "pos": Vector3(0.0, 0.15, -24.5), "radius": 3.8, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-2.8, 0.0, 1.5), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(4.5, 0.0, -1.5), "waypoints": [], "alert": true},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -10.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-6.2, 0.0, -15.5), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z1_s2_obj1",
				"required_kills": 4,
				"radio_sender": "HQ",
				"radio_key": "z1_s2_r1",
				"radio_dur": 4.8
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z1_s2_obj2",
				"target_obj_id": "obj_s2_c4",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z1_s2_r2",
				"radio_dur": 4.6,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 2.5)},
					{"kind": "activate_obj", "obj_id": "obj_s2_c4"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "rusher", "pos": Vector3(-8.5, 0.0, -20.0), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(-22.0, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "extract",
				"label_key": "z1_s2_obj3",
				"target_obj_id": "obj_s2_extract",
				"radio_sender": "HQ",
				"radio_key": "z1_s2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_s2_extract"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -13.0)}
				]
			}
		]
	}

# ------------------------------------------------------------------------------
# S3 — LAMPU PADAM (Operasi & Kejutan + Tebusan | Senja -> Blackout Merah)
# ------------------------------------------------------------------------------
static func _build_s3() -> Dictionary:
	return {
		"id": "z01_s3",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "story",
		"slot": 3,
		"title_key": "z1_s3_title",
		"brief_key": "z1_s3_brief",
		"tag_key": "tag_twist_op",
		"weather": "dusk",
		"spawn_pos": Vector3(12.5, 0.15, 17.5),
		"spawn_yaw": 0.921,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 240,
		"bonus_xp": 140,
		"objectives": [
			{"id": "obj_s3_hostage", "kind": "hostage", "pos": Vector3(-3.2, 0.1, -37.5), "radius": 3.8, "duration": 2.0},
			{"id": "obj_s3_extract", "kind": "extract", "pos": Vector3(0.0, 0.28, 29.0), "radius": 4.2, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-4.5, 0.0, -21.0), "waypoints": [Vector3(-6.0, 0.0, -21.0), Vector3(3.0, 0.0, -21.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.0, 0.0, -33.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(-5.0, 0.0, -34.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "rescue_hostage",
				"label_key": "z1_s3_obj1",
				"target_obj_id": "obj_s3_hostage",
				"radio_sender": "HQ",
				"radio_key": "z1_s3_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_s3_hostage"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z1_s3_obj2",
				"target_obj_id": "obj_s3_extract",
				"radio_sender": "HQ",
				"radio_key": "z1_s3_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "weather_shift", "weather_id": "emergency_red", "shake": 0.55},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -31.0)},
					{"kind": "activate_obj", "obj_id": "obj_s3_extract"},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.0, -18.5), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(6.2, 0.0, -8.5), "waypoints": [], "alert": true},
						{"role": "sniper", "pos": Vector3(22.0, 4.2, -24.0), "waypoints": [], "alert": true}
					]}
				]
			}
		]
	}

# ------------------------------------------------------------------------------
# S4 — PEMILIK JETI (Klimaks Zon / Bos Kapten Razi | Ribut Senja)
# ------------------------------------------------------------------------------
static func _build_s4() -> Dictionary:
	return {
		"id": "z01_s4",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "story",
		"slot": 4,
		"title_key": "z1_s4_title",
		"brief_key": "z1_s4_brief",
		"tag_key": "tag_boss_zone",
		"weather": "storm_dusk",
		"spawn_pos": Vector3(0.0, 0.15, 20.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": true, "gate_b": false},
		"bonus_credits": 420,
		"bonus_xp": 260,
		"unlocks_zone": 2,
		"objectives": [
			{"id": "obj_s4_jammer", "kind": "sabotage", "pos": Vector3(4.2, 0.0, -21.0), "radius": 3.8, "duration": 2.4},
			{"id": "obj_s4_hold", "kind": "hold_zone", "pos": Vector3(0.0, 0.28, 28.5), "radius": 5.5, "duration": 20.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-5.0, 0.0, -5.0), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(5.8, 0.0, -14.5), "waypoints": [], "alert": true},
			{"role": "sniper", "pos": Vector3(-22.0, 4.2, -24.0), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z1_s4_obj1",
				"target_obj_id": "obj_s4_jammer",
				"radio_sender": "HQ",
				"radio_key": "z1_s4_r1",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_s4_jammer"}
				]
			},
			{
				"kind": "eliminate_vip",
				"label_key": "z1_s4_obj2",
				"radio_sender": "KOMANDER RAZI",
				"radio_key": "z1_s4_r2",
				"radio_dur": 5.2,
				"on_enter_twist": [
					{"kind": "open_gate", "gate_id": "gate_b"},
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -18.5)},
					{"kind": "spawn_wave", "enemies": [
						{"role": "heavy", "pos": Vector3(0.0, 0.10, -35.5), "waypoints": [], "alert": true, "vip": true},
						{"role": "radio_op", "pos": Vector3(-6.2, 0.10, -35.0), "waypoints": [], "alert": true},
						{"role": "rusher", "pos": Vector3(5.5, 0.10, -33.0), "waypoints": [], "alert": true}
					]}
				]
			},
			{
				"kind": "defend_wave",
				"label_key": "z1_s4_obj3",
				"duration": 22.0,
				"radio_sender": "HQ",
				"radio_key": "z1_s4_r3",
				"radio_dur": 5.0,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, 22.0)},
					{"kind": "activate_obj", "obj_id": "obj_s4_hold"},
					{"kind": "start_hold_waves", "interval": 7.0, "spawns": [
						{"role": "rusher", "pos": Vector3(-5.0, 0.0, 12.0)},
						{"role": "guard", "pos": Vector3(5.0, 0.0, 11.5)}
					]}
				]
			}
		]
	}

# ------------------------------------------------------------------------------
# C1 — MATA MENARA (Kontrak A — Sniper Overwatch | Pagi Berkabus)
# ------------------------------------------------------------------------------
static func _build_c1() -> Dictionary:
	return {
		"id": "z01_c1",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "contract",
		"slot": 5,
		"title_key": "z1_c1_title",
		"brief_key": "z1_c1_brief",
		"tag_key": "tag_overwatch",
		"weather": "morning_fog",
		"spawn_pos": Vector3(22.0, 4.35, -24.0),
		"spawn_yaw": 2.257,
		"gates": {"gate_a": true, "gate_b": false},
		"ammo_boost": 1.6,
		"bonus_credits": 320,
		"bonus_xp": 160,
		"objectives": [],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(-2.5, 0.0, -5.0), "waypoints": [Vector3(-4.0, 0.0, -5.0), Vector3(1.5, 0.0, -5.0)], "alert": false},
			{"role": "guard", "pos": Vector3(5.2, 0.0, -10.5), "waypoints": [], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.0, -13.5), "waypoints": [], "alert": false},
			{"role": "guard", "pos": Vector3(-6.2, 0.0, -16.5), "waypoints": [], "alert": false},
			{"role": "sniper", "pos": Vector3(-22.0, 4.2, -24.0), "waypoints": [], "alert": false},
			{"role": "heavy", "pos": Vector3(2.8, 0.0, -21.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sniper_overwatch",
				"label_key": "z1_c1_obj1",
				"required_kills": 6,
				"radio_sender": "HQ",
				"radio_key": "z1_c1_r1",
				"radio_dur": 5.2
			}
		]
	}

# ------------------------------------------------------------------------------
# C2 — OPERASI SENYAP (Kontrak B — Sabotaj Senyap | Malam Cerah)
# ------------------------------------------------------------------------------
static func _build_c2() -> Dictionary:
	return {
		"id": "z01_c2",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "contract",
		"slot": 6,
		"title_key": "z1_c2_title",
		"brief_key": "z1_c2_brief",
		"tag_key": "tag_stealth_rec",
		"weather": "night_clear",
		"spawn_pos": Vector3(-18.0, 0.15, 22.0),
		"spawn_yaw": -0.91,
		"gates": {"gate_a": true, "gate_b": true},
		"bonus_credits": 280,
		"stealth_bonus_extra": 350,
		"bonus_xp": 170,
		"objectives": [
			{"id": "obj_c2_west", "kind": "sabotage", "pos": Vector3(-7.0, 0.0, -7.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_c2_north", "kind": "sabotage", "pos": Vector3(4.5, 0.1, -36.5), "radius": 3.8, "duration": 2.4},
			{"id": "obj_c2_extract", "kind": "extract", "pos": Vector3(0.0, 0.28, 29.0), "radius": 4.0, "duration": 1.0}
		],
		"initial_enemies": [
			{"role": "guard", "pos": Vector3(4.0, 0.0, 14.5), "waypoints": [Vector3(4.0, 0.0, 18.0), Vector3(4.0, 0.0, 12.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-3.0, 0.0, -8.5), "waypoints": [Vector3(-3.0, 0.0, -4.0), Vector3(-3.0, 0.0, -14.0)], "alert": false},
			{"role": "radio_op", "pos": Vector3(0.0, 0.1, -33.0), "waypoints": [Vector3(-4.0, 0.1, -33.0), Vector3(4.0, 0.1, -33.0)], "alert": false},
			{"role": "guard", "pos": Vector3(-5.0, 0.1, -39.0), "waypoints": [], "alert": false}
		],
		"steps": [
			{
				"kind": "sabotage_c4",
				"label_key": "z1_c2_obj1",
				"target_obj_id": "obj_c2_west",
				"radio_sender": "HQ",
				"radio_key": "z1_c2_r1",
				"radio_dur": 5.0,
				"on_enter_twist": [{"kind": "activate_obj", "obj_id": "obj_c2_west"}]
			},
			{
				"kind": "sabotage_c4",
				"label_key": "z1_c2_obj2",
				"target_obj_id": "obj_c2_north",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z1_c2_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(-6.0, 0.15, -3.5)},
					{"kind": "activate_obj", "obj_id": "obj_c2_north"}
				]
			},
			{
				"kind": "extract",
				"label_key": "z1_c2_obj3",
				"target_obj_id": "obj_c2_extract",
				"radio_sender": "HQ",
				"radio_key": "z1_c2_r3",
				"radio_dur": 4.2,
				"on_enter_twist": [
					{"kind": "save_cp", "pos": Vector3(0.0, 0.15, -24.0)},
					{"kind": "activate_obj", "obj_id": "obj_c2_extract"}
				]
			}
		]
	}

# ------------------------------------------------------------------------------
# C3 — SERBUAN GUDANG (Kontrak C — Serbuan CQB & Blueprint | Bunker Gelap)
# ------------------------------------------------------------------------------
static func _build_c3() -> Dictionary:
	return {
		"id": "z01_c3",
		"zone_id": 1,
		"biome": "coastal_pier",
		"type": "contract",
		"slot": 7,
		"title_key": "z1_c3_title",
		"brief_key": "z1_c3_brief",
		"tag_key": "tag_cqb_blueprint",
		"weather": "interior_dark",
		"spawn_pos": Vector3(0.0, 0.15, -23.5),
		"spawn_yaw": 0.0,
		"gates": {"gate_a": false, "gate_b": true},
		"armor_boost": 30.0,
		"bonus_credits": 460,
		"bonus_xp": 210,
		"objectives": [
			{"id": "obj_c3_bp", "kind": "intel", "pos": Vector3(0.0, 0.1, -40.5), "radius": 3.8, "duration": 2.2}
		],
		"initial_enemies": [
			{"role": "rusher", "pos": Vector3(-4.8, 0.1, -32.0), "waypoints": [], "alert": true},
			{"role": "rusher", "pos": Vector3(4.8, 0.1, -32.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(-5.8, 0.1, -37.5), "waypoints": [], "alert": true},
			{"role": "guard", "pos": Vector3(5.8, 0.1, -37.5), "waypoints": [], "alert": true},
			{"role": "heavy", "pos": Vector3(0.0, 0.1, -38.8), "waypoints": [], "alert": true}
		],
		"steps": [
			{
				"kind": "eliminate_all",
				"label_key": "z1_c3_obj1",
				"required_kills": 5,
				"radio_sender": "HQ",
				"radio_key": "z1_c3_r1",
				"radio_dur": 5.0
			},
			{
				"kind": "hack_intel",
				"label_key": "z1_c3_obj2",
				"target_obj_id": "obj_c3_bp",
				"radio_sender": "UNIT ALPHA",
				"radio_key": "z1_c3_r2",
				"radio_dur": 4.4,
				"on_enter_twist": [
					{"kind": "activate_obj", "obj_id": "obj_c3_bp"}
				]
			}
		]
	}
