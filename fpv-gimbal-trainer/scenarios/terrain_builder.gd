class_name TerrainBuilder
extends RefCounted
## Builds a terrain mesh from a height Callable(x, z) -> float.

## Heights of the last terrain built (for the grass): {heights, w, h, x0, z0, cell}.
static var last_info := {}


## The heights of `info` as a float texture (one texel per vertex) and its frame for the shaders:
## uv = (xz - (x0, z0)) * inverse size + half a texel.
static func height_texture(info: Dictionary) -> ImageTexture:
	var img := Image.create_from_data(int(info.w), int(info.h), false, Image.FORMAT_RF, info.heights.to_byte_array())
	return ImageTexture.create_from_image(img)


static func build(height: Callable, x_half: float, z_min: float, z_max: float, cell: float,
		uv_scale := 24.0) -> ArrayMesh:
	var nx := int(2.0 * x_half / cell)
	var nz := int((z_max - z_min) / cell)
	var w := nx + 1
	var heights := PackedFloat32Array()
	heights.resize(w * (nz + 1))
	for iz in nz + 1:
		BuildPulse.beat()
		for ix in w:
			heights[iz * w + ix] = float(height.call(-x_half + ix * cell, z_min + iz * cell))
	last_info = {"heights": heights, "w": w, "h": nz + 1, "x0": -x_half, "z0": z_min, "cell": cell}

	# The grid: one vertex per height (normal from the neighbours), two triangles per cell, indexed.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(w * (nz + 1))
	normals.resize(w * (nz + 1))
	uvs.resize(w * (nz + 1))
	for cz in nz + 1:
		BuildPulse.beat()
		for cx in w:
			var x := -x_half + cx * cell
			var z := z_min + cz * cell
			var dx := (_h(heights, nx, nz, cx + 1, cz) - _h(heights, nx, nz, cx - 1, cz)) / (2.0 * cell)
			var dz := (_h(heights, nx, nz, cx, cz + 1) - _h(heights, nx, nz, cx, cz - 1)) / (2.0 * cell)
			var k := cz * w + cx
			verts[k] = Vector3(x, heights[k], z)
			normals[k] = Vector3(-dx, 1.0, -dz).normalized()
			uvs[k] = Vector2(x, z) / uv_scale
	var idx := PackedInt32Array()
	idx.resize(nx * nz * 6)
	var j := 0
	for iz in nz:
		BuildPulse.beat()
		for ix in nx:
			# clockwise seen from above: (v00, v10, v01) and (v10, v11, v01)
			var v00 := iz * w + ix
			idx[j] = v00
			idx[j + 1] = v00 + 1
			idx[j + 2] = v00 + w
			idx[j + 3] = v00 + 1
			idx[j + 4] = v00 + w + 1
			idx[j + 5] = v00 + w
			j += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# skirt: a band hanging 8 m down from the border, so no gap shows where the far terrain meets this one
	var border := []
	for ix in nx + 1:
		border.append(Vector2i(ix, 0))
	for iz in range(1, nz + 1):
		border.append(Vector2i(nx, iz))
	for ix in range(nx - 1, -1, -1):
		border.append(Vector2i(ix, nz))
	for iz in range(nz - 1, -1, -1):
		border.append(Vector2i(0, iz))
	var mid := Vector2(0.0, (z_min + z_max) * 0.5)
	for k in border.size() - 1:
		BuildPulse.beat()
		var a: Vector2i = border[k]
		var b: Vector2i = border[k + 1]
		var pa := Vector3(-x_half + a.x * cell, heights[a.y * w + a.x], z_min + a.y * cell)
		var pb := Vector3(-x_half + b.x * cell, heights[b.y * w + b.x], z_min + b.y * cell)
		var out := Vector3((pa.x + pb.x) * 0.5 - mid.x, 0.0, (pa.z + pb.z) * 0.5 - mid.y).normalized()
		for p in [pa, pb, pa - Vector3(0, 8, 0), pa - Vector3(0, 8, 0), pb, pb - Vector3(0, 8, 0)]:
			st.set_normal(out)
			st.set_uv(Vector2(p.x, p.z) / uv_scale)
			st.add_vertex(p)
	# the skirt is a second surface of the same mesh (same material: the mesh instance overrides it)
	return st.commit(mesh)


## Height of the last terrain built at (x, z), bilinear between its vertices (NAN outside it).
static func last_height(x: float, z: float) -> float:
	return height_in(last_info, x, z)


## Height at (x, z) of a terrain described by `info` (a copy of last_info), bilinear between its vertices
## (NAN outside it).
static func height_in(info: Dictionary, x: float, z: float) -> float:
	if info.is_empty():
		return NAN
	var fx := (x - float(info.x0)) / float(info.cell)
	var fz := (z - float(info.z0)) / float(info.cell)
	var w := int(info.w)
	var h := int(info.h)
	if fx < 0.0 or fz < 0.0 or fx > w - 1 or fz > h - 1:
		return NAN
	var ix := mini(int(fx), w - 2)
	var iz := mini(int(fz), h - 2)
	var tx := fx - ix
	var tz := fz - iz
	var hs: PackedFloat32Array = info.heights
	var a := lerpf(hs[iz * w + ix], hs[iz * w + ix + 1], tx)
	var b := lerpf(hs[(iz + 1) * w + ix], hs[(iz + 1) * w + ix + 1], tx)
	return lerpf(a, b, tz)


static func _h(heights: PackedFloat32Array, nx: int, nz: int, ix: int, iz: int) -> float:
	return heights[clampi(iz, 0, nz) * (nx + 1) + clampi(ix, 0, nx)]


## Noise-tinted ground material with fine relief.
static func make_material(dark: Color, light: Color, relief := 0.8, tex_freq := 0.03) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = tex_freq
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.set_color(0, dark)
	ramp.set_color(1, light)
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.color_ramp = ramp
	tex.seamless = true
	tex.width = 512
	tex.height = 512

	var bump := FastNoiseLite.new()
	bump.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bump.frequency = 0.09
	bump.fractal_octaves = 4
	var ntex := NoiseTexture2D.new()
	ntex.noise = bump
	ntex.as_normal_map = true
	ntex.bump_strength = 8.0
	ntex.seamless = true
	ntex.width = 1024
	ntex.height = 1024

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.normal_enabled = true
	mat.normal_texture = ntex
	mat.normal_scale = relief
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
