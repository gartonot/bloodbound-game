@tool
extends Node3D
## The stonework and flagstaffs stay static. Both banners share a fabric mesh.

const Fire = preload("res://lowpoly/brazier_fire.gd")
const Heraldry = preload("res://ui/heraldry.gd")
const IRON := Color("3c2534")
const BRASS := Color("db9050")
const STONE := Color("806071")
const GOLD := Color("ffd083")
const TORCH_X := 3.38
const TORCH_Z := -0.85
const RAIL_Z := -1.55
const BANNER_TOP := 1.766

const FABRIC_SHADER := """
shader_type spatial;
uniform float clock;
uniform float top;
uniform vec3 tint : source_color = vec3(0.66, 0.61, 0.72);

void vertex() {
	// Pin the cloth beneath the loops. The crest and edging use the same
	// displacement as the fabric underneath, independent of their depth.
	float drop = max(top - VERTEX.y - 0.04, 0.0);
	float phase = clock * 2.2 - drop * 4.5 + VERTEX.x * 0.84;
	float ripple = sin(clock * 4.3 - drop * 7.9 + VERTEX.x * 9.5);
	float gust = 0.78 + 0.22 * sin(clock * 0.91 + VERTEX.x * 0.25);
	VERTEX.x += drop * gust * (0.052 * sin(phase) + 0.011 * ripple);
	VERTEX.z += drop * gust * (0.044 * cos(phase) + 0.018 * ripple);
	VERTEX.y += drop * drop * (0.009 * ripple + 0.008 * sin(phase));
}

void fragment() {
	vec3 dye = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		dye = mix(dye / 12.92, pow((dye + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), dye));
	}
	ALBEDO = dye * tint;
	ROUGHNESS = 0.88;
}
"""

var _rng := RandomNumberGenerator.new()
var _mesh := SurfaceTool.new()
var _fabric: ShaderMaterial
var _fires: Array[Fire] = []


func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_fires.clear()
	_rng.seed = 83801
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_paving()
	_parapet()
	for side in [-1, 1]:
		_brazier(side * TORCH_X)
		_flagstaff(side)
	_finish("Bridge")
	_build_banners()
	for side in [-1, 1]:
		var fire := Fire.new()
		fire.name = "FlameLeft" if side < 0 else "FlameRight"
		fire.position = Vector3(side * TORCH_X, 0.487, TORCH_Z)
		add_child(fire)
		fire.build(side)
		_fires.append(fire)


func animate(time: float) -> void:
	if _fabric:
		_fabric.set_shader_parameter("clock", time)
	for fire in _fires:
		fire.animate(time)


func _finish(label: String) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.88
	material.albedo_color = Color(0.66,0.61,0.72)
	_mesh.set_material(material)
	_mesh.index()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = _mesh.commit()
	add_child(part)
	return part

# Clockwise front faces. Normals are shared only within a facet.
func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_mesh.set_color(color)
	_mesh.set_normal((c-a).cross(b-a).normalized())
	_mesh.add_vertex(a)
	_mesh.add_vertex(b)
	_mesh.add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_tri(a, b, c, color)
	_tri(a, c, d, color)


func _stone(x: float, y: float, z: float, w: float, h: float, depth: float,
		color: Color, bevel := 0.012, slope := 0.0) -> void:
	var a := Vector3(x-w/2, y+h-bevel, z-depth/2)
	var b := a + Vector3.RIGHT*w
	var run := Vector3(0, -slope, depth)
	var c := b + run
	var d := a + run
	var down := Vector3.DOWN*(h-bevel)
	var p := a + Vector3(bevel, bevel, bevel)
	var q := b + Vector3(-bevel, bevel, bevel)
	var r := c + Vector3(-bevel, bevel, -bevel)
	var s := d + Vector3(bevel, bevel, -bevel)
	_quad(p, q, r, s, color)
	_quad(d, c, c+down, d+down, color.darkened(0.23))
	_quad(d, d+down, a+down, a, color.darkened(0.14))
	_quad(c, b, b+down, c+down, color.darkened(0.09))
	_quad(a, a+down, b+down, b, color)
	if bevel > 0:
		_quad(s, r, c, d, color.lerp(GOLD, 0.13))
		_quad(s, d, a, p, color.lerp(GOLD, 0.24))
		_quad(r, q, b, c, color.lerp(GOLD, 0.28))
		_quad(p, a, b, q, color.lerp(GOLD, 0.36))


func _paving() -> void:
	_stone(0, -0.22, 0.15, 10.6, 0.16, 3.6, Color("392439"))
	# Slope the foreground towards the camera under the action panels.
	var drop := 0.0
	for row in 22:
		var z := -1.65 + (row+0.5) * 0.45
		var slope := 0.0 if row < 8 else (0.08 if row < 15 else 0.15)
		var x := -5.3 - (row % 2) * 0.34
		while x < 5.3:
			var w := _rng.randf_range(0.49, 0.87)
			var cx := x + w*0.5
			var warmth := exp(-absf(cx)*0.9) * 0.64
			warmth += exp(-absf(absf(cx)-TORCH_X)*2.8-absf(z-TORCH_Z)*1.5) * 0.68
			var tone := Color("997088").lerp(Color("ffb276"), warmth)
			tone = tone.darkened(_rng.randf_range(0.0, 0.16) + clampf(z, 0, 2.4) * 0.14)
			_stone(cx, -0.13-drop, z, w-0.009, _rng.randf_range(0.123, 0.131),
				0.438, tone, 0.019, slope)
			x += w
		drop += slope


func _parapet() -> void:
	for i in range(-13, 14):
		var x := i * 0.39
		var thick := i % 4 == 0
		var tint := STONE.darkened(_rng.randf_range(0, 0.18))
		_stone(x, -0.03, RAIL_Z, 0.387, 0.11, 0.21, tint)
		_stone(x, 0.08, RAIL_Z, 0.18 if thick else 0.09, 0.245, 0.154, tint)
		_stone(x, 0.32, RAIL_Z, 0.386, 0.084, 0.19, tint.lerp(BRASS, 0.12))
		if thick:
			_stone(x, 0.386, RAIL_Z, 0.221, 0.074, 0.226, tint.lerp(BRASS, 0.21))
		for sign_x in [-1, 1]:
			var a := Vector3(x, 0.212, RAIL_Z+0.075)
			var b := Vector3(x+0.166*sign_x, 0.326, RAIL_Z+0.075)
			var c := Vector3(x, 0.326, RAIL_Z+0.075)
			_tri(a, c if sign_x > 0 else b, b if sign_x > 0 else c, tint.darkened(0.26))


# Octagonal rings form flagstaffs, bronze hoops and forged basket rims.
func _ring(base: Vector3, bottom: float, top: float, height: float, color: Color, cap := true) -> void:
	for i in 8:
		var u := Vector3.BACK.rotated(Vector3.UP, TAU*i/8)
		var v := Vector3.BACK.rotated(Vector3.UP, TAU*(i+1)/8)
		var peak := base + Vector3.UP*height
		var tint := color.lerp(BRASS, 0.23 if i in [1, 6] else 0.0)
		_tri(peak+u*top, base+v*bottom, base+u*bottom, tint)
		if top > 0:
			_tri(peak+u*top, peak+v*top, base+v*bottom, tint)
			if cap:
				_tri(peak, peak+v*top, peak+u*top, color)


func _brazier(x: float) -> void:
	_stone(x, -0.02, TORCH_Z, 0.39, 0.095, 0.4, STONE)
	_stone(x, 0.07, TORCH_Z, 0.308, 0.263, 0.32, STONE.lerp(BRASS, 0.22))
	_stone(x, 0.327, TORCH_Z, 0.404, 0.088, 0.39, STONE.lerp(BRASS, 0.31))
	var base := Vector3(x, 0.414, TORCH_Z)
	_ring(base, 0.128, 0.079, 0.033, IRON)
	_ring(base+Vector3.UP*0.033, 0.082, 0.092, 0.012, BRASS)
	_ring(base+Vector3.UP*0.045, 0.094, 0.139, 0.041, Color("652724"))
	_ring(base+Vector3.UP*0.166, 0.196, 0.201, 0.034, IRON, false)
	_ring(base+Vector3.UP*0.2, 0.201, 0.203, 0.009, BRASS, false)
	for i in 8:
		var outward := Vector3.BACK.rotated(Vector3.UP, TAU*i/8)
		var edge := outward.cross(Vector3.UP)*0.021
		var low := base+outward*0.101+Vector3.UP*0.045
		var high := base+outward*0.201+Vector3.UP*0.21
		_quad(high+edge, high-edge, low-edge, low+edge, IRON)
		_ring(high, 0.022, 0, 0.046, IRON)


func _flagstaff(side: int) -> void:
	var x := side*3.71
	var pole := Vector3(x, 0.89, RAIL_Z)
	_stone(x, -0.02, RAIL_Z, 0.285, 0.853, 0.29, STONE)
	_stone(x, 0.83, RAIL_Z, 0.34, 0.08, 0.32, STONE.lerp(BRASS, 0.15))
	_ring(pole, 0.046, 0.035, 1.03, IRON)
	for y in [0.018, 0.34, 0.695, 0.932, 1.0]:
		_ring(pole+Vector3.UP*y, 0.054, 0.05, 0.036, BRASS)
	_ring(pole+Vector3.UP*1.03, 0.041, 0.081, 0.08, IRON)
	_ring(pole+Vector3.UP*1.11, 0.081, 0, 0.12, BRASS)
	var center := x - 0.329*side
	_stone(center, BANNER_TOP+0.026, RAIL_Z, 0.792, 0.052, 0.058, IRON, 0.008)
	for i in [-1, 1]:
		_stone(center+i*0.376, BANNER_TOP+0.015, RAIL_Z, 0.036, 0.077, 0.078, BRASS, 0.008)
	for i in [-3, -1, 1, 3]:
		_stone(center+i*0.077, BANNER_TOP-0.043, RAIL_Z, 0.045, 0.134, 0.084, BRASS, 0.008)


func _build_banners() -> void:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		_banner(side)
	var banners := _finish("Banners")
	var shader := Shader.new()
	shader.code = FABRIC_SHADER
	_fabric = ShaderMaterial.new()
	_fabric.shader = shader
	_fabric.set_shader_parameter("top", BANNER_TOP)
	banners.material_override = _fabric
	banners.extra_cull_margin = 0.1


func _banner(side: int) -> void:
	var center := (3.71 - 0.329) * side
	var color := Color("253b97") if side < 0 else Color("a21e38")
	var origin := Vector3(center, BANNER_TOP, RAIL_Z+0.056)
	var hem := [0.836, 0.651, 0.704, 0.657, 0.844, 0.709, 0.651, 0.698, 0.862]
	for i in 8:
		var u := float(i)/8
		var v := float(i+1)/8
		var a := origin + Vector3((u-0.5)*0.554, 0, 0.021*cos(i*1.67))
		var b := origin + Vector3((v-0.5)*0.554, 0, 0.021*cos((i+1)*1.67))
		var c := b + Vector3(-0.155*side, -hem[i+1], 0.029)
		var d := a + Vector3(-0.155*side, -hem[i], 0.029)
		var tint := color.darkened(0.23 if i in [0, 3, 6] else 0)
		# Horizontal seams give the wind enough vertices for a travelling wave.
		for row in 10:
			var upper := 0.91 * row / 10
			var lower := 0.91 * (row+1) / 10
			_quad(a.lerp(d, upper), b.lerp(c, upper), b.lerp(c, lower), a.lerp(d, lower), tint)
		_quad(a.lerp(d, 0.91), b.lerp(c, 0.91), c, d, BRASS if side < 0 else tint.lightened(0.08))
		var trim := Vector3.BACK*0.006
		_quad(a+trim, b+trim, b+trim+Vector3.DOWN*0.014, a+trim+Vector3.DOWN*0.014, GOLD)
	var badge := origin + Vector3(-0.068*side, -0.366, 0.078)
	for shape in Heraldry.polygons(side > 0):
		_emblem(badge, shape, side)


func _emblem(origin: Vector3, shape: PackedVector2Array, side: int) -> void:
	var indices := Geometry2D.triangulate_polygon(shape)
	var points := PackedVector3Array()
	for p in shape:
		var x := (p.x - 0.5) * 0.36 - side * (p.y - 0.5) * 0.068
		points.append(origin + Vector3(x, (0.5 - p.y) * 0.408, 0))
	for i in range(0, indices.size(), 3):
		_tri(points[indices[i]], points[indices[i+1]], points[indices[i+2]], GOLD)
