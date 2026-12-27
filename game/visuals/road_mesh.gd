extends RefCounted

const Track = preload("res://logic/track.gd")
const Materials = preload("res://visuals/materials.gd")

const CHUNK_LEN: float = 100.0
const STEP_S: float = 4.0

const COL_ASPHALT := Color("#545860")
const COL_LINE := Color("#E4E6EA")
const COL_YELLOW := Color("#D69816")
const COL_SHOULDER := Color("#686C74")
const COL_FOOTPATH := Color("#6F737B")
const COL_EARTH := Color("#8A6646")
const COL_GRASS := Color("#435E2E")
const COL_BARRIER := Color("#B4B8C0")
const COL_BARRIER_Y := Color("#D49616")
const COL_BARRIER_K := Color("#20242C")
const COL_CONCRETE := Color("#9D9A92")
const COL_ROCK := Color("#787268")
const COL_KERB_RED := Color("#D8232A")
const COL_KERB_WHT := Color("#F2F4F8")


static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	st.set_color(col); st.add_vertex(p0)
	st.set_color(col); st.add_vertex(p2)
	st.set_color(col); st.add_vertex(p1)
	st.set_color(col); st.add_vertex(p0)
	st.set_color(col); st.add_vertex(p3)
	st.set_color(col); st.add_vertex(p2)


static func _add_quad_raw(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	st.set_color(col); st.add_vertex(p0)
	st.set_color(col); st.add_vertex(p1)
	st.set_color(col); st.add_vertex(p2)
	st.set_color(col); st.add_vertex(p0)
	st.set_color(col); st.add_vertex(p2)
	st.set_color(col); st.add_vertex(p3)


static func _pt(smp: Dictionary, lat: float, dy: float = 0.0) -> Vector3:
	var p: Vector3 = smp["pos"]
	var r: Vector3 = smp["right"]
	return Vector3(p.x + r.x * lat, p.y + dy, p.z + r.z * lat)


static func _gpt(smp: Dictionary, lat: float, dy: float = 0.0) -> Vector3:
	var p: Vector3 = smp["pos"]
	var r: Vector3 = smp["right"]
	return Vector3(p.x + r.x * lat, dy, p.z + r.z * lat)


static func build_road(parent: Node3D, max_s: float = -1.0) -> Array[Dictionary]:
	var tr: Track = Track.get_inst()
	var end_limit: float = tr.total_length if max_s < 0.0 else minf(max_s, tr.total_length)
	var road_mat: StandardMaterial3D = Materials.vertex_color_road()
	var conc_mat: StandardMaterial3D = Materials.solid("#9D9A92", 0.88)
	var cable_mat: StandardMaterial3D = Materials.solid("#CFD6DF", 0.35, 0.7)
	var water_mat: StandardMaterial3D = Materials.solid("#1B527A", 0.16, 0.45)

	# Large base terrain slab at y = -0.15 so there are never void gaps on turns
	var ground_base := MeshInstance3D.new()
	var gbm := PlaneMesh.new()
	gbm.size = Vector2(7000.0, 7000.0)
	ground_base.mesh = gbm
	ground_base.position = Vector3(-400.0, -0.18, -1400.0)
	ground_base.material_override = Materials.solid("#435E2E", 0.96)
	parent.add_child(ground_base)

	var chunks: Array[Dictionary] = []
	var s_start: float = -40.0
	while s_start < end_limit:
		var s_end: float = minf(s_start + CHUNK_LEN, end_limit)
		var chunk_root := Node3D.new()
		chunk_root.name = "RoadChunk_%d" % int(maxf(0.0, s_start))
		parent.add_child(chunk_root)

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

		var s: float = s_start
		while s < s_end - 0.01:
			var s2: float = minf(s + STEP_S, s_end)
			var smp1: Dictionary = tr.sample(s)
			var smp2: Dictionary = tr.sample(s2)
			var h1: float = (smp1["pos"] as Vector3).y
			var h2: float = (smp2["pos"] as Vector3).y
			var elevated: bool = h1 > 0.35 or h2 > 0.35
			var zone: String = tr.get_zone(s)
			var ew1: float = tr.extra_width_at(s)
			var ew2: float = tr.extra_width_at(s2)

			var a1: float = 7.0 + ew1
			var a2: float = 7.0 + ew2
			var sh1: float = 10.0 + ew1
			var sh2: float = 10.0 + ew2

			# Ground strip at y = -0.05 only when on ground level (never covers water or lower road!)
			if not elevated and zone != "river":
				var gcol: Color = COL_GRASS if (zone == "hills" or zone == "loop") else COL_EARTH
				_add_quad(st, _gpt(smp1, -28.0, -0.06), _gpt(smp1, 28.0, -0.06), _gpt(smp2, 28.0, -0.06), _gpt(smp2, -28.0, -0.06), gcol)

			# Main asphalt
			_add_quad(st, _pt(smp1, -a1, 0.0), _pt(smp1, a1, 0.0), _pt(smp2, a2, 0.0), _pt(smp2, -a2, 0.0), COL_ASPHALT)

			# Shoulders
			_add_quad(st, _pt(smp1, -sh1, 0.0), _pt(smp1, -a1, 0.0), _pt(smp2, -a2, 0.0), _pt(smp2, -sh2, 0.0), COL_SHOULDER)
			_add_quad(st, _pt(smp1, a1, 0.0), _pt(smp1, sh1, 0.0), _pt(smp2, sh2, 0.0), _pt(smp2, a2, 0.0), COL_SHOULDER)

			# Footpaths when on ground
			if not elevated:
				_add_quad(st, _pt(smp1, -sh1 - 1.4, 0.05), _pt(smp1, -sh1, 0.05), _pt(smp2, -sh2, 0.05), _pt(smp2, -sh2 - 1.4, 0.05), COL_FOOTPATH)
				_add_quad(st, _pt(smp1, sh1, 0.05), _pt(smp1, sh1 + 1.4, 0.05), _pt(smp2, sh2 + 1.4, 0.05), _pt(smp2, sh2, 0.05), COL_FOOTPATH)

			# Double yellow center line
			_add_quad(st, _pt(smp1, -0.22, 0.025), _pt(smp1, -0.08, 0.025), _pt(smp2, -0.08, 0.025), _pt(smp2, -0.22, 0.025), COL_YELLOW)
			_add_quad(st, _pt(smp1, 0.08, 0.025), _pt(smp1, 0.22, 0.025), _pt(smp2, 0.22, 0.025), _pt(smp2, 0.08, 0.025), COL_YELLOW)

			# Red-and-white racing kerbs on sharp corners & widened bends
			if absf(float(smp1["curvature"])) > 0.0025 or ew1 > 0.15:
				var kcol: Color = COL_KERB_RED if (int(s / 3.0) % 2 == 0) else COL_KERB_WHT
				_add_quad(st, _pt(smp1, -a1 - 0.78, 0.045), _pt(smp1, -a1 - 0.08, 0.045), _pt(smp2, -a2 - 0.08, 0.045), _pt(smp2, -a2 - 0.78, 0.045), kcol)
				_add_quad(st, _pt(smp1, a1 + 0.08, 0.045), _pt(smp1, a1 + 0.78, 0.045), _pt(smp2, a2 + 0.78, 0.045), _pt(smp2, a2 + 0.08, 0.045), kcol)

			# Solid white edge lines
			_add_quad(st, _pt(smp1, -a1 - 0.12, 0.025), _pt(smp1, -a1 + 0.08, 0.025), _pt(smp2, -a2 + 0.08, 0.025), _pt(smp2, -a2 - 0.12, 0.025), COL_LINE)
			_add_quad(st, _pt(smp1, a1 - 0.08, 0.025), _pt(smp1, a1 + 0.12, 0.025), _pt(smp2, a2 + 0.12, 0.025), _pt(smp2, a2 - 0.08, 0.025), COL_LINE)

			# Dashed white lane lines
			if fmod(maxf(s, 0.0), 9.0) < 4.0:
				var ds_end: float = minf(s + 3.0, s2)
				var smpd: Dictionary = tr.sample(ds_end)
				_add_quad(st, _pt(smp1, -3.58, 0.025), _pt(smp1, -3.42, 0.025), _pt(smpd, -3.42, 0.025), _pt(smpd, -3.58, 0.025), COL_LINE)
				_add_quad(st, _pt(smp1, 3.42, 0.025), _pt(smp1, 3.58, 0.025), _pt(smpd, 3.58, 0.025), _pt(smpd, 3.42, 0.025), COL_LINE)

			# Crash barriers / parapets
			var bh: float = 1.15 if elevated else 0.82
			var curv: float = float(smp1["curvature"])
			var is_bend: bool = absf(curv) > 0.0025
			var bcol: Color = COL_CONCRETE if (elevated and not is_bend) else (COL_BARRIER_Y if (is_bend and int(s / 4.0) % 2 == 0) else (COL_BARRIER_K if is_bend else COL_BARRIER))
			for side in [-1.0, 1.0]:
				var bx1: float = side * (sh1 + 0.15)
				var bx1_in: float = side * (sh1 - 0.05)
				var bx2: float = side * (sh2 + 0.15)
				var bx2_in: float = side * (sh2 - 0.05)
				_add_quad(st, _pt(smp1, minf(bx1, bx1_in), bh), _pt(smp1, maxf(bx1, bx1_in), bh), _pt(smp2, maxf(bx2, bx2_in), bh), _pt(smp2, minf(bx2, bx2_in), bh), bcol)
				if side < 0.0:
					_add_quad_raw(st, _pt(smp1, bx1_in, 0.0), _pt(smp1, bx1_in, bh), _pt(smp2, bx2_in, bh), _pt(smp2, bx2_in, 0.0), bcol)
				else:
					_add_quad_raw(st, _pt(smp1, bx1_in, bh), _pt(smp1, bx1_in, 0.0), _pt(smp2, bx2_in, 0.0), _pt(smp2, bx2_in, bh), bcol)

			# Elevated bridge deck underside skirts
			if elevated:
				_add_quad_raw(st, _pt(smp1, -sh1 - 0.2, -0.9), _pt(smp1, -sh1 - 0.2, 0.0), _pt(smp2, -sh2 - 0.2, 0.0), _pt(smp2, -sh2 - 0.2, -0.9), COL_CONCRETE)
				_add_quad_raw(st, _pt(smp1, sh1 + 0.2, 0.0), _pt(smp1, sh1 + 0.2, -0.9), _pt(smp2, sh2 + 0.2, -0.9), _pt(smp2, sh2 + 0.2, 0.0), COL_CONCRETE)

			# Hill hairpin inside rock cliff wall (inside of curve = sign(curv))
			if zone == "hills" and absf(curv) > 0.008:
				var in_side: float = signf(curv)
				var rx1: float = in_side * (sh1 + 2.5)
				var rx2: float = in_side * (sh2 + 2.5)
				if in_side < 0.0:
					_add_quad_raw(st, _pt(smp1, rx1, -1.0), _pt(smp1, rx1, 9.5), _pt(smp2, rx2, 9.5), _pt(smp2, rx2, -1.0), COL_ROCK)
				else:
					_add_quad_raw(st, _pt(smp1, rx1, 9.5), _pt(smp1, rx1, -1.0), _pt(smp2, rx2, -1.0), _pt(smp2, rx2, 9.5), COL_ROCK)

			s = s2

		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = road_mat
		chunk_root.add_child(mi)

		# Pillars & beams batched into 1 MultiMeshInstance3D per elevated chunk
		var pil_xf: Array[Transform3D] = []
		var ps: float = maxf(0.0, s_start)
		while ps < s_end:
			var smp: Dictionary = tr.sample(ps)
			var rp: Vector3 = smp["pos"]
			if rp.y >= 2.5:
				var rright: Vector3 = smp["right"]
				var head: float = float(smp["heading"])
				var clear_ok: bool = true
				for side in [-5.8, 5.8]:
					var ppos := Vector3(rp.x + rright.x * side, 0.0, rp.z + rright.z * side)
					if tr.is_near_other_road(ppos, ps, 14.0, 5.5):
						clear_ok = false
						break
				if clear_ok:
					var rb := Basis(Vector3.UP, -head)
					for side in [-5.8, 5.8]:
						pil_xf.append(Transform3D(rb.scaled(Vector3(1.7, rp.y, 1.7)), Vector3(rp.x + rright.x * side, rp.y * 0.5, rp.z + rright.z * side)))
					pil_xf.append(Transform3D(rb.scaled(Vector3(17.5, 0.9, 1.8)), Vector3(rp.x, rp.y - 0.85, rp.z)))
			ps += 36.0
		if pil_xf.size() > 0:
			var pmm := MultiMesh.new()
			pmm.transform_format = MultiMesh.TRANSFORM_3D
			var ubox := BoxMesh.new()
			ubox.size = Vector3.ONE
			pmm.mesh = ubox
			pmm.instance_count = pil_xf.size()
			for pi in range(pil_xf.size()):
				pmm.set_instance_transform(pi, pil_xf[pi])
			var pmmi := MultiMeshInstance3D.new()
			pmmi.multimesh = pmm
			pmmi.material_override = conc_mat
			pmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk_root.add_child(pmmi)

		# River bridge water plane & cable-stayed towers (6180..7020 m)
		if s_end > 6180.0 and s_start < 7020.0:
			var mid_s: float = clampf((s_start + s_end) * 0.5, 6200.0, 7000.0)
			var msmp: Dictionary = tr.sample(mid_s)
			var mp: Vector3 = msmp["pos"]
			var water := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(260.0, 0.15, 115.0)
			water.mesh = wm
			water.position = Vector3(mp.x, 0.05, mp.z)
			water.rotation.y = -float(msmp["heading"])
			water.material_override = water_mat
			chunk_root.add_child(water)

			# Cable-stayed bridge towers every 200 m
			if int(s_start / 100.0) % 2 == 0:
				var tright: Vector3 = msmp["right"]
				var thead: float = float(msmp["heading"])
				for side in [-10.8, 10.8]:
					var tower := MeshInstance3D.new()
					var tm := BoxMesh.new()
					tm.size = Vector3(1.5, 30.0, 1.8)
					tower.mesh = tm
					tower.position = Vector3(mp.x + tright.x * side, 15.0, mp.z + tright.z * side)
					tower.rotation.y = -thead
					tower.material_override = conc_mat
					chunk_root.add_child(tower)
					# Stay cables sloping from tower top to deck
					for cz in [-28.0, -14.0, 14.0, 28.0]:
						var c_smp: Dictionary = tr.sample(mid_s + cz)
						var deck_pt: Vector3 = _pt(c_smp, side * 0.94, 0.8)
						var top_pt := Vector3(mp.x + tright.x * side, 28.0, mp.z + tright.z * side)
						var cab := MeshInstance3D.new()
						var len_c: float = top_pt.distance_to(deck_pt)
						var cmesh := CylinderMesh.new()
						cmesh.top_radius = 0.09; cmesh.bottom_radius = 0.09; cmesh.height = len_c; cmesh.radial_segments = 5
						cab.mesh = cmesh
						cab.position = (top_pt + deck_pt) * 0.5
						cab.look_at_from_position(cab.position, deck_pt, Vector3.UP)
						cab.rotate_object_local(Vector3.RIGHT, PI * 0.5)
						cab.material_override = cable_mat
						chunk_root.add_child(cab)

		var center_smp: Dictionary = tr.sample(clampf((s_start + s_end) * 0.5, 0.0, tr.total_length))
		chunks.append({"node": chunk_root, "center": center_smp["pos"], "s": (s_start + s_end) * 0.5})
		s_start = s_end

	# Crossing road under first flyover (s = CROSS_ROAD_S)
	if end_limit > Track.CROSS_ROAD_S:
		var csmp: Dictionary = tr.sample(Track.CROSS_ROAD_S)
		var cpos: Vector3 = csmp["pos"]
		var cross := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(160.0, 0.08, 14.0)
		cross.mesh = cbm
		cross.position = Vector3(cpos.x, 0.04, cpos.z)
		cross.rotation.y = -float(csmp["heading"])
		cross.material_override = Materials.solid("#232730", 0.88)
		parent.add_child(cross)

	return chunks
