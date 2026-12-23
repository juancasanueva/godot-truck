class_name Materials
extends RefCounted
## Loads the baked and scanned skins as shared materials. For the main thread only: the store has no lock.

static var _made := {}


static func _home() -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		push_error("Materials belong to the main thread")


## A bake from Blender: <path>_color, _orm and _normal.
static func skin(path: String) -> ORMMaterial3D:
	_home()
	if not _made.has(path):
		var m := ORMMaterial3D.new()
		m.albedo_texture = load(path + "_color.webp")
		m.orm_texture = load(path + "_orm.webp")
		m.normal_enabled = true
		m.normal_texture = load(path + "_normal.webp")
		m.ao_light_affect = 0.25
		_made[path] = m
	return _made[path]


## A photographed scan: <path>_diff, _nor_gl and maybe _arm.
static func scan(path: String, tint := Color.WHITE, leaf := false) -> BaseMaterial3D:
	_home()
	var key := path + str(tint)
	if not _made.has(key):
		var m: BaseMaterial3D
		if ResourceLoader.exists(path + "_arm.webp"):
			m = ORMMaterial3D.new()
			m.orm_texture = load(path + "_arm.webp")
		else:
			m = StandardMaterial3D.new()
			m.roughness = 0.88
		m.albedo_texture = load(path + "_diff.webp")
		m.albedo_color = tint
		m.normal_enabled = true
		m.normal_texture = load(path + "_nor_gl.webp")
		m.metallic_specular = 0.3
		if leaf:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.22, 0.26, 0.10)
		_made[key] = m
	return _made[key]


## The same skins and scans with snow lying on whatever faces up.
static func frosted(path: String, tint := Color.WHITE, trodden := 0.0) -> ShaderMaterial:
	_home()
	var key := "frosted " + path + str(tint)
	if not _made.has(key):
		var baked := ResourceLoader.exists(path + "_color.webp")
		var values := {"color": load(path + ("_color.webp" if baked else "_diff.webp")), "bump": load(path + ("_normal.webp" if baked else "_nor_gl.webp")), "tint": tint, "trodden": trodden}
		var orm := path + ("_orm.webp" if baked else "_arm.webp")
		if ResourceLoader.exists(orm):
			values.orm = load(orm)
		_made[key] = shader("res://scenery/frosted.gdshader", values)
	return _made[key]


## The paint of the numbers on the signs.
static func enamel() -> StandardMaterial3D:
	if not _made.has("enamel"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.84, 0.78)
		m.roughness = 0.45
		_made["enamel"] = m
	return _made["enamel"]


static func shader(path: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for name: String in values:
		m.set_shader_parameter(name, values[name])
	return m


## The meshes of a model file by name, with their transforms applied by the file itself.
static func meshes(path: String) -> Dictionary:
	_home()
	if not _made.has(path):
		var found := {}
		var scene: Node = load(path).instantiate()
		for child in scene.find_children("*", "MeshInstance3D", true, false):
			found[String(child.name)] = (child as MeshInstance3D).mesh
		scene.free()
		_made[path] = found
	return _made[path]


## Tileable value noise: four independent octaves in four channels.
static func noise() -> Texture2D:
	if not _made.has("noise"):
		var channels: Array[Image] = []
		for i in 4:
			var n := FastNoiseLite.new()
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.seed = 40 + i
			n.frequency = [0.012, 0.03, 0.02, 0.05][i]
			n.fractal_octaves = 5
			channels.append(n.get_seamless_image(256, 256))
		var bytes := PackedByteArray()
		bytes.resize(256 * 256 * 4)
		for i in 4:
			var source := channels[i].get_data()
			for k in 256 * 256:
				bytes[k * 4 + i] = source[k]
		var image := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
		image.generate_mipmaps()
		_made["noise"] = ImageTexture.create_from_image(image)
	return _made["noise"]
