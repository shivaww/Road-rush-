extends RefCounted

const Track = preload("res://logic/track.gd")
const Materials = preload("res://visuals/materials.gd")
const VehicleMesh = preload("res://visuals/vehicle_mesh.gd")
const LAMP_GLB: PackedScene = preload("res://assets/models/street_lamp.glb")

const GIZMO_BUS_STOP: PackedScene = preload("res://assets/models/gizmo_bus_stop.glb")
const GIZMO_KIOSK: PackedScene = preload("res://assets/models/gizmo_news_kiosk.glb")
const GIZMO_CONES: PackedScene = preload("res://assets/models/gizmo_cones.glb")
const GIZMO_SCOOTER: PackedScene = preload("res://assets/models/gizmo_scooter.glb")

const SPONSORS: Array[String] = [
	"APEX TYRES",
	"SURYA LUBES",
	"VELOCE GT",
	"DECCAN FUEL",
	"MONSOON ENERGY",
]

static var _lamp_mesh_cache: Mesh = null


static func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


static func _get_lamp_mesh() -> Mesh:
	if _lamp_mesh_cache != null:
		return _lamp_mesh_cache
	var inst: Node = LAMP_GLB.instantiate()
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			_lamp_mesh_cache = mi.mesh
			break
	inst.free()
	return _lamp_mesh_cache


static func build_sky_and_light(parent: Node3D, draw_dist: float, glow_on: bool) -> Dictionary:
	# Warm late-afternoon sun, shadows OFF for mobile 60 FPS (baked soft shadows under cars instead)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFE0B2")
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-26.0, -38.0, 0.0)
	sun.shadow_enabled = false
	parent.add_child(sun)

	# 2K Dramatic Cloudy Sky Panorama (drives sky, ambient light, and glossy car reflections)
	var sky := Sky.new()
	var pano_path := "res://assets/textures/sky_cloudy_2k.png"
	if ResourceLoader.exists(pano_path):
		var psky := PanoramaSkyMaterial.new()
		psky.panorama = load(pano_path)
		psky.energy_multiplier = 1.05
		sky.sky_material = psky
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("#123468")
		sky_mat.sky_horizon_color = Color("#8EB4D6")
		sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.80
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	env.glow_enabled = glow_on
	env.glow_intensity = 0.55
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 1.10
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("#8EA4B8")
	env.fog_depth_begin = draw_dist * 0.52
	env.fog_depth_end = draw_dist * 1.04
	env.fog_sky_affect = 0.08

	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	return {"sun": sun, "env": env}


static func _build_floodlight_tower(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var tower := Node3D.new()
	tower.position = pos
	tower.rotation.y = yaw
	parent.add_child(tower)
	var steel := Materials.solid("#262D3A", 0.52, 0.48)
	var lamp_glow := Materials.emissive("#FFF4D6", 2.8)
	_box(tower, Vector3(0.55, 19.0, 0.55), Vector3(0, 9.5, 0), steel)
	_box(tower, Vector3(4.8, 1.4, 0.45), Vector3(0, 18.8, 0.3), steel)
	_box(tower, Vector3(4.2, 0.95, 0.2), Vector3(0, 18.8, 0.58), lamp_glow)


static func _build_grandstand(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var gs := Node3D.new()
	gs.position = pos
	gs.rotation.y = yaw
	parent.add_child(gs)
	var conc := Materials.solid("#C4C9D2", 0.85)
	var roof := Materials.solid("#1D2432", 0.48, 0.35)
	var accent := Materials.solid("#D62828", 0.45, 0.15)
	var seat_cols: Array[Material] = [
		Materials.solid("#E63946", 0.72),
		Materials.solid("#F4A261", 0.72),
		Materials.solid("#2A9D8F", 0.72),
		Materials.solid("#3A86FF", 0.72),
	]
	# 4 rising spectator tiers
	for tier in range(4):
		var ty: float = 0.8 + float(tier) * 1.15
		var tz: float = float(tier) * 1.45
		_box(gs, Vector3(26.0, 1.0, 1.4), Vector3(0, ty, tz), conc)
		_box(gs, Vector3(24.5, 0.55, 0.6), Vector3(0, ty + 0.75, tz - 0.15), seat_cols[tier % seat_cols.size()])
	# Canopy roof + sponsor fascia
	_box(gs, Vector3(27.0, 0.35, 7.2), Vector3(0, 8.2, 2.2), roof)
	_box(gs, Vector3(27.0, 0.75, 0.3), Vector3(0, 7.8, -1.2), accent)
	for px in [-12.0, 0.0, 12.0]:
		_box(gs, Vector3(0.45, 8.2, 0.45), Vector3(px, 4.1, 5.2), roof)


static func _build_smoke_flare(parent: Node3D, pos: Vector3, hex_col: String) -> void:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.85, 0.85, 0.85)
	bm.material = Materials.emissive(hex_col, 1.4)
	p.mesh = bm
	p.amount = 10
	p.lifetime = 2.4
	p.position = pos
	p.direction = Vector3(0.25, 1.0, 0.0)
	p.spread = 22.0
	p.gravity = Vector3(0.4, 0.8, 0.0)
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 4.5
	p.emitting = true
	parent.add_child(p)


static func build_gantries(parent: Node3D) -> Array[MeshInstance3D]:
	var tr: Track = Track.get_inst()
	var lamps: Array[MeshInstance3D] = []
	var steel := Materials.solid("#222832", 0.52, 0.38)
	var yellow := Materials.solid("#D89C18", 0.36, 0.14)
	var cp_blue := Materials.emissive("#38BDF8", 1.8)

	# Start gantry at s = 12
	var ssmp: Dictionary = tr.sample(12.0)
	var start_g := Node3D.new()
	start_g.position = ssmp["pos"]
	start_g.rotation.y = -float(ssmp["heading"])
	parent.add_child(start_g)
	_box(start_g, Vector3(0.75, 7.4, 0.75), Vector3(-10.6, 3.7, 0), steel)
	_box(start_g, Vector3(0.75, 7.4, 0.75), Vector3(10.6, 3.7, 0), steel)
	_box(start_g, Vector3(22.2, 1.4, 0.95), Vector3(0, 6.85, 0), steel)
	_box(start_g, Vector3(17.0, 0.28, 1.02), Vector3(0, 7.5, 0), yellow)
	for lx in [-2.4, 0.0, 2.4]:
		_box(start_g, Vector3(0.95, 0.95, 0.25), Vector3(lx, 6.85, 0.45), Materials.solid("#111419"))
		var lamp := _box(start_g, Vector3(0.72, 0.72, 0.30), Vector3(lx, 6.85, 0.58), Materials.emissive("#E5383B", 3.0))
		lamps.append(lamp)

	# Start landmarks: twin floodlight towers + grandstand
	_build_floodlight_tower(parent, Track.world_pos(28.0, -17.0), 0.3)
	_build_floodlight_tower(parent, Track.world_pos(28.0, 17.0), -0.3)
	_build_grandstand(parent, Track.world_pos(60.0, 20.0), -PI * 0.5)

	# Checkpoint + Sponsor arches along the 8.1 km route
	for ci in range(Track.CHECKPOINTS.size()):
		var cp: Dictionary = Track.CHECKPOINTS[ci]
		var cps: float = float(cp["s"])
		var csmp: Dictionary = tr.sample(cps)
		var cg := Node3D.new()
		cg.position = csmp["pos"]
		cg.rotation.y = -float(csmp["heading"])
		parent.add_child(cg)
		var hw: float = 11.2 + tr.extra_width_at(cps)
		var arch_dark := Materials.solid("#22262E", 0.82, 0.05)
		var arch_gold := Materials.solid("#E6B31E", 0.55, 0.05)
		# Iconic curved racing sponsor arch bridge (9-segment semicircle)
		var segs: int = 9
		var rad_x: float = hw + 0.6
		var rad_y: float = 9.2
		for si in range(segs):
			var a0: float = PI * float(si) / float(segs)
			var a1: float = PI * float(si + 1) / float(segs)
			var am: float = (a0 + a1) * 0.5
			var px: float = -cos(am) * rad_x
			var py: float = sin(am) * rad_y + 0.8
			var seg_len: float = Vector2((cos(a1) - cos(a0)) * rad_x, (sin(a1) - sin(a0)) * rad_y).length() + 0.35
			var seg_ang: float = atan2((sin(a1) - sin(a0)) * rad_y, -(cos(a1) - cos(a0)) * rad_x)
			var b_out := _box(cg, Vector3(seg_len, 2.35, 3.2), Vector3(px, py, 0), arch_dark)
			b_out.rotation.z = seg_ang
			var b_in := _box(cg, Vector3(seg_len * 0.96, 0.48, 3.32), Vector3(px * 0.91, py - 0.88, 0), arch_gold)
			b_in.rotation.z = seg_ang
		var sponsor_name: String = SPONSORS[ci % SPONSORS.size()]
		var clbl := Label3D.new()
		clbl.text = sponsor_name
		clbl.font_size = 76
		clbl.modulate = Color("#F5C428")
		clbl.outline_size = 12
		clbl.position = Vector3(0, rad_y + 0.75, 1.72)
		clbl.visibility_range_end = 260.0
		cg.add_child(clbl)
		var clbl2 := Label3D.new()
		clbl2.text = str(cp["name"])
		clbl2.font_size = 44
		clbl2.modulate = Color("#181C24")
		clbl2.outline_size = 5
		clbl2.position = Vector3(0, rad_y - 0.25, 1.78)
		clbl2.visibility_range_end = 240.0
		cg.add_child(clbl2)
		# Trackside red smoke flare & grandstand beside every sponsor arch
		_build_smoke_flare(parent, Track.world_pos(cps + 18.0, hw + 4.0), "#E63946")

	# Viaduct & Hill landmarks: floodlight towers + flare smoke
	for fl_s in [4320.0, 5600.0, 6500.0]:
		var smp_f: Dictionary = tr.sample(fl_s)
		var yaw_f: float = -float(smp_f["heading"])
		var hw_f: float = 15.5 + tr.extra_width_at(fl_s)
		_build_floodlight_tower(parent, Track.world_pos(fl_s, -hw_f), yaw_f + 0.4)
		_build_floodlight_tower(parent, Track.world_pos(fl_s, hw_f), yaw_f - 0.4)
	_build_smoke_flare(parent, Track.world_pos(4340.0, 14.0), "#FF6B1A")
	_build_smoke_flare(parent, Track.world_pos(tr.length - 25.0, -14.0), "#FFC300")
	_build_smoke_flare(parent, Track.world_pos(tr.length - 25.0, 14.0), "#38BDF8")

	# Finish gantry + grandstands + floodlights at end of route
	var fsmp: Dictionary = tr.sample(tr.length)
	var fin_g := Node3D.new()
	fin_g.position = fsmp["pos"]
	fin_g.rotation.y = -float(fsmp["heading"])
	parent.add_child(fin_g)
	_box(fin_g, Vector3(0.8, 7.6, 0.8), Vector3(-10.6, 3.8, 0), steel)
	_box(fin_g, Vector3(0.8, 7.6, 0.8), Vector3(10.6, 3.8, 0), steel)
	_box(fin_g, Vector3(22.2, 1.7, 0.95), Vector3(0, 6.95, 0), Materials.solid("#141821"))
	for ci in range(10):
		var col_c := Materials.solid("#EAECEF" if ci % 2 == 0 else "#141821")
		_box(fin_g, Vector3(1.8, 0.75, 1.02), Vector3(-8.1 + float(ci) * 1.8, 6.95, 0), col_c)
	var flbl := Label3D.new()
	flbl.text = "VELOCE GT  •  FINISH"
	flbl.font_size = 64
	flbl.modulate = Color("#F5B818")
	flbl.outline_size = 10
	flbl.position = Vector3(0, 8.3, 0.2)
	flbl.visibility_range_end = 220.0
	fin_g.add_child(flbl)

	var fin_yaw: float = -float(fsmp["heading"])
	_build_grandstand(parent, Track.world_pos(tr.length - 60.0, -21.0), fin_yaw + PI * 0.5)
	_build_grandstand(parent, Track.world_pos(tr.length - 60.0, 21.0), fin_yaw - PI * 0.5)

	return lamps


static func build_lamps_and_poles(parent: Node3D, max_s: float = -1.0, draw_dist: float = 400.0) -> Array[Dictionary]:
	# MultiMesh street lamps grouped per 100 m chunk (huge draw-call reduction)
	var tr: Track = Track.get_inst()
	var end_s: float = tr.length if max_s < 0.0 else minf(max_s, tr.length)
	var lamp_mesh: Mesh = _get_lamp_mesh()
	if lamp_mesh == null:
		return []

	var by_chunk: Dictionary = {}
	var s: float = 40.0
	var idx: int = 0
	while s < end_s:
		var z: String = tr.get_zone(s)
		if z != "hills":
			var side: float = -1.0 if idx % 2 == 0 else 1.0
			var smp: Dictionary = tr.sample(s)
			var rp: Vector3 = smp["pos"]
			var rr: Vector3 = smp["right"]
			var dist: float = 10.6 + tr.extra_width_at(s)
			var pos := Vector3(rp.x + rr.x * side * dist, rp.y, rp.z + rr.z * side * dist)
			var yaw: float = -float(smp["heading"]) + (PI if side < 0.0 else 0.0)
			var cid: int = int(floor(s / 100.0))
			if not by_chunk.has(cid):
				by_chunk[cid] = []
			by_chunk[cid].append({"pos": pos, "yaw": yaw})
		idx += 1
		s += 65.0

	var mat_pole := Materials.solid("#2A303B", 0.52, 0.42)
	var chunks: Array[Dictionary] = []
	for cid in by_chunk.keys():
		var list: Array = by_chunk[cid]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lamp_mesh
		mm.instance_count = list.size()
		var center := Vector3.ZERO
		for i in range(list.size()):
			var it: Dictionary = list[i]
			var p: Vector3 = it["pos"]
			center += p
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(it["yaw"])), p))
		center /= float(list.size())
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "LampChunk_%d" % cid
		mmi.multimesh = mm
		mmi.material_override = mat_pole
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = draw_dist
		parent.add_child(mmi)
		chunks.append({"node": mmi, "center": center})

	return chunks



static func _set_vis_range(n: Node, dist: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visibility_range_end = dist
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_set_vis_range(ch, dist)

static func build_props(parent: Node3D, props: Array, draw_dist: float = 400.0) -> Array[Dictionary]:
	var by_chunk: Dictionary = {}
	for pr in props:
		var cid: int = int(floor(float(pr.get("s", 0.0)) / 100.0))
		if not by_chunk.has(cid):
			by_chunk[cid] = []
		by_chunk[cid].append(pr)

	var mat_board := Materials.solid("#1B2432", 0.55)
	var mat_yellow := Materials.solid("#F5B818", 0.4)
	var mat_rock := Materials.solid("#6A6D73", 0.94)
	var mat_boat := Materials.solid("#8E532F", 0.85)
	var mat_boat_trim := Materials.solid("#E63946", 0.72)

	var chunks: Array[Dictionary] = []
	for cid in by_chunk.keys():
		var list: Array = by_chunk[cid]
		var chunk_node := Node3D.new()
		chunk_node.name = "PropChunk_%d" % cid
		parent.add_child(chunk_node)
		var center := Vector3.ZERO

		var rock_xf: Array[Transform3D] = []
		var hill_xf: Array[Transform3D] = []
		for pr in list:
			var ptype: String = pr["type"]
			var pos: Vector3 = pr["pos"]
			var yaw: float = float(pr["yaw"])
			center += pos
			if ptype == "parked_auto":
				var v := VehicleMesh.build_vehicle("auto", 0)
				v.position = pos
				v.rotation.y = yaw
				_set_vis_range(v, minf(draw_dist, 160.0))
				chunk_node.add_child(v)
			elif ptype == "bus_stop":
				var bs: Node3D = GIZMO_BUS_STOP.instantiate()
				Materials.apply_materials(bs, {"vertex_color": Materials.vertex_color(0.78, 0.05)})
				bs.position = pos
				bs.rotation.y = yaw
				_set_vis_range(bs, minf(draw_dist, 155.0))
				chunk_node.add_child(bs)
			elif ptype == "market_stall":
				var ks: Node3D = GIZMO_KIOSK.instantiate()
				Materials.apply_materials(ks, {"vertex_color": Materials.vertex_color(0.78, 0.05)})
				ks.position = pos
				ks.rotation.y = yaw
				_set_vis_range(ks, minf(draw_dist, 145.0))
				chunk_node.add_child(ks)
			elif ptype == "cones":
				var cn: Node3D = GIZMO_CONES.instantiate()
				Materials.apply_materials(cn, {"vertex_color": Materials.vertex_color(0.75, 0.05)})
				cn.position = pos
				cn.rotation.y = yaw
				_set_vis_range(cn, minf(draw_dist, 140.0))
				chunk_node.add_child(cn)
			elif ptype == "scooter":
				var sc_n: Node3D = GIZMO_SCOOTER.instantiate()
				Materials.apply_materials(sc_n, {"vertex_color": Materials.vertex_color(0.55, 0.15)})
				sc_n.position = pos
				sc_n.rotation.y = yaw
				_set_vis_range(sc_n, minf(draw_dist, 130.0))
				chunk_node.add_child(sc_n)
			elif ptype == "billboard":
				var bb := Node3D.new()
				bb.position = pos
				bb.rotation.y = yaw
				_set_vis_range(bb, minf(draw_dist, 240.0))
				chunk_node.add_child(bb)
				_box(bb, Vector3(0.24, 5.2, 0.24), Vector3(-2.6, 2.6, 0), mat_board)
				_box(bb, Vector3(0.24, 5.2, 0.24), Vector3(2.6, 2.6, 0), mat_board)
				_box(bb, Vector3(6.8, 3.4, 0.20), Vector3(0, 4.8, 0), Materials.textured("billboard_apex", "res://assets/textures/billboard_apex.png", 0.60))
			elif ptype == "sign":
				var sn := Node3D.new()
				sn.position = pos
				sn.rotation.y = yaw
				_set_vis_range(sn, minf(draw_dist, 160.0))
				chunk_node.add_child(sn)
				_box(sn, Vector3(0.18, 4.2, 0.18), Vector3(-1.3, 2.1, 0), mat_board)
				_box(sn, Vector3(0.18, 4.2, 0.18), Vector3(1.3, 2.1, 0), mat_board)
				_box(sn, Vector3(4.6, 2.3, 0.16), Vector3(0, 3.8, 0), Materials.textured("billboard_apex", "res://assets/textures/billboard_apex.png", 0.65))
			elif ptype == "arrow_board":
				var ab := Node3D.new()
				ab.position = pos
				ab.rotation.y = yaw
				_set_vis_range(ab, minf(draw_dist, 220.0))
				chunk_node.add_child(ab)
				_box(ab, Vector3(0.16, 2.4, 0.16), Vector3(0, 1.2, 0), mat_board)
				_box(ab, Vector3(2.2, 0.95, 0.14), Vector3(0, 2.35, 0), mat_yellow)
				var albl := Label3D.new()
				albl.text = ">>>" if float(pr.get("dir", 1.0)) > 0.0 else "<<<"
				albl.font_size = 64
				albl.modulate = Color("#111419")
				albl.position = Vector3(0, 2.35, 0.10)
				albl.visibility_range_end = 180.0
				ab.add_child(albl)
			elif ptype == "rock":
				var rsc: float = float(pr.get("scale", 2.0))
				rock_xf.append(Transform3D(Basis.from_scale(Vector3(rsc, rsc * 0.65, rsc)), pos + Vector3(0, rsc * 0.4, 0)))
			elif ptype == "boat":
				var bn := Node3D.new()
				bn.position = pos
				bn.rotation.y = yaw
				_set_vis_range(bn, minf(draw_dist, 180.0))
				chunk_node.add_child(bn)
				_box(bn, Vector3(2.2, 0.85, 6.4), Vector3(0, 0.35, 0), mat_boat)
				_box(bn, Vector3(1.5, 1.0, 2.1), Vector3(0, 1.1, 0.4), mat_boat_trim)
			elif ptype == "hill":
				var hsc: float = float(pr.get("scale", 35.0))
				hill_xf.append(Transform3D(Basis.from_scale(Vector3(1.0, hsc / 46.0, 1.0)), pos + Vector3(0, hsc * 0.12, 0)))
			elif ptype == "tower":
				var tw := _box(chunk_node, Vector3(18.0, float(pr.get("scale", 45.0)), 18.0), pos + Vector3(0, float(pr.get("scale", 45.0)) * 0.5, 0), Materials.solid("#475B72", 0.85))
				tw.rotation.y = yaw
		if rock_xf.size() > 0:
			var rmm := MultiMesh.new()
			rmm.transform_format = MultiMesh.TRANSFORM_3D
			var rsm := SphereMesh.new()
			rsm.radius = 1.0; rsm.height = 2.0; rsm.radial_segments = 8; rsm.rings = 5
			rmm.mesh = rsm
			rmm.instance_count = rock_xf.size()
			for ri in range(rock_xf.size()):
				rmm.set_instance_transform(ri, rock_xf[ri])
			var rmmi := MultiMeshInstance3D.new()
			rmmi.multimesh = rmm
			rmmi.material_override = mat_rock
			rmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rmmi.visibility_range_end = minf(draw_dist, 240.0)
			chunk_node.add_child(rmmi)
		if hill_xf.size() > 0:
			var hmm := MultiMesh.new()
			hmm.transform_format = MultiMesh.TRANSFORM_3D
			var hsm := SphereMesh.new()
			hsm.radius = 44.0; hsm.height = 44.0; hsm.radial_segments = 12; hsm.rings = 6
			hmm.mesh = hsm
			hmm.instance_count = hill_xf.size()
			for hi in range(hill_xf.size()):
				hmm.set_instance_transform(hi, hill_xf[hi])
			var hmmi := MultiMeshInstance3D.new()
			hmmi.multimesh = hmm
			hmmi.material_override = Materials.solid("#3D622A", 0.95)
			hmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hmmi.visibility_range_end = draw_dist + 180.0
			chunk_node.add_child(hmmi)

		center /= float(list.size())
		chunks.append({"node": chunk_node, "center": center})

	return chunks


static func build_cross_road_vehicles(parent: Node3D) -> Array[Node3D]:
	var tr: Track = Track.get_inst()
	var csmp: Dictionary = tr.sample(Track.CROSS_ROAD_S)
	var cpos: Vector3 = csmp["pos"]
	var cright: Vector3 = csmp["right"]
	var chead: float = float(csmp["heading"])
	var cfwd := Vector3(sin(chead), 0.0, -cos(chead))
	var cross_yaw: float = -chead + PI * 0.5

	var types: Array[String] = ["hatchback", "auto", "sedan", "bus", "van", "hatchback"]
	var list: Array[Node3D] = []
	for i in range(6):
		var v := VehicleMesh.build_vehicle(types[i], i)
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var lat: float = -55.0 + float(i) * 20.0
		var off_fwd: float = -3.0 if dir > 0.0 else 3.0
		v.position = Vector3(cpos.x, 0.05, cpos.z) + cright * lat + cfwd * off_fwd
		v.rotation.y = cross_yaw if dir > 0.0 else (cross_yaw + PI)
		v.set_meta("lat", lat)
		v.set_meta("fwd", off_fwd)
		parent.add_child(v)
		list.append(v)
	return list
