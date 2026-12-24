class_name GlowTextureFactory
extends RefCounted

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func load_tex(res_path: String) -> Texture2D:
	if _cache.has(res_path):
		return _cache[res_path] as Texture2D
	if ResourceLoader.exists(res_path):
		var loaded := load(res_path)
		if loaded is Texture2D:
			_cache[res_path] = loaded
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null:
			var tex := ImageTexture.create_from_image(img)
			_cache[res_path] = tex
			return tex
	return null


static func make_lit_texture(diffuse_path: String, normal_path: String = "") -> Texture2D:
	var key := "lit::" + diffuse_path + "::" + normal_path
	if _cache.has(key):
		return _cache[key] as Texture2D
	var diff := load_tex(diffuse_path)
	if diff == null:
		return null
	if normal_path == "":
		_cache[key] = diff
		return diff
	var norm := load_tex(normal_path)
	if norm == null:
		_cache[key] = diff
		return diff
	var ct := CanvasTexture.new()
	ct.diffuse_texture = diff
	ct.normal_texture = norm
	_cache[key] = ct
	return ct


static func get_radial_glow(size: int = 128, power: float = 2.4) -> ImageTexture:
	var key := "radial_%d_%.2f" % [size, power]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var dist := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var a := pow(1.0 - dist, power)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_soft_dot(size: int = 48) -> ImageTexture:
	var key := "dot_%d" % size
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var dist := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var core := pow(1.0 - dist, 3.8)
			var halo := pow(1.0 - dist, 1.6) * 0.45
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(core + halo, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_ring_glow(size: int = 128, thickness: float = 0.16) -> ImageTexture:
	var key := "ring_%d_%.2f" % [size, thickness]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var dist := sqrt(dx * dx + dy * dy)
			var ring_d := absf(dist - 0.72) / maxf(thickness, 0.02)
			var a := clampf(1.0 - ring_d, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
