extends RefCounted

const Track = preload("res://logic/track.gd")
const Materials = preload("res://visuals/materials.gd")

const BLD_GLBS: Dictionary = {
	"shop_row": preload("res://assets/models/bld_shop_row.glb"),
	"house": preload("res://assets/models/bld_house.glb"),
	"apartment": preload("res://assets/models/bld_apartment.glb"),
	"glass_office": preload("res://assets/models/bld_glass_office.glb"),
	"petrol_station": preload("res://assets/models/bld_petrol_station.glb"),
	"water_tower": preload("res://assets/models/bld_water_tower.glb"),
	"tea_stall": preload("res://assets/models/bld_tea_stall.glb"),
}

const SHOP_SIGNS: Array[String] = [
	"SRI SAI TIFFINS", "GREEN MART", "LAKSHMI SWEETS", "SUNRISE MEDICALS",
	"ROYAL BAKERY", "METRO MOBILES", "DECCAN TEXTILES", "BHARAT HARDWARE",
]
const HOUSE_TINTS: Array[String] = ["#FFFFFF", "#D8F2E0", "#FFF2CC", "#FCE0DC"]


static func _set_bld_vis(n: Node, dist: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visibility_range_end = dist
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_set_bld_vis(ch, dist)


static func build_buildings(parent: Node3D, items: Array) -> Array[Dictionary]:
	var tr: Track = Track.get_inst()
	var default_lib := Materials.glb_library()
	var by_chunk: Dictionary = {}
	for b in items:
		var ck: int = int(b.get("chunk", int(float(b["s"]) / 100.0)))
		if not by_chunk.has(ck):
			by_chunk[ck] = []
		(by_chunk[ck] as Array).append(b)

	var chunks: Array[Dictionary] = []
	for ck in by_chunk.keys():
		var cnode := Node3D.new()
		cnode.name = "BldChunk_%d" % ck
		parent.add_child(cnode)
		for b in by_chunk[ck]:
			var root := Node3D.new()
			root.position = b["pos"]
			root.rotation.y = float(b["yaw"])
			cnode.add_child(root)

			var btype: String = b["type"]
			var v: int = int(b["variant"])
			var scene: PackedScene = BLD_GLBS.get(btype, BLD_GLBS["house"])
			var inst: Node3D = scene.instantiate()

			if btype == "house":
				var tint := Color(HOUSE_TINTS[v % HOUSE_TINTS.size()])
				var hlib := Materials.glb_library(Color("#A8141B"), null, Materials.vertex_color_tinted(tint, 0.78, 0.04))
				Materials.apply_materials(inst, hlib)
			else:
				Materials.apply_materials(inst, default_lib)
			_set_bld_vis(inst, 195.0)
			root.add_child(inst)
			if btype == "apartment" or btype == "shop_row":
				var fac := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(14.2, 22.0) if btype == "apartment" else Vector2(13.6, 7.2)
				fac.mesh = qm
				fac.position = Vector3(0, 11.2, 5.82) if btype == "apartment" else Vector3(0, 3.7, 4.38)
				fac.material_override = Materials.textured("bld_facade", "res://assets/textures/bld_facade.png", 0.88)
				fac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fac.visibility_range_end = 195.0
				root.add_child(fac)

			if btype == "shop_row":
				var lbl := Label3D.new()
				lbl.text = SHOP_SIGNS[v % SHOP_SIGNS.size()]
				lbl.font_size = 44
				lbl.modulate = Color("#FFE44D")
				lbl.outline_size = 6
				lbl.position = Vector3(0, 3.74, 4.35)
				lbl.visibility_range_end = 110.0
				root.add_child(lbl)
			elif btype == "tea_stall":
				var lbl := Label3D.new()
				lbl.text = "HILL CHAI STALL"
				lbl.font_size = 36
				lbl.modulate = Color("#181C24")
				lbl.outline_size = 3
				lbl.position = Vector3(0, 2.48, 1.96)
				lbl.visibility_range_end = 110.0
				root.add_child(lbl)

		var csmp: Dictionary = tr.sample(clampf(float(ck) * 100.0 + 50.0, 0.0, tr.length))
		chunks.append({"node": cnode, "center": csmp["pos"], "s": float(ck) * 100.0 + 50.0})
	return chunks
