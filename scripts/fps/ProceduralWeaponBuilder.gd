extends RefCounted

# Pembina Model Senjata & Alat Taktikal Low-Poly Berdetil — Operasi Daulat (Fasa 3B)
# Membina kesemua 6 senjata (WeaponDatabase) + 4 slot aksesori + 3 model alat balingan
# (frag grenade, smoke, flashbang) menggunakan mesh primitif berlapis dan cache material
# supaya ringan di GPU telefon Android (GL Compatibility).

const OPTIC_ORDER: Array[String] = ["iron", "red_dot", "holo", "scope_4x"]
const MUZZLE_ORDER: Array[String] = ["none", "suppressor", "compensator"]
const UNDERBARREL_ORDER: Array[String] = ["none", "vertical_grip", "angled_grip", "laser"]
const MAGAZINE_ORDER: Array[String] = ["standard", "extended"]

var _mat_cache: Dictionary = {}

func get_allowed_attachments(category: String, slot_name: String) -> Array[String]:
	if slot_name == "optic":
		if category == "sidearm":
			return ["iron", "red_dot"]
		if category == "shotgun":
			return ["iron", "red_dot", "holo"]
		return ["iron", "red_dot", "holo", "scope_4x"]
	elif slot_name == "muzzle":
		if category == "shotgun":
			return ["none", "suppressor", "compensator"]
		return ["none", "suppressor", "compensator"]
	elif slot_name == "underbarrel":
		if category == "sidearm":
			return ["none", "laser"]
		return ["none", "vertical_grip", "angled_grip", "laser"]
	elif slot_name == "magazine":
		return ["standard", "extended"]
	return []

func sanitize_attachments(category: String, raw_att: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"optic": "iron",
		"muzzle": "none",
		"underbarrel": "none",
		"magazine": "standard"
	}
	for slot_name: String in ["optic", "muzzle", "underbarrel", "magazine"]:
		var allowed: Array[String] = get_allowed_attachments(category, slot_name)
		var wanted: String = str(raw_att.get(slot_name, out[slot_name]))
		if allowed.has(wanted):
			out[slot_name] = wanted
	return out

func get_attachment_modifiers(attachments: Dictionary) -> Dictionary:
	var optic_id: String = str(attachments.get("optic", "iron"))
	var muzzle_id: String = str(attachments.get("muzzle", "none"))
	var under_id: String = str(attachments.get("underbarrel", "none"))
	var mag_id: String = str(attachments.get("magazine", "standard"))

	var recoil_mult: float = 1.0
	var mag_mult: float = 1.0
	var reload_mult: float = 1.0
	var spread_mult: float = 1.0
	var damage_mult: float = 1.0
	var flash_mult: float = 1.0
	var has_suppressor: bool = false
	var has_laser: bool = false
	var zoom_mult: float = 1.0

	if optic_id == "red_dot":
		zoom_mult = 0.90
		spread_mult *= 0.92
	elif optic_id == "holo":
		zoom_mult = 0.84
		spread_mult *= 0.88
	elif optic_id == "scope_4x":
		zoom_mult = 0.42
		spread_mult *= 0.72

	if muzzle_id == "suppressor":
		has_suppressor = true
		recoil_mult *= 0.86
		damage_mult *= 0.95
		flash_mult = 0.25
	elif muzzle_id == "compensator":
		recoil_mult *= 0.74
		flash_mult = 1.15

	if under_id == "vertical_grip":
		recoil_mult *= 0.80
		spread_mult *= 0.90
	elif under_id == "angled_grip":
		recoil_mult *= 0.88
		reload_mult *= 0.94
		spread_mult *= 0.86
	elif under_id == "laser":
		has_laser = true
		spread_mult *= 0.76

	if mag_id == "extended":
		mag_mult = 1.35
		reload_mult *= 1.12

	return {
		"optic_id": optic_id,
		"recoil_mult": recoil_mult,
		"mag_mult": mag_mult,
		"reload_mult": reload_mult,
		"spread_mult": spread_mult,
		"damage_mult": damage_mult,
		"flash_mult": flash_mult,
		"has_suppressor": has_suppressor,
		"has_laser": has_laser,
		"zoom_mult": zoom_mult
	}

func build_weapon(weapon_id: String, raw_attachments: Dictionary = {}, include_hands: bool = true) -> Dictionary:
	var def: Dictionary = WeaponDatabase.get_weapon_by_id(weapon_id)
	var cat: String = str(def.get("category", "assault_rifle"))
	var att: Dictionary = sanitize_attachments(cat, raw_attachments)

	var root: Node3D = Node3D.new()
	root.name = "Weapon_%s" % weapon_id

	var build_info: Dictionary = {}
	if weapon_id == "pistol_m9":
		build_info = _build_pistol_m9(root, att)
	elif weapon_id == "smg_cqb":
		build_info = _build_smg_cqb(root, att)
	elif weapon_id == "shotgun_breach":
		build_info = _build_shotgun_breach(root, att)
	elif weapon_id == "dmr_marksman":
		build_info = _build_dmr_marksman(root, att)
	elif weapon_id == "br_heavy":
		build_info = _build_br_heavy(root, att)
	else:
		build_info = _build_ar_daulat(root, att)

	if include_hands:
		_attach_tactical_hands(root, build_info.get("grip_pos", Vector3(0.0, -0.09, 0.11)), build_info.get("support_pos", Vector3(-0.02, -0.05, -0.22)), cat == "sidearm")

	var optic_id: String = str(att["optic"])
	var mods: Dictionary = get_attachment_modifiers(att)
	var ads_pos: Vector3 = build_info.get("ads_offset", Vector3(0.0, -0.105, -0.34)) as Vector3
	# Laras ketinggian ADS mengikut tinggi optik yang dipasang
	if optic_id == "red_dot":
		ads_pos.y -= 0.032
	elif optic_id == "holo":
		ads_pos.y -= 0.044
	elif optic_id == "scope_4x":
		ads_pos.y -= 0.052
		ads_pos.z += 0.04

	return {
		"root": root,
		"weapon_id": weapon_id,
		"category": cat,
		"attachments": att,
		"muzzle_offset": build_info.get("muzzle_offset", Vector3(0.0, 0.02, -0.60)),
		"ads_offset": ads_pos,
		"hip_offset": build_info.get("hip_offset", Vector3(0.26, -0.24, -0.44)),
		"slide_node": build_info.get("slide_node", null),
		"mag_node": build_info.get("mag_node", null),
		"laser_origin": build_info.get("laser_origin", Vector3(0.03, 0.0, -0.30)),
		"has_suppressor": bool(mods["has_suppressor"]),
		"has_laser": bool(mods["has_laser"]),
		"optic_id": optic_id,
		"zoom_mult": float(mods["zoom_mult"])
	}

# ==============================================================================
# 1. PISTOL TAKTIKAL — M9-X Tactical
# ==============================================================================
func _build_pistol_m9(root: Node3D, att: Dictionary) -> Dictionary:
	var m_gunmetal: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_frame: Material = _mat("poly_dark", Color(0.18, 0.20, 0.20, 1.0), 0.72, 0.12)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)
	var m_barrel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_tritium: Material = _mat_unshaded("tritium_green", Color(0.28, 0.98, 0.56, 1.0))

	# Frame bawah & rail aksesori
	_box(root, Vector3(0.046, 0.036, 0.215), Vector3(0.0, -0.008, -0.055), m_frame)
	_box(root, Vector3(0.032, 0.012, 0.088), Vector3(0.0, -0.030, -0.108), m_gunmetal)
	# Trigger guard + picu
	_box(root, Vector3(0.016, 0.008, 0.072), Vector3(0.0, -0.068, -0.020), m_frame)
	_box(root, Vector3(0.016, 0.042, 0.010), Vector3(0.0, -0.048, -0.052), m_frame)
	_box(root, Vector3(0.010, 0.028, 0.012), Vector3(0.0, -0.045, -0.012), m_gunmetal, Vector3(0.25, 0.0, 0.0))

	# Grip condong & panel bertekstur
	var grip: MeshInstance3D = _box(root, Vector3(0.044, 0.132, 0.064), Vector3(0.0, -0.082, 0.038), m_frame, Vector3(-0.26, 0.0, 0.0))
	_box(grip, Vector3(0.048, 0.095, 0.044), Vector3(0.0, -0.006, 0.0), m_grip)

	# Magazin dalam grip
	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	var is_ext: bool = (str(att["magazine"]) == "extended")
	_box(mag_node, Vector3(0.034, 0.020, 0.056), Vector3(0.0, -0.148, 0.056), m_gunmetal, Vector3(-0.26, 0.0, 0.0))
	if is_ext:
		_box(mag_node, Vector3(0.032, 0.072, 0.046), Vector3(0.0, -0.184, 0.065), m_gunmetal, Vector3(-0.26, 0.0, 0.0))
		_box(mag_node, Vector3(0.038, 0.014, 0.052), Vector3(0.0, -0.220, 0.074), _mat("brass_accent", Color(0.76, 0.58, 0.24, 1.0), 0.35, 0.78), Vector3(-0.26, 0.0, 0.0))

	# Slide bergerak (blowback recoil)
	var slide: Node3D = Node3D.new()
	slide.name = "SlideNode"
	root.add_child(slide)
	_box(slide, Vector3(0.048, 0.044, 0.238), Vector3(0.0, 0.032, -0.042), m_gunmetal)
	_box(slide, Vector3(0.040, 0.010, 0.228), Vector3(0.0, 0.056, -0.042), m_gunmetal)
	# Ejection port
	_box(slide, Vector3(0.012, 0.022, 0.052), Vector3(0.022, 0.036, -0.048), m_barrel)
	# Serrations belakang slide
	for k: int in range(4):
		_box(slide, Vector3(0.052, 0.032, 0.006), Vector3(0.0, 0.032, 0.022 + float(k) * 0.013), m_frame)
	# Iron sights tritium
	_box(slide, Vector3(0.010, 0.016, 0.014), Vector3(0.0, 0.066, -0.146), m_gunmetal)
	_box(slide, Vector3(0.006, 0.006, 0.004), Vector3(0.0, 0.069, -0.140), m_tritium)
	_box(slide, Vector3(0.012, 0.016, 0.012), Vector3(-0.014, 0.066, 0.062), m_gunmetal)
	_box(slide, Vector3(0.012, 0.016, 0.012), Vector3(0.014, 0.066, 0.062), m_gunmetal)
	_box(slide, Vector3(0.005, 0.005, 0.004), Vector3(-0.014, 0.069, 0.069), m_tritium)
	_box(slide, Vector3(0.005, 0.005, 0.004), Vector3(0.014, 0.069, 0.069), m_tritium)
	# Hammer
	_box(root, Vector3(0.014, 0.032, 0.022), Vector3(0.0, 0.022, 0.088), m_barrel, Vector3(0.55, 0.0, 0.0))

	# Laras & hujung benang
	_cyl(root, 0.012, 0.012, 0.055, Vector3(0.0, 0.030, -0.175), m_barrel, Vector3(PI * 0.5, 0.0, 0.0), 10)
	var muzzle_z: float = -0.205

	# Aksesori Pistol
	if str(att["optic"]) == "red_dot":
		_attach_optic(slide, "red_dot", Vector3(0.0, 0.061, 0.015), true)
	var m_res: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.030, muzzle_z), 0.80)
	muzzle_z = m_res
	var laser_pos: Vector3 = Vector3(0.0, -0.044, -0.130)
	if str(att["underbarrel"]) == "laser":
		_attach_underbarrel(root, "laser", Vector3(0.0, -0.044, -0.105), true)

	return {
		"muzzle_offset": Vector3(0.0, 0.030, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.069, -0.28),
		"hip_offset": Vector3(0.24, -0.22, -0.39),
		"slide_node": slide,
		"mag_node": mag_node,
		"laser_origin": laser_pos,
		"grip_pos": Vector3(0.0, -0.092, 0.048),
		"support_pos": Vector3(-0.045, -0.088, 0.020)
	}

# ==============================================================================
# 2. ASSAULT RIFLE — AR-16 Daulat
# ==============================================================================
func _build_ar_daulat(root: Node3D, att: Dictionary) -> Dictionary:
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_od: Material = _mat("olive_tactical", Color(0.22, 0.27, 0.21, 1.0), 0.68, 0.18)
	var m_tan: Material = _mat("fde_accent", Color(0.48, 0.41, 0.30, 1.0), 0.74, 0.10)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_gold: Material = _mat("brass_accent", Color(0.76, 0.58, 0.24, 1.0), 0.35, 0.78)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)

	# Upper & Lower Receiver
	_box(root, Vector3(0.068, 0.056, 0.295), Vector3(0.0, 0.028, -0.015), m_dark)
	_box(root, Vector3(0.062, 0.054, 0.240), Vector3(0.0, -0.020, 0.005), m_od)
	# Magwell flaring
	_box(root, Vector3(0.066, 0.058, 0.095), Vector3(0.0, -0.032, -0.105), m_od)
	# Dust cover & forward assist
	_box(root, Vector3(0.010, 0.028, 0.092), Vector3(0.036, 0.026, -0.025), m_steel)
	_cyl(root, 0.011, 0.011, 0.038, Vector3(0.040, 0.024, 0.088), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 8)
	# Charging handle / bolt indicator
	var bolt: Node3D = Node3D.new()
	bolt.name = "BoltNode"
	root.add_child(bolt)
	_box(bolt, Vector3(0.010, 0.024, 0.072), Vector3(0.034, 0.028, -0.025), m_dark)
	_box(bolt, Vector3(0.058, 0.014, 0.024), Vector3(0.0, 0.058, 0.122), m_gold)

	# Top Picatinny Rail
	_box(root, Vector3(0.042, 0.014, 0.560), Vector3(0.0, 0.062, -0.140), m_dark)
	for r: int in range(10):
		_box(root, Vector3(0.046, 0.006, 0.012), Vector3(0.0, 0.071, 0.08 - float(r) * 0.046), m_steel)

	# Vented Handguard + Side Rail Strips
	_box(root, Vector3(0.064, 0.068, 0.285), Vector3(0.0, 0.018, -0.305), m_od)
	for v: int in range(4):
		var vz: float = -0.21 - float(v) * 0.062
		_box(root, Vector3(0.070, 0.018, 0.034), Vector3(0.0, 0.026, vz), m_dark)
	_box(root, Vector3(0.012, 0.026, 0.220), Vector3(-0.036, 0.014, -0.310), m_tan)
	_box(root, Vector3(0.012, 0.026, 0.220), Vector3(0.036, 0.014, -0.310), m_tan)
	_box(root, Vector3(0.036, 0.012, 0.225), Vector3(0.0, -0.022, -0.310), m_dark)

	# Gas block, barrel & A2 flash hider
	_box(root, Vector3(0.036, 0.056, 0.036), Vector3(0.0, 0.034, -0.455), m_dark)
	_cyl(root, 0.014, 0.015, 0.255, Vector3(0.0, 0.022, -0.525), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 10)
	_cyl(root, 0.020, 0.018, 0.058, Vector3(0.0, 0.022, -0.660), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)

	# Iron sights (terlipat rendah jika optik lain dipasang)
	if str(att["optic"]) == "iron":
		_box(root, Vector3(0.028, 0.036, 0.022), Vector3(0.0, 0.088, -0.455), m_dark)
		_box(root, Vector3(0.006, 0.024, 0.008), Vector3(0.0, 0.092, -0.455), m_gold)
		_box(root, Vector3(0.044, 0.030, 0.028), Vector3(0.0, 0.086, 0.082), m_dark)
		_box(root, Vector3(0.010, 0.022, 0.010), Vector3(-0.015, 0.092, 0.082), m_gold)
		_box(root, Vector3(0.010, 0.022, 0.010), Vector3(0.015, 0.092, 0.082), m_gold)

	# Pistol Grip & Trigger Guard
	_box(root, Vector3(0.042, 0.132, 0.054), Vector3(0.0, -0.092, 0.098), m_grip, Vector3(-0.28, 0.0, 0.0))
	_box(root, Vector3(0.018, 0.008, 0.088), Vector3(0.0, -0.072, 0.008), m_dark)

	# Buffer Tube & Tactical Crane Stock
	_cyl(root, 0.022, 0.022, 0.215, Vector3(0.0, 0.022, 0.232), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 10)
	_box(root, Vector3(0.056, 0.098, 0.165), Vector3(0.0, 0.008, 0.295), m_tan)
	_box(root, Vector3(0.052, 0.128, 0.028), Vector3(0.0, 0.000, 0.382), m_grip)
	_box(root, Vector3(0.064, 0.038, 0.135), Vector3(0.0, 0.046, 0.290), m_od)

	# Magazin Melengkung 30/40 peluru
	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	var is_ext: bool = (str(att["magazine"]) == "extended")
	_box(mag_node, Vector3(0.042, 0.115, 0.076), Vector3(0.0, -0.098, -0.105), m_dark, Vector3(0.14, 0.0, 0.0))
	_box(mag_node, Vector3(0.040, 0.098 if not is_ext else 0.175, 0.072), Vector3(0.0, -0.180 if not is_ext else -0.218, -0.124 if not is_ext else -0.135), m_tan if is_ext else m_dark, Vector3(0.28, 0.0, 0.0))
	_box(mag_node, Vector3(0.048, 0.016, 0.080), Vector3(0.0, -0.232 if not is_ext else -0.304, -0.138 if not is_ext else -0.158), m_gold, Vector3(0.28, 0.0, 0.0))

	# Aksesori
	_attach_optic(root, str(att["optic"]), Vector3(0.0, 0.074, 0.005), false)
	var muzzle_z: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.022, -0.688), 1.0)
	_attach_underbarrel(root, str(att["underbarrel"]), Vector3(0.0, -0.028, -0.315), false)

	return {
		"muzzle_offset": Vector3(0.0, 0.022, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.098, -0.32),
		"hip_offset": Vector3(0.27, -0.24, -0.44),
		"slide_node": bolt,
		"mag_node": mag_node,
		"laser_origin": Vector3(0.055, 0.020, -0.355),
		"grip_pos": Vector3(0.0, -0.100, 0.105),
		"support_pos": Vector3(-0.026, -0.032, -0.300)
	}

# ==============================================================================
# 3. SMG CQB — Vector CQB-9
# ==============================================================================
func _build_smg_cqb(root: Node3D, att: Dictionary) -> Dictionary:
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_slate: Material = _mat("slate_blue", Color(0.22, 0.26, 0.30, 1.0), 0.62, 0.28)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)
	var m_accent: Material = _mat("teal_trim", Color(0.22, 0.58, 0.48, 1.0), 0.48, 0.32)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)

	# Kotak receiver padat moden
	_box(root, Vector3(0.072, 0.088, 0.310), Vector3(0.0, 0.022, -0.070), m_slate)
	_box(root, Vector3(0.068, 0.095, 0.140), Vector3(0.0, -0.038, -0.195), m_dark)
	_box(root, Vector3(0.076, 0.016, 0.230), Vector3(0.0, 0.020, -0.055), m_accent)

	# Top rail panjang & iron sights
	_box(root, Vector3(0.042, 0.014, 0.370), Vector3(0.0, 0.072, -0.095), m_dark)
	if str(att["optic"]) == "iron":
		_box(root, Vector3(0.030, 0.028, 0.022), Vector3(0.0, 0.094, -0.255), m_dark)
		_box(root, Vector3(0.036, 0.028, 0.024), Vector3(0.0, 0.094, 0.068), m_dark)

	# Charging handle sisi kiri
	var bolt: Node3D = Node3D.new()
	bolt.name = "BoltNode"
	root.add_child(bolt)
	_box(bolt, Vector3(0.028, 0.018, 0.026), Vector3(-0.048, 0.032, -0.145), m_steel)

	# Laras pendek + muzzle shroud
	_cyl(root, 0.016, 0.016, 0.140, Vector3(0.0, 0.026, -0.295), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 10)
	_box(root, Vector3(0.050, 0.052, 0.075), Vector3(0.0, 0.022, -0.245), m_dark)

	# Grip & Folding Skeleton Stock
	_box(root, Vector3(0.040, 0.122, 0.050), Vector3(0.0, -0.074, 0.042), m_grip, Vector3(-0.24, 0.0, 0.0))
	_box(root, Vector3(0.022, 0.020, 0.195), Vector3(0.0, 0.046, 0.180), m_dark)
	_box(root, Vector3(0.022, 0.020, 0.190), Vector3(0.0, -0.010, 0.180), m_dark, Vector3(-0.18, 0.0, 0.0))
	_box(root, Vector3(0.042, 0.112, 0.026), Vector3(0.0, 0.012, 0.278), m_grip)

	# Magazin stick condong
	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	var is_ext: bool = (str(att["magazine"]) == "extended")
	_box(mag_node, Vector3(0.034, 0.195 if not is_ext else 0.275, 0.050), Vector3(0.0, -0.145 if not is_ext else -0.184, -0.165), m_dark, Vector3(0.18, 0.0, 0.0))
	_box(mag_node, Vector3(0.040, 0.016, 0.058), Vector3(0.0, -0.242 if not is_ext else -0.320, -0.184 if not is_ext else -0.198), m_accent, Vector3(0.18, 0.0, 0.0))

	_attach_optic(root, str(att["optic"]), Vector3(0.0, 0.080, -0.060), false)
	var muzzle_z: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.026, -0.365), 0.90)
	_attach_underbarrel(root, str(att["underbarrel"]), Vector3(0.0, -0.058, -0.235), false)

	return {
		"muzzle_offset": Vector3(0.0, 0.026, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.100, -0.30),
		"hip_offset": Vector3(0.25, -0.23, -0.40),
		"slide_node": bolt,
		"mag_node": mag_node,
		"laser_origin": Vector3(0.052, 0.020, -0.255),
		"grip_pos": Vector3(0.0, -0.085, 0.050),
		"support_pos": Vector3(-0.024, -0.062, -0.220)
	}

# ==============================================================================
# 4. SHOTGUN TAKTIKAL — Breacher SG-12
# ==============================================================================
func _build_shotgun_breach(root: Node3D, att: Dictionary) -> Dictionary:
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_poly: Material = _mat("poly_dark", Color(0.18, 0.20, 0.20, 1.0), 0.72, 0.12)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_shell_red: Material = _mat("shell_red", Color(0.76, 0.16, 0.14, 1.0), 0.48, 0.10)
	var m_brass: Material = _mat("brass_accent", Color(0.76, 0.58, 0.24, 1.0), 0.35, 0.78)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)

	# Receiver berat
	_box(root, Vector3(0.076, 0.092, 0.305), Vector3(0.0, 0.014, -0.020), m_dark)
	# Ejection port sisi kanan
	_box(root, Vector3(0.010, 0.032, 0.095), Vector3(0.038, 0.024, -0.040), m_steel)
	# Side saddle: 4 kelongsong merah-kuning!
	for s: int in range(4):
		var sz_pos: float = -0.055 + float(s) * 0.036
		_cyl(root, 0.011, 0.011, 0.058, Vector3(-0.048, 0.018, sz_pos), m_shell_red, Vector3.ZERO, 8)
		_cyl(root, 0.0115, 0.0115, 0.016, Vector3(-0.048, -0.015, sz_pos), m_brass, Vector3.ZERO, 8)

	# Top rail + sights
	_box(root, Vector3(0.042, 0.014, 0.240), Vector3(0.0, 0.066, -0.020), m_dark)
	if str(att["optic"]) == "iron":
		_box(root, Vector3(0.036, 0.026, 0.020), Vector3(0.0, 0.084, 0.072), m_dark)
		_cyl(root, 0.008, 0.008, 0.020, Vector3(0.0, 0.062, -0.605), m_brass, Vector3.ZERO, 8)

	# Laras tebal + tiub magazin bawah + heat shield
	_cyl(root, 0.022, 0.022, 0.485, Vector3(0.0, 0.030, -0.395), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 12)
	_cyl(root, 0.018, 0.018, 0.440 if str(att["magazine"]) != "extended" else 0.500, Vector3(0.0, -0.016, -0.372 if str(att["magazine"]) != "extended" else -0.402), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 10)
	# Heat shield berlubang
	_box(root, Vector3(0.056, 0.032, 0.285), Vector3(0.0, 0.046, -0.320), m_dark)
	for h: int in range(5):
		_box(root, Vector3(0.060, 0.012, 0.028), Vector3(0.0, 0.046, -0.22 - float(h) * 0.048), m_steel)

	# Pump Forend bergerak (dipakai slot slide_node supaya pump terhentak semasa tembak!)
	var pump: Node3D = Node3D.new()
	pump.name = "PumpNode"
	root.add_child(pump)
	_box(pump, Vector3(0.074, 0.068, 0.195), Vector3(0.0, -0.018, -0.340), m_poly)
	for r: int in range(5):
		_box(pump, Vector3(0.078, 0.072, 0.012), Vector3(0.0, -0.018, -0.275 - float(r) * 0.032), m_grip)

	# Stock polimer & pistol grip
	_box(root, Vector3(0.044, 0.130, 0.056), Vector3(0.0, -0.095, 0.125), m_grip, Vector3(-0.30, 0.0, 0.0))
	_box(root, Vector3(0.054, 0.096, 0.220), Vector3(0.0, -0.022, 0.245), m_poly, Vector3(-0.08, 0.0, 0.0))
	_box(root, Vector3(0.052, 0.128, 0.032), Vector3(0.0, -0.032, 0.362), m_grip)

	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	# Tambah shell extender tip pada tiub apabila extended dipilih
	if str(att["magazine"]) == "extended":
		_cyl(mag_node, 0.021, 0.021, 0.052, Vector3(0.0, -0.016, -0.640), m_brass, Vector3(PI * 0.5, 0.0, 0.0), 10)

	_attach_optic(root, str(att["optic"]), Vector3(0.0, 0.074, -0.010), false)
	var muzzle_z: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.030, -0.635), 1.25)
	_attach_underbarrel(root, str(att["underbarrel"]), Vector3(0.0, -0.054, -0.340), false)

	return {
		"muzzle_offset": Vector3(0.0, 0.030, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.094, -0.31),
		"hip_offset": Vector3(0.28, -0.25, -0.45),
		"slide_node": pump,
		"mag_node": mag_node,
		"laser_origin": Vector3(0.055, 0.018, -0.340),
		"grip_pos": Vector3(0.0, -0.102, 0.130),
		"support_pos": Vector3(-0.026, -0.052, -0.335)
	}

# ==============================================================================
# 5. DMR / SNIPER — Marksman DMR-76
# ==============================================================================
func _build_dmr_marksman(root: Node3D, att: Dictionary) -> Dictionary:
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_od: Material = _mat("olive_dmr", Color(0.20, 0.25, 0.22, 1.0), 0.65, 0.22)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_tan: Material = _mat("fde_accent", Color(0.48, 0.41, 0.30, 1.0), 0.74, 0.10)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)

	# Receiver panjang & milled
	_box(root, Vector3(0.072, 0.078, 0.360), Vector3(0.0, 0.014, -0.025), m_dark)
	_box(root, Vector3(0.046, 0.014, 0.680), Vector3(0.0, 0.060, -0.195), m_dark)

	var bolt: Node3D = Node3D.new()
	bolt.name = "BoltNode"
	root.add_child(bolt)
	_box(bolt, Vector3(0.014, 0.026, 0.088), Vector3(0.038, 0.022, -0.010), m_steel)
	_box(bolt, Vector3(0.026, 0.018, 0.018), Vector3(0.052, 0.022, 0.018), m_grip)

	# Extended M-LOK handguard
	_box(root, Vector3(0.060, 0.066, 0.375), Vector3(0.0, 0.018, -0.375), m_od)
	for s: int in range(5):
		_box(root, Vector3(0.066, 0.016, 0.036), Vector3(0.0, 0.024, -0.24 - float(s) * 0.065), m_dark)

	# Match fluted barrel panjang + brake
	_cyl(root, 0.016, 0.018, 0.340, Vector3(0.0, 0.024, -0.680), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 12)
	_box(root, Vector3(0.036, 0.032, 0.072), Vector3(0.0, 0.024, -0.870), m_dark)

	# Bipod terlipat bawah handguard
	_cyl(root, 0.010, 0.010, 0.210, Vector3(-0.028, -0.030, -0.455), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)
	_cyl(root, 0.010, 0.010, 0.210, Vector3(0.028, -0.030, -0.455), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)

	# Precision stock dengan cheek riser
	_box(root, Vector3(0.044, 0.135, 0.056), Vector3(0.0, -0.095, 0.118), m_grip, Vector3(-0.22, 0.0, 0.0))
	_box(root, Vector3(0.054, 0.098, 0.240), Vector3(0.0, -0.004, 0.265), m_od)
	_box(root, Vector3(0.058, 0.032, 0.145), Vector3(0.0, 0.056, 0.260), m_tan)
	_box(root, Vector3(0.054, 0.136, 0.032), Vector3(0.0, -0.010, 0.392), m_grip)

	# Magazin 7.62 lurus
	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	var is_ext: bool = (str(att["magazine"]) == "extended")
	_box(mag_node, Vector3(0.044, 0.155 if not is_ext else 0.235, 0.088), Vector3(0.0, -0.098 if not is_ext else -0.138, -0.105), m_dark)
	_box(mag_node, Vector3(0.050, 0.016, 0.096), Vector3(0.0, -0.178 if not is_ext else -0.258, -0.105), m_tan)

	if str(att["optic"]) == "iron":
		_box(root, Vector3(0.028, 0.032, 0.020), Vector3(0.0, 0.084, -0.525), m_dark)
		_box(root, Vector3(0.038, 0.028, 0.024), Vector3(0.0, 0.082, 0.095), m_dark)

	_attach_optic(root, str(att["optic"]), Vector3(0.0, 0.068, -0.035), false)
	var muzzle_z: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.024, -0.905), 1.15)
	_attach_underbarrel(root, str(att["underbarrel"]), Vector3(0.0, -0.028, -0.320), false)

	return {
		"muzzle_offset": Vector3(0.0, 0.024, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.096, -0.30),
		"hip_offset": Vector3(0.28, -0.25, -0.46),
		"slide_node": bolt,
		"mag_node": mag_node,
		"laser_origin": Vector3(0.056, 0.022, -0.420),
		"grip_pos": Vector3(0.0, -0.100, 0.125),
		"support_pos": Vector3(-0.026, -0.036, -0.315)
	}

# ==============================================================================
# 6. BATTLE RIFLE — Vanguard BR-308
# ==============================================================================
func _build_br_heavy(root: Node3D, att: Dictionary) -> Dictionary:
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_tan: Material = _mat("fde_accent", Color(0.48, 0.41, 0.30, 1.0), 0.74, 0.10)
	var m_bronze: Material = _mat("bronze_heavy", Color(0.38, 0.31, 0.24, 1.0), 0.56, 0.38)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)

	# Receiver besar & lasak (SCAR / BR style)
	_box(root, Vector3(0.078, 0.076, 0.480), Vector3(0.0, 0.022, -0.110), m_tan)
	_box(root, Vector3(0.072, 0.052, 0.285), Vector3(0.0, -0.026, -0.020), m_bronze)
	_box(root, Vector3(0.048, 0.014, 0.580), Vector3(0.0, 0.068, -0.110), m_dark)

	# Side charging handle
	var bolt: Node3D = Node3D.new()
	bolt.name = "BoltNode"
	root.add_child(bolt)
	_box(bolt, Vector3(0.032, 0.018, 0.028), Vector3(-0.052, 0.030, -0.195), m_dark)

	# Side rail vents
	for v: int in range(4):
		_box(root, Vector3(0.084, 0.020, 0.040), Vector3(0.0, 0.018, -0.19 - float(v) * 0.062), m_dark)

	# Barrel berat + tri-port brake
	_cyl(root, 0.018, 0.020, 0.260, Vector3(0.0, 0.020, -0.470), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 12)
	_box(root, Vector3(0.040, 0.036, 0.070), Vector3(0.0, 0.020, -0.620), m_dark)

	# Heavy clubfoot stock
	_box(root, Vector3(0.046, 0.132, 0.056), Vector3(0.0, -0.095, 0.110), m_grip, Vector3(-0.26, 0.0, 0.0))
	_box(root, Vector3(0.062, 0.112, 0.210), Vector3(0.0, -0.008, 0.235), m_tan)
	_box(root, Vector3(0.058, 0.032, 0.120), Vector3(0.0, 0.054, 0.220), m_grip)
	_box(root, Vector3(0.058, 0.136, 0.034), Vector3(0.0, -0.014, 0.348), m_grip)

	# Battle mag 24/32rd
	var mag_node: Node3D = Node3D.new()
	mag_node.name = "MagNode"
	root.add_child(mag_node)
	var is_ext: bool = (str(att["magazine"]) == "extended")
	_box(mag_node, Vector3(0.048, 0.165 if not is_ext else 0.245, 0.088), Vector3(0.0, -0.105 if not is_ext else -0.145, -0.110), m_dark, Vector3(0.08, 0.0, 0.0))
	_box(mag_node, Vector3(0.054, 0.018, 0.096), Vector3(0.0, -0.190 if not is_ext else -0.270, -0.118), m_bronze, Vector3(0.08, 0.0, 0.0))

	if str(att["optic"]) == "iron":
		_box(root, Vector3(0.032, 0.036, 0.022), Vector3(0.0, 0.092, -0.345), m_dark)
		_box(root, Vector3(0.042, 0.032, 0.026), Vector3(0.0, 0.090, 0.085), m_dark)

	_attach_optic(root, str(att["optic"]), Vector3(0.0, 0.076, -0.015), false)
	var muzzle_z: float = _attach_muzzle(root, str(att["muzzle"]), Vector3(0.0, 0.020, -0.655), 1.15)
	_attach_underbarrel(root, str(att["underbarrel"]), Vector3(0.0, -0.026, -0.285), false)

	return {
		"muzzle_offset": Vector3(0.0, 0.020, muzzle_z - 0.02),
		"ads_offset": Vector3(0.0, -0.104, -0.32),
		"hip_offset": Vector3(0.28, -0.25, -0.45),
		"slide_node": bolt,
		"mag_node": mag_node,
		"laser_origin": Vector3(0.058, 0.020, -0.325),
		"grip_pos": Vector3(0.0, -0.102, 0.115),
		"support_pos": Vector3(-0.028, -0.034, -0.280)
	}

# ==============================================================================
# MODUL AKSESORI (Optic, Muzzle, Underbarrel)
# ==============================================================================
func _attach_optic(parent: Node3D, optic_id: String, mount_pos: Vector3, is_pistol: bool) -> void:
	if optic_id == "iron":
		return
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_lens_red: Material = _mat_unshaded("lens_red", Color(0.98, 0.24, 0.22, 1.0))
	var m_lens_holo: Material = _mat_unshaded("lens_holo", Color(0.32, 0.96, 0.48, 1.0))
	var m_scope_glass: Material = _mat("scope_glass", Color(0.18, 0.42, 0.68, 0.85), 0.08, 0.92)

	var holder: Node3D = Node3D.new()
	holder.position = mount_pos
	parent.add_child(holder)

	if optic_id == "red_dot":
		var sc: float = 0.72 if is_pistol else 1.0
		_box(holder, Vector3(0.038, 0.012, 0.058) * sc, Vector3(0.0, 0.006 * sc, 0.0), m_dark)
		_box(holder, Vector3(0.007, 0.032, 0.026) * sc, Vector3(-0.017 * sc, 0.024 * sc, -0.005 * sc), m_dark)
		_box(holder, Vector3(0.007, 0.032, 0.026) * sc, Vector3(0.017 * sc, 0.024 * sc, -0.005 * sc), m_dark)
		_box(holder, Vector3(0.040, 0.007, 0.026) * sc, Vector3(0.0, 0.040 * sc, -0.005 * sc), m_dark)
		_box(holder, Vector3(0.006, 0.006, 0.004) * sc, Vector3(0.0, 0.024 * sc, -0.008 * sc), m_lens_red)
	elif optic_id == "holo":
		_box(holder, Vector3(0.046, 0.016, 0.088), Vector3(0.0, 0.008, 0.0), m_dark)
		_box(holder, Vector3(0.010, 0.044, 0.068), Vector3(-0.024, 0.034, -0.006), m_dark)
		_box(holder, Vector3(0.010, 0.044, 0.068), Vector3(0.024, 0.034, -0.006), m_dark)
		_box(holder, Vector3(0.058, 0.010, 0.068), Vector3(0.0, 0.056, -0.006), m_dark)
		_box(holder, Vector3(0.016, 0.004, 0.004), Vector3(0.0, 0.035, -0.018), m_lens_holo)
		_box(holder, Vector3(0.004, 0.016, 0.004), Vector3(0.0, 0.035, -0.018), m_lens_holo)
	elif optic_id == "scope_4x":
		# Tapak & cincin scope
		_box(holder, Vector3(0.038, 0.016, 0.145), Vector3(0.0, 0.008, 0.0), m_dark)
		_box(holder, Vector3(0.046, 0.036, 0.024), Vector3(0.0, 0.032, -0.048), m_dark)
		_box(holder, Vector3(0.046, 0.036, 0.024), Vector3(0.0, 0.032, 0.048), m_dark)
		# Tiub utama + kanta depan/belakang
		_cyl(holder, 0.020, 0.020, 0.215, Vector3(0.0, 0.052, -0.004), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(holder, 0.028, 0.022, 0.065, Vector3(0.0, 0.052, -0.115), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(holder, 0.025, 0.025, 0.042, Vector3(0.0, 0.052, 0.105), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(holder, 0.024, 0.024, 0.006, Vector3(0.0, 0.052, -0.148), m_scope_glass, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(holder, 0.020, 0.020, 0.006, Vector3(0.0, 0.052, 0.126), m_scope_glass, Vector3(PI * 0.5, 0.0, 0.0), 12)
		# Turret pelaras atas/sisi
		_cyl(holder, 0.010, 0.010, 0.022, Vector3(0.0, 0.078, -0.004), m_dark, Vector3.ZERO, 8)
		_cyl(holder, 0.010, 0.010, 0.022, Vector3(0.026, 0.052, -0.004), m_dark, Vector3(0.0, 0.0, PI * 0.5), 8)

func _attach_muzzle(parent: Node3D, muzzle_id: String, muzzle_pos: Vector3, scale_f: float) -> float:
	if muzzle_id == "none":
		return muzzle_pos.z
	var m_dark: Material = _mat("suppressor_matte", Color(0.11, 0.12, 0.13, 1.0), 0.78, 0.35)
	var m_steel: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	if muzzle_id == "suppressor":
		var sup_len: float = 0.215 * scale_f
		var rad: float = 0.024 * scale_f
		_cyl(parent, rad, rad, sup_len, muzzle_pos + Vector3(0.0, 0.0, -sup_len * 0.5), m_dark, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(parent, rad * 1.12, rad * 1.12, 0.026 * scale_f, muzzle_pos + Vector3(0.0, 0.0, -0.018 * scale_f), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cyl(parent, rad * 1.06, rad * 1.06, 0.018 * scale_f, muzzle_pos + Vector3(0.0, 0.0, -sup_len * 0.65), m_steel, Vector3(PI * 0.5, 0.0, 0.0), 12)
		return muzzle_pos.z - sup_len
	elif muzzle_id == "compensator":
		var comp_len: float = 0.088 * scale_f
		_box(parent, Vector3(0.036 * scale_f, 0.032 * scale_f, comp_len), muzzle_pos + Vector3(0.0, 0.0, -comp_len * 0.45), m_steel)
		_box(parent, Vector3(0.042, 0.014, 0.018) * scale_f, muzzle_pos + Vector3(0.0, 0.0, -comp_len * 0.45), m_dark)
		return muzzle_pos.z - comp_len
	return muzzle_pos.z

func _attach_underbarrel(parent: Node3D, under_id: String, mount_pos: Vector3, is_pistol: bool) -> void:
	if under_id == "none":
		return
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)
	var m_grip: Material = _mat("grip_rubber", Color(0.10, 0.11, 0.12, 1.0), 0.88, 0.04)
	var m_tan: Material = _mat("fde_accent", Color(0.48, 0.41, 0.30, 1.0), 0.74, 0.10)
	var m_laser_led: Material = _mat_unshaded("laser_led", Color(1.0, 0.20, 0.20, 1.0))

	if under_id == "vertical_grip":
		_box(parent, Vector3(0.036, 0.022, 0.048), mount_pos + Vector3(0.0, -0.008, 0.0), m_dark)
		_cyl(parent, 0.016, 0.018, 0.108, mount_pos + Vector3(0.0, -0.068, 0.0), m_grip, Vector3.ZERO, 10)
		_cyl(parent, 0.020, 0.018, 0.018, mount_pos + Vector3(0.0, -0.122, 0.0), m_dark, Vector3.ZERO, 10)
	elif under_id == "angled_grip":
		_box(parent, Vector3(0.038, 0.028, 0.125), mount_pos + Vector3(0.0, -0.014, 0.0), m_grip, Vector3(0.14, 0.0, 0.0))
		_box(parent, Vector3(0.040, 0.024, 0.050), mount_pos + Vector3(0.0, -0.022, -0.040), m_dark, Vector3(-0.35, 0.0, 0.0))
	elif under_id == "laser":
		if is_pistol:
			_box(parent, Vector3(0.032, 0.024, 0.064), mount_pos, m_dark)
			_box(parent, Vector3(0.010, 0.010, 0.008), mount_pos + Vector3(0.0, 0.0, -0.033), m_laser_led)
		else:
			# PEQ taktikal pada sisi kanan handguard
			var lpos: Vector3 = Vector3(0.046, 0.020, mount_pos.z - 0.025)
			_box(parent, Vector3(0.028, 0.032, 0.088), lpos, m_tan)
			_box(parent, Vector3(0.032, 0.018, 0.024), lpos + Vector3(0.0, 0.0, -0.038), m_dark)
			_box(parent, Vector3(0.008, 0.008, 0.006), lpos + Vector3(0.006, 0.0, -0.048), m_laser_led)

# ==============================================================================
# TANGAN & SARUNG TANGAN TAKTIKAL FPS (Pilihan untuk paparan dalam tangan)
# ==============================================================================
func _attach_tactical_hands(parent: Node3D, grip_pos: Vector3, support_pos: Vector3, is_pistol: bool) -> void:
	var m_sleeve: Material = _mat("sleeve_od", Color(0.18, 0.24, 0.19, 1.0), 0.90, 0.04)
	var m_glove: Material = _mat("glove_charcoal", Color(0.12, 0.13, 0.14, 1.0), 0.85, 0.08)

	# Tangan kanan (pegang grip utama)
	_box(parent, Vector3(0.068, 0.072, 0.088), grip_pos + Vector3(0.016, -0.004, 0.025), m_glove)
	_box(parent, Vector3(0.082, 0.080, 0.240), grip_pos + Vector3(0.055, -0.060, 0.175), m_sleeve, Vector3(0.28, -0.22, 0.0))

	# Tangan kiri (sokong handguard / grip bawah)
	if is_pistol:
		_box(parent, Vector3(0.062, 0.068, 0.080), support_pos + Vector3(0.010, -0.008, 0.018), m_glove)
		_box(parent, Vector3(0.078, 0.078, 0.230), support_pos + Vector3(-0.088, -0.075, 0.165), m_sleeve, Vector3(0.32, 0.36, 0.0))
	else:
		_box(parent, Vector3(0.070, 0.060, 0.084), support_pos + Vector3(-0.010, -0.010, 0.0), m_glove)
		_box(parent, Vector3(0.082, 0.078, 0.300), support_pos + Vector3(-0.105, -0.082, 0.215), m_sleeve, Vector3(0.34, 0.38, 0.0))

# ==============================================================================
# MODEL 3D ALAT TAKTIKAL (Grenade, Smoke, Flashbang)
# ==============================================================================
func build_throwable_model(kind: String) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Throwable_%s" % kind
	var m_metal: Material = _mat("steel_bright", Color(0.36, 0.39, 0.42, 1.0), 0.32, 0.85)
	var m_dark: Material = _mat("gunmetal", Color(0.14, 0.16, 0.18, 1.0), 0.40, 0.72)

	if kind == "smoke":
		var m_body: Material = _mat("smoke_body", Color(0.30, 0.34, 0.36, 1.0), 0.62, 0.25)
		var m_band: Material = _mat("smoke_band", Color(0.24, 0.72, 0.88, 1.0), 0.48, 0.15)
		_cyl(root, 0.048, 0.048, 0.165, Vector3.ZERO, m_body, Vector3.ZERO, 12)
		_cyl(root, 0.050, 0.050, 0.032, Vector3(0.0, 0.025, 0.0), m_band, Vector3.ZERO, 12)
		_cyl(root, 0.020, 0.024, 0.040, Vector3(0.0, 0.098, 0.0), m_metal, Vector3.ZERO, 10)
		_box(root, Vector3(0.012, 0.105, 0.022), Vector3(0.054, 0.040, 0.0), m_metal, Vector3(0.0, 0.0, 0.12))
	elif kind == "flashbang":
		var m_body_f: Material = _mat("flash_body", Color(0.20, 0.23, 0.22, 1.0), 0.48, 0.55)
		var m_yellow: Material = _mat("flash_band", Color(0.96, 0.78, 0.22, 1.0), 0.40, 0.15)
		_cyl(root, 0.042, 0.042, 0.155, Vector3.ZERO, m_body_f, Vector3.ZERO, 12)
		_cyl(root, 0.045, 0.045, 0.026, Vector3(0.0, 0.032, 0.0), m_yellow, Vector3.ZERO, 12)
		_cyl(root, 0.045, 0.045, 0.026, Vector3(0.0, -0.032, 0.0), m_yellow, Vector3.ZERO, 12)
		_cyl(root, 0.018, 0.022, 0.042, Vector3(0.0, 0.096, 0.0), m_metal, Vector3.ZERO, 10)
		_box(root, Vector3(0.010, 0.095, 0.020), Vector3(0.048, 0.038, 0.0), m_dark, Vector3(0.0, 0.0, 0.10))
	else:
		# Frag Grenade (M67 style)
		var m_od: Material = _mat("frag_olive", Color(0.25, 0.34, 0.20, 1.0), 0.72, 0.14)
		var m_band_y: Material = _mat("flash_band", Color(0.96, 0.78, 0.22, 1.0), 0.40, 0.15)
		var sph: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.062
		sm.height = 0.124
		sm.radial_segments = 12
		sm.rings = 8
		sph.mesh = sm
		sph.material_override = m_od
		root.add_child(sph)
		_cyl(root, 0.063, 0.063, 0.016, Vector3(0.0, 0.014, 0.0), m_band_y, Vector3.ZERO, 12)
		_cyl(root, 0.018, 0.024, 0.046, Vector3(0.0, 0.072, 0.0), m_metal, Vector3.ZERO, 10)
		_box(root, Vector3(0.012, 0.095, 0.024), Vector3(0.062, 0.035, 0.0), m_metal, Vector3(0.0, 0.0, 0.24))
	return root

# ==============================================================================
# UTILITI PRIMITIF & CACHE MATERIAL
# ==============================================================================
func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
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
