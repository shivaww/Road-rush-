extends RefCounted

static var _cache: Dictionary = {}


static func _load_tex(key: String, path: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[key] = tex
	return tex


static func solid(hex: String, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var key := "s_%s_%.2f_%.2f" % [hex, rough, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m


static func solid_color(col: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	return solid("#" + col.to_html(false), rough, metal)


static func car_paint(col: Color) -> StandardMaterial3D:
	var key := "paint_" + col.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.16
	m.roughness = 0.28
	m.metallic_specular = 0.42
	m.metallic_specular = 0.22
	_cache[key] = m
	return m


static func glass(hex: String = "#0B1824") -> StandardMaterial3D:
	var key := "glass_" + hex
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = 0.22
	m.roughness = 0.14
	m.metallic_specular = 0.50
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func emissive(hex: String, energy: float = 2.0) -> StandardMaterial3D:
	var key := "e_%s_%.2f" % [hex, energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = energy
	m.roughness = 0.22
	_cache[key] = m
	return m


static func vertex_color(rough: float = 0.66, metal: float = 0.10) -> StandardMaterial3D:
	var key := "vc_%.2f_%.2f" % [rough, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m


static func vertex_color_tinted(tint: Color, rough: float = 0.42, metal: float = 0.30) -> StandardMaterial3D:
	var key := "vct_%s_%.2f_%.2f" % [tint.to_html(false), rough, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.22
	_cache[key] = m
	return m


static func vertex_color_foliage() -> StandardMaterial3D:
	if _cache.has("vc_foliage"):
		return _cache["vc_foliage"]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.86
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache["vc_foliage"] = m
	return m


static func tree_card_material() -> StandardMaterial3D:
	if _cache.has("tree_card"):
		return _cache["tree_card"]
	var m := StandardMaterial3D.new()
	var tex := _load_tex("_tree_card_tex", "res://assets/textures/tree_card.png")
	if tex != null:
		m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.90
	m.metallic = 0.0
	_cache["tree_card"] = m
	return m


static func road_vertex_color() -> StandardMaterial3D:
	if _cache.has("road_vc"):
		return _cache["road_vc"]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.90
	m.metallic = 0.0
	m.metallic_specular = 0.14
	var alb_tex := _load_tex("_asphalt_alb_tex", "res://assets/textures/asphalt_albedo.png")
	if alb_tex != null:
		m.albedo_texture = alb_tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.06, 0.06, 0.06)
	_cache["road_vc"] = m
	return m


static func wet_showroom_floor() -> StandardMaterial3D:
	if _cache.has("wet_floor"):
		return _cache["wet_floor"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#1A1F28")
	m.metallic = 0.18
	m.roughness = 0.20
	m.clearcoat_enabled = true
	m.clearcoat = 0.92
	m.clearcoat_roughness = 0.05
	var norm_tex := _load_tex("_asphalt_norm_tex", "res://assets/textures/asphalt_normal.png")
	if norm_tex != null:
		m.normal_enabled = true
		m.normal_texture = norm_tex
		m.normal_scale = 0.25
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_cache["wet_floor"] = m
	return m


static func blob_shadow() -> StandardMaterial3D:
	if _cache.has("blob"):
		return _cache["blob"]
	var m := StandardMaterial3D.new()
	var tex := _load_tex("_car_shadow_tex", "res://assets/textures/car_shadow.png")
	if tex != null:
		m.albedo_texture = tex
	else:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.72), Color(0.0, 0.0, 0.0, 0.36), Color(0.0, 0.0, 0.0, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(0.5, 0.0)
		m.albedo_texture = gtex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_cache["blob"] = m
	return m


static func motion_streak_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex := _load_tex("_motion_streak_tex", "res://assets/textures/motion_streaks.png")
	if tex != null:
		m.albedo_texture = tex
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func glb_library(paint_col: Color = Color("#A8141B"), tail_mat: StandardMaterial3D = null, vcol_mat: StandardMaterial3D = null) -> Dictionary:
	return {
		"paint": car_paint(paint_col),
		"glass": glass("#0B1824"),
		"tyre": solid("#121418", 0.92, 0.03),
		"trim": solid("#171A20", 0.48, 0.28),
		"chrome": solid("#CFD6DF", 0.14, 0.94),
		"lamp_head": emissive("#FFF4D2", 2.8),
		"lamp_tail": tail_mat if tail_mat != null else emissive("#E61622", 1.8),
		"vcol": vcol_mat if vcol_mat != null else vertex_color(0.64, 0.10),
		"vcol_foliage": vertex_color_foliage(),
	}


static func apply_materials(root: Node, library: Dictionary) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for i in range(mesh_node.mesh.get_surface_count()):
			var source: Material = mesh_node.mesh.surface_get_material(i)
			if source != null and library.has(source.resource_name):
				mesh_node.set_surface_override_material(i, library[source.resource_name])


static func vertex_color_road() -> StandardMaterial3D:
	return road_vertex_color()


static func brick_ramp() -> StandardMaterial3D:
	if _cache.has("brick_ramp"):
		return _cache["brick_ramp"]
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var mortar := Color("#787268")
	var brick := Color("#8A4E3A")
	for y in range(64):
		var row: int = y / 16
		var offset: int = 16 if (row % 2 == 1) else 0
		for x in range(64):
			var is_m: bool = (y % 16) < 2 or ((x + offset) % 32) < 2
			img.set_pixel(x, y, mortar if is_m else brick)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.4, 0.4, 0.4)
	m.roughness = 0.92
	_cache["brick_ramp"] = m
	return m


static func textured(key: String, path: String, rough: float = 0.85, unshaded: bool = false) -> StandardMaterial3D:
	var ckey := "tex_" + key
	if _cache.has(ckey):
		return _cache[ckey]
	var m := StandardMaterial3D.new()
	var tex := _load_tex("_t_" + key, path)
	if tex != null:
		m.albedo_texture = tex
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_specular = 0.15
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[ckey] = m
	return m
