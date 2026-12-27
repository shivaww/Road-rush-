extends RefCounted

const Materials = preload("res://visuals/materials.gd")

const GLBS: Dictionary = {
	"hatchback": preload("res://assets/models/hatchback.glb"),
	"sedan": preload("res://assets/models/sedan.glb"),
	"auto": preload("res://assets/models/auto.glb"),
	"van": preload("res://assets/models/van.glb"),
	"lorry": preload("res://assets/models/lorry.glb"),
	"tanker": preload("res://assets/models/tanker.glb"),
	"bus": preload("res://assets/models/bus.glb"),
}

const TINTS: Dictionary = {
	"hatchback": ["#ECEFF3", "#8E9AA8", "#B2242A"],
	"sedan": ["#ECEFF3", "#2E3644", "#7E1F2E"],
	"auto": ["#FFFFFF"],
	"van": ["#ECEFF3", "#6E98B8"],
	"lorry": ["#FFFFFF"],
	"tanker": ["#FFFFFF"],
	"bus": ["#FFFFFF", "#2E8A4A"],
}

const SHADOW_SIZES: Dictionary = {
	"hatchback": Vector2(2.3, 4.3),
	"sedan": Vector2(2.4, 5.1),
	"auto": Vector2(1.9, 3.3),
	"van": Vector2(2.5, 5.3),
	"lorry": Vector2(3.1, 8.4),
	"tanker": Vector2(3.0, 8.0),
	"bus": Vector2(3.2, 10.8),
}


static func build_vehicle(vtype: String, color_idx: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Traffic_" + vtype

	var scene: PackedScene = GLBS.get(vtype, GLBS["hatchback"])
	var inst: Node3D = scene.instantiate()
	var tint_list: Array = TINTS.get(vtype, ["#FFFFFF"])
	var tint_hex: String = tint_list[color_idx % tint_list.size()]
	var vmat := Materials.vertex_color_tinted(Color(tint_hex), 0.36, 0.32)
	var lib := Materials.glb_library(Color("#A8141B"), Materials.emissive("#D81820", 1.5), vmat)
	Materials.apply_materials(inst, lib)
	root.add_child(inst)

	# Authentic Indian highway back text on lorry & bus
	if vtype == "lorry":
		var lbl := Label3D.new()
		lbl.text = "HORN OK PLEASE"
		lbl.font_size = 26
		lbl.modulate = Color("#181C24")
		lbl.outline_size = 2
		lbl.position = Vector3(0.0, 1.38, 3.75)
		root.add_child(lbl)
	elif vtype == "bus":
		var lbl := Label3D.new()
		lbl.text = "CITY EXPRESS"
		lbl.font_size = 28
		lbl.modulate = Color("#FFE44D")
		lbl.outline_size = 4
		lbl.position = Vector3(0.0, 1.48, 5.02)
		root.add_child(lbl)

	var ssz: Vector2 = SHADOW_SIZES.get(vtype, Vector2(2.3, 4.5))
	var shad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = ssz
	shad.mesh = qm
	shad.rotation_degrees.x = -90.0
	shad.position = Vector3(0.0, 0.03, 0.0)
	shad.material_override = Materials.blob_shadow()
	shad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shad)
	return root
