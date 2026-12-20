extends Node

# Autoload Pangkalan Data Kempen — Operasi Daulat (Fasa 6A)
# Struktur: 10 Zon Utama x 7 Misi Handcrafted = 70 Misi (4 Cerita Wajib + 3 Kontrak Unik / Zon)
# Fasa 8B (FINAL): LENGKAP 10 Zon x 7 Misi = 70 misi handcrafted aktif penuh!

const ZONES: Array[Dictionary] = [
	{"id": 1, "act": 1, "biome": "coastal_pier", "name_ms": "Pesisir & Jeti", "name_en": "Coastal Pier", "weather": ["night_rain", "fog_dawn"], "phase": "6A"},
	{"id": 2, "act": 1, "biome": "border_village", "name_ms": "Kampung Sempadan", "name_en": "Border Village", "weather": ["morning_fog", "dusk"], "phase": "6B"},
	{"id": 3, "act": 1, "biome": "logistics_bridge", "name_ms": "Jambatan Logistik", "name_en": "Logistics Bridge", "weather": ["overcast", "noon_clear"], "phase": "6B"},
	{"id": 4, "act": 2, "biome": "highland_jungle", "name_ms": "Hutan Bukitan", "name_en": "Highland Jungle", "weather": ["morning_fog", "heavy_rain"], "phase": "7A"},
	{"id": 5, "act": 2, "biome": "relay_station", "name_ms": "Stesen Pemancar", "name_en": "Relay Station", "weather": ["dusk", "night_clear"], "phase": "7A"},
	{"id": 6, "act": 2, "biome": "power_plant", "name_ms": "Loji Kuasa", "name_en": "Power Plant", "weather": ["noon_clear", "overcast"], "phase": "7B"},
	{"id": 7, "act": 2, "biome": "hostage_compound", "name_ms": "Kem Tebusan", "name_en": "Hostage Compound", "weather": ["night_clear", "fog_dawn"], "phase": "7B"},
	{"id": 8, "act": 3, "biome": "concrete_citadel", "name_ms": "Kubu Konkrit", "name_en": "Concrete Citadel", "weather": ["dawn_clear", "overcast"], "phase": "8A"},
	{"id": 9, "act": 3, "biome": "bunker_tunnels", "name_ms": "Terowong Bunker", "name_en": "Bunker Tunnels", "weather": ["interior_dark", "emergency_red"], "phase": "8A"},
	{"id": 10, "act": 3, "biome": "satellite_spire", "name_ms": "Menara Satelit", "name_en": "Satellite Spire", "weather": ["storm_dusk"], "final_boss": "Komander Daris", "phase": "8B"}
]

const STORY_TEMPLATES: Array[Dictionary] = [
	{"slot": 1, "role": "infiltration", "label_ms": "Penyusupan", "label_en": "Infiltration"},
	{"slot": 2, "role": "assault", "label_ms": "Serbuan Terbuka", "label_en": "Open Assault"},
	{"slot": 3, "role": "twist_op", "label_ms": "Operasi & Kejutan", "label_en": "Tactical Twist Op"},
	{"slot": 4, "role": "zone_climax", "label_ms": "Klimaks Zon", "label_en": "Zone Climax"}
]

const CONTRACT_TEMPLATES: Array[Dictionary] = [
	{"slot": 5, "role": "overwatch", "label_ms": "Kontrak A — Sniper Overwatch", "label_en": "Contract A — Sniper Overwatch"},
	{"slot": 6, "role": "stealth_sabotage", "label_ms": "Kontrak B — Sabotaj Senyap", "label_en": "Contract B — Stealth Sabotage"},
	{"slot": 7, "role": "cqb_blueprint", "label_ms": "Kontrak C — Serbuan CQB", "label_en": "Contract C — CQB Breach"}
]

var _mission_slots: Array[Dictionary] = []
var _mission_payloads: Dictionary = {}
var selected_mission_id: String = "z01_s1"
var selected_zone_id: int = 1

func _ready() -> void:
	_load_implemented_zones()
	_build_schema_slots()

func _load_implemented_zones() -> void:
	_mission_payloads.clear()
	var zone_scripts: Array[String] = [
		"res://scripts/campaign/Zone01Data.gd",
		"res://scripts/campaign/Zone02Data.gd",
		"res://scripts/campaign/Zone03Data.gd",
		"res://scripts/campaign/Zone04Data.gd",
		"res://scripts/campaign/Zone05Data.gd",
		"res://scripts/campaign/Zone06Data.gd",
		"res://scripts/campaign/Zone07Data.gd",
		"res://scripts/campaign/Zone08Data.gd",
		"res://scripts/campaign/Zone09Data.gd",
		"res://scripts/campaign/Zone10Data.gd"
	]
	for spath: String in zone_scripts:
		if ResourceLoader.exists(spath):
			var z_script: GDScript = load(spath) as GDScript
			if z_script != null:
				var z_map: Dictionary = z_script.call("get_missions") as Dictionary
				for mk: Variant in z_map.keys():
					_mission_payloads[str(mk)] = z_map[mk]

func _build_schema_slots() -> void:
	_mission_slots.clear()
	for z: Dictionary in ZONES:
		var zone_id: int = int(z.get("id", 0))
		var act_num: int = int(z.get("act", 1))
		for st: Dictionary in STORY_TEMPLATES:
			var slot_num: int = int(st.get("slot", 1))
			var mid: String = "z%02d_s%d" % [zone_id, slot_num]
			var entry: Dictionary = {
				"id": mid,
				"zone_id": zone_id,
				"act": act_num,
				"type": "story",
				"slot": slot_num,
				"role": str(st.get("role", "")),
				"label_ms": str(st.get("label_ms", "")),
				"label_en": str(st.get("label_en", "")),
				"implemented": _mission_payloads.has(mid),
				"phase": str(z.get("phase", "6B"))
			}
			if _mission_payloads.has(mid):
				var pl: Dictionary = _mission_payloads[mid] as Dictionary
				entry["title_key"] = str(pl.get("title_key", ""))
				entry["brief_key"] = str(pl.get("brief_key", ""))
				entry["weather"] = str(pl.get("weather", "morning_fog"))
				entry["tag_key"] = str(pl.get("tag_key", ""))
				entry["bonus_credits"] = int(pl.get("bonus_credits", 0))
			_mission_slots.append(entry)
		for ct: Dictionary in CONTRACT_TEMPLATES:
			var slot_num: int = int(ct.get("slot", 5))
			var cmid: String = "z%02d_c%d" % [zone_id, slot_num - 4]
			var centry: Dictionary = {
				"id": cmid,
				"zone_id": zone_id,
				"act": act_num,
				"type": "contract",
				"slot": slot_num,
				"role": str(ct.get("role", "")),
				"label_ms": str(ct.get("label_ms", "")),
				"label_en": str(ct.get("label_en", "")),
				"implemented": _mission_payloads.has(cmid),
				"phase": str(z.get("phase", "6B"))
			}
			if _mission_payloads.has(cmid):
				var cpl: Dictionary = _mission_payloads[cmid] as Dictionary
				centry["title_key"] = str(cpl.get("title_key", ""))
				centry["brief_key"] = str(cpl.get("brief_key", ""))
				centry["weather"] = str(cpl.get("weather", "morning_fog"))
				centry["tag_key"] = str(cpl.get("tag_key", ""))
				centry["bonus_credits"] = int(cpl.get("bonus_credits", 0))
			_mission_slots.append(centry)

func get_zones() -> Array[Dictionary]:
	return ZONES

func get_zone_by_id(zone_id: int) -> Dictionary:
	for z: Dictionary in ZONES:
		if int(z.get("id", -1)) == zone_id:
			return z
	return {}

func is_zone_implemented(zone_id: int) -> bool:
	for m: Dictionary in _mission_slots:
		if int(m.get("zone_id", -1)) == zone_id and bool(m.get("implemented", false)):
			return true
	return false

func get_missions_for_zone(zone_id: int) -> Array[Dictionary]:
	var out_list: Array[Dictionary] = []
	for m: Dictionary in _mission_slots:
		if int(m.get("zone_id", -1)) == zone_id:
			out_list.append(m)
	return out_list

func get_mission_by_id(mission_id: String) -> Dictionary:
	for m: Dictionary in _mission_slots:
		if str(m.get("id", "")) == mission_id:
			return m
	return {}

func get_mission_payload(mission_id: String) -> Dictionary:
	if _mission_payloads.has(mission_id):
		return (_mission_payloads[mission_id] as Dictionary).duplicate(true)
	return {}

func is_mission_unlocked(mission_id: String) -> bool:
	var meta: Dictionary = get_mission_by_id(mission_id)
	if meta.is_empty() or not bool(meta.get("implemented", false)):
		return false
	var zone_id: int = int(meta.get("zone_id", 1))
	if zone_id > SaveManager.get_highest_unlocked_zone():
		return false
	var m_type: String = str(meta.get("type", "story"))
	var slot_num: int = int(meta.get("slot", 1))
	if m_type == "story":
		if slot_num == 1:
			return true
		var prev_id: String = "z%02d_s%d" % [zone_id, slot_num - 1]
		return SaveManager.is_mission_completed(prev_id)
	# Kontrak A-C terbuka selepas Misi Cerita 1 zon berkenaan selesai
	var s1_id: String = "z%02d_s1" % zone_id
	return SaveManager.is_mission_completed(s1_id)

func get_next_playable_mission_id(current_id: String) -> String:
	var meta: Dictionary = get_mission_by_id(current_id)
	if meta.is_empty():
		return ""
	var zone_id: int = int(meta.get("zone_id", 1))
	var zone_list: Array[Dictionary] = get_missions_for_zone(zone_id)
	var found: bool = false
	for m: Dictionary in zone_list:
		var mid: String = str(m.get("id", ""))
		if found:
			if bool(m.get("implemented", false)) and is_mission_unlocked(mid):
				return mid
		elif mid == current_id:
			found = true
	# Semak misi pertama zon seterusnya jika sudah sedia & terbuka
	var next_z_id: String = "z%02d_s1" % (zone_id + 1)
	if _mission_payloads.has(next_z_id) and is_mission_unlocked(next_z_id):
		return next_z_id
	return ""

func get_mission_counts() -> Dictionary:
	var story_n: int = 0
	var contract_n: int = 0
	var built_n: int = 0
	for m: Dictionary in _mission_slots:
		if str(m.get("type", "")) == "story":
			story_n += 1
		else:
			contract_n += 1
		if bool(m.get("implemented", false)):
			built_n += 1
	return {
		"zones": ZONES.size(),
		"story": story_n,
		"contract": contract_n,
		"total": _mission_slots.size(),
		"implemented": built_n
	}
