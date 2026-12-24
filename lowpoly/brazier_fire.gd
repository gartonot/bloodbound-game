@tool
extends MeshInstance3D

const FIRE = preload("res://lowpoly/flame.gdshader")
const SIDES := 6
const LEVELS := [0.0, 0.31, 0.58, 0.81, 1.0]
const RADII := [0.97, 1.0, 0.61, 0.34, 0.0]
var _material := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _phase: float

func build(side: int) -> void:
	_phase = 1.83 if side > 0 else 0.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_material.shader = FIRE
	surface.set_material(_material)
	for i in 9:
		var angle := i * TAU / 8
		var base := Vector3(cos(angle),0,sin(angle)) * .089 if i < 8 else Vector3.ZERO
		var height := .243 + .043 * sin(3.77*i) if i < 8 else .359
		var radius := .062 if i < 8 else .079
		var phase := 2.39 * i
		for j in LEVELS.size()-1:
			for k in SIDES:
				for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
					var row := j+corner.y
					var h: float = LEVELS[row]
					var theta := TAU*(k+corner.x)/SIDES + phase
					var ring := Vector3(cos(theta),0,sin(theta)) * radius * float(RADII[row])
					surface.set_uv(Vector2(phase,h))
					surface.add_vertex(base*(1.0-.43*h) + ring + Vector3.UP*h*height)
	for i in 7:
		for v: Vector3 in [Vector3(-.009,0,0), Vector3(.009,0,0), Vector3(.004,.024,0)]:
			surface.set_uv(Vector2(i*1.618,-1))
			surface.add_vertex(v)
	mesh = surface.commit()
	custom_aabb = AABB(Vector3(-.21,-.01,-.21),Vector3(.42,.66,.42))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.position.y = .18
	_light.light_color = Color("ff952e")
	_light.omni_range = 1.28
	_light.light_specular = .15
	add_child(_light)
	animate(0)

func animate(time: float) -> void:
	var t := time + _phase
	_material.set_shader_parameter("clock", t)
	_light.light_energy = .72 + .046*sin(3.2*t) + .022*sin(5.7*t)
