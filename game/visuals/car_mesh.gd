extends RefCounted

const Materials = preload("res://visuals/materials.gd")
const PLAYER_CAR_GLB: PackedScene = preload("res://assets/models/player_car.glb")
const COCKPIT_GLB: PackedScene = preload("res://assets/models/cockpit.glb")


static func build_player_car(paint_color: Color, tag_text: String = "") -> Node3D:
	var car := Node3D.new()
	car.name = "Car"

	var yaw := Node3D.new()
	yaw.name = "Yaw"
	car.add_child(yaw)

	var tilt := Node3D.new()
	tilt.name = "Tilt"
	yaw.add_child(tilt)

	# Full-width glowing LED tail light material (glows on High preset, brightens on brake)
	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color("#E61622")
	tail_mat.emission_enabled = true
	tail_mat.emission = Color("#FF1A26")
	tail_mat.emission_energy_multiplier = 1.9
	tail_mat.roughness = 0.16
	car.set_meta("tail_mat", tail_mat)

	var glb_root: Node3D = PLAYER_CAR_GLB.instantiate()
	var lib := Materials.glb_library(paint_color, tail_mat)
	Materials.apply_materials(glb_root, lib)

	# Reparent Body into Tilt and each Wheel into Yaw > WheelXX > Spin
	var body_node: Node = glb_root.find_child("Body", true, false)
	if body_node != null:
		body_node.owner = null
		body_node.get_parent().remove_child(body_node)
		tilt.add_child(body_node)

	for wname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w_src: Node3D = glb_root.find_child(wname, true, false) as Node3D
		var holder := Node3D.new()
		holder.name = wname
		var spin := Node3D.new()
		spin.name = "Spin"
		holder.add_child(spin)
		if w_src != null:
			holder.position = w_src.position
			w_src.owner = null
			w_src.get_parent().remove_child(w_src)
			w_src.position = Vector3.ZERO
			spin.add_child(w_src)
		yaw.add_child(holder)

	glb_root.queue_free()

	# Baked soft car-shaped contact shadow (replaces expensive shadow maps)
	var shad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.75, 5.25)
	shad.mesh = qm
	shad.rotation_degrees.x = -90.0
	shad.position = Vector3(0.0, 0.032, 0.0)
	shad.material_override = Materials.blob_shadow()
	shad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(shad)

	# Optional floating name tag for online rivals
	if tag_text != "":
		var lbl := Label3D.new()
		lbl.text = tag_text
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 42
		lbl.outline_size = 8
		lbl.position = Vector3(0, 2.25, 0)
		car.add_child(lbl)

	return car


static func build_cockpit(paint_color: Color) -> Dictionary:
	var inst: Node3D = COCKPIT_GLB.instantiate()
	inst.name = "Cockpit"
	var lib := Materials.glb_library(paint_color)
	Materials.apply_materials(inst, lib)
	inst.visible = false
	var wheel_node: Node3D = inst.find_child("SteeringWheel", true, false) as Node3D
	var needle_node: Node3D = inst.find_child("NeedleSpeed", true, false) as Node3D
	return {
		"root": inst,
		"wheel": wheel_node,
		"needle": needle_node,
	}


static func set_exterior_visible(car: Node3D, visible_now: bool) -> void:
	var yaw: Node = car.get_node_or_null("Yaw")
	if yaw == null:
		return
	var tilt: Node = yaw.get_node_or_null("Tilt")
	if tilt != null:
		var body_node: Node = tilt.get_node_or_null("Body")
		if body_node != null and body_node is Node3D:
			(body_node as Node3D).visible = visible_now
	for wname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wn: Node = yaw.get_node_or_null(wname)
		if wn != null and wn is Node3D:
			(wn as Node3D).visible = visible_now


static func set_braking_lights(car: Node3D, braking: bool) -> void:
	if car.has_meta("tail_mat"):
		var tm: StandardMaterial3D = car.get_meta("tail_mat")
		tm.emission_energy_multiplier = 4.8 if braking else 1.9
		tm.albedo_color = Color("#FF2A36") if braking else Color("#E61622")
