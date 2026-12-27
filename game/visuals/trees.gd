extends RefCounted

const Materials = preload("res://visuals/materials.gd")

const TREE_GLBS: Dictionary = {
	"neem": preload("res://assets/models/tree_neem.glb"),
	"palm": preload("res://assets/models/tree_palm.glb"),
	"banyan": preload("res://assets/models/tree_banyan.glb"),
	"gulmohar": preload("res://assets/models/tree_gulmohar.glb"),
	"ashoka": preload("res://assets/models/tree_ashoka.glb"),
	"bush": preload("res://assets/models/bush.glb"),
}

static var _mesh_cache: Dictionary = {}
static var _card_quad: QuadMesh = null


static func _get_mesh(ttype: String) -> Mesh:
	if _mesh_cache.has(ttype):
		return _mesh_cache[ttype]
	var scene: PackedScene = TREE_GLBS.get(ttype, TREE_GLBS["neem"])
	var inst: Node = scene.instantiate()
	var found: Mesh = null
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			found = mi.mesh
			break
	inst.free()
	_mesh_cache[ttype] = found
	return found


static func _get_card_quad() -> QuadMesh:
	if _card_quad == null:
		_card_quad = QuadMesh.new()
		_card_quad.size = Vector2(7.0, 7.6)
		_card_quad.center_offset = Vector3(0.0, 3.6, 0.0)
	return _card_quad


static func build_trees(parent: Node3D, tree_items: Array, tree_3d_dist: float = 60.0, draw_dist: float = 400.0) -> Array[Dictionary]:
	# Group trees into 100 m chunks for world-space culling + dual-LOD (3D near / cut-out card far)
	var by_chunk: Dictionary = {}
	for t in tree_items:
		var cid: int = int(floor(float(t.get("s", 0.0)) / 100.0))
		if not by_chunk.has(cid):
			by_chunk[cid] = []
		by_chunk[cid].append(t)

	var mat_3d := Materials.vertex_color_foliage()
	var mat_card := Materials.tree_card_material()
	var card_mesh := _get_card_quad()
	var chunks: Array[Dictionary] = []

	for cid in by_chunk.keys():
		var items: Array = by_chunk[cid]
		if items.is_empty():
			continue
		var chunk_node := Node3D.new()
		chunk_node.name = "TreeChunk_%d" % cid
		parent.add_child(chunk_node)

		var center := Vector3.ZERO
		var by_type: Dictionary = {}
		for t in items:
			var p: Vector3 = t["pos"]
			center += p
			var k: String = t["type"]
			if not by_type.has(k):
				by_type[k] = []
			by_type[k].append(t)
		center /= float(items.size())

		# Near LOD: 3D MultiMesh per tree species within tree_3d_dist (30 / 60 / 90 m)
		for ttype in by_type.keys():
			var list: Array = by_type[ttype]
			var mesh: Mesh = _get_mesh(ttype)
			if mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = list.size()
			for i in range(list.size()):
				var item: Dictionary = list[i]
				var sc: float = float(item["scale"])
				var basis := Basis(Vector3.UP, float(item["yaw"])).scaled(Vector3(sc, sc, sc))
				mm.set_instance_transform(i, Transform3D(basis, item["pos"]))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Trees3D_" + ttype
			mmi.multimesh = mm
			mmi.material_override = mat_3d
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_begin = 0.0
			mmi.visibility_range_end = tree_3d_dist
			chunk_node.add_child(mmi)

		# Far LOD: Single alpha-scissor tree card MultiMesh per chunk (tree_3d_dist .. draw_dist)
		var cmm := MultiMesh.new()
		cmm.transform_format = MultiMesh.TRANSFORM_3D
		cmm.mesh = card_mesh
		cmm.instance_count = items.size()
		for i in range(items.size()):
			var item: Dictionary = items[i]
			var sc: float = float(item["scale"]) * (0.55 if String(item["type"]) == "bush" else 1.05)
			var basis := Basis().scaled(Vector3(sc, sc, sc))
			cmm.set_instance_transform(i, Transform3D(basis, item["pos"]))
		var cmmi := MultiMeshInstance3D.new()
		cmmi.name = "TreeCards"
		cmmi.multimesh = cmm
		cmmi.material_override = mat_card
		cmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmmi.visibility_range_begin = maxf(0.0, tree_3d_dist - 4.0)
		cmmi.visibility_range_end = draw_dist
		chunk_node.add_child(cmmi)

		chunks.append({"node": chunk_node, "center": center})

	return chunks
