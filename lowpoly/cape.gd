@tool
extends MeshInstance3D
## A shoulder-pinned fan of pleats in fighter coordinates. The caller owns the clock.

# Each point describes the end of a pleat, from the far shoulder to the near one.
# Uneven lengths cut the trailing edge into broad points instead of a straight curtain.
const HEM := [
	Vector3(-0.97, -0.42, -0.45),
	Vector3(-1.11, -0.51, -0.25),
	Vector3(-1.04, -0.61, -0.31),
	Vector3(-1.29, -0.87, -0.07),
	Vector3(-1.08, -0.78, -0.10),
	Vector3(-1.02, -0.91,  0.17),
	Vector3(-0.98, -1.07,  0.08),
	Vector3(-0.82, -1.15,  0.37),
	Vector3(-0.71, -1.04,  0.24),
	Vector3(-0.55, -1.13,  0.40),
]
const ROWS := [0.0, 0.17, 0.38, 0.61, 0.82, 0.984, 1.0]
const BLUE := ["384ed1", "15216e", "334bcc", "212c94", "4656ed", "19217d", "3041bb", "151958", "242b86"]
const RED := ["d52540", "740f27", "be152e", "8e1225", "e62c3f", "770e25", "b91830", "560e20", "93132b"]

var _cloth := ImmediateMesh.new()
var _fabric := StandardMaterial3D.new()
var _colors := PackedColorArray()
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _red := false
var _lag := Vector3.ZERO
var _phase := 0.0


func setup(red: bool) -> void:
	_red = red
	_phase = 2.3 if red else 0.0
	_lag = Vector3.ZERO
	_colors.clear()
	for hex in (RED if red else BLUE):
		_colors.append(Color(hex))
	_points.resize(ROWS.size() * HEM.size())
	_normals.resize(_points.size())
	_fabric.vertex_color_use_as_albedo = true
	_fabric.vertex_color_is_srgb = true
	_fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fabric.roughness = 0.91
	mesh = _cloth


func update_cloth(anchor: Vector3, velocity: Vector3, time: float, delta: float, trunk := Basis.IDENTITY) -> void:
	# Analytic drag for a moving pin, assuming constant velocity over the step.
	# A zero step samples a clean pose, including when scrubbing in the editor.
	if delta <= 0.0:
		_lag = Vector3.ZERO
	else:
		const RESPONSE := 0.16
		var decay := exp(-delta / RESPONSE)
		_lag = (_lag * decay - velocity * RESPONSE * (1.0 - decay)).limit_length(0.32)

	var clock := time * 3.4 + _phase
	for row in ROWS.size():
		var t: float = ROWS[row]
		var wave := clock - t * 5.0
		var lift := sin(PI * t)
		for col in HEM.size():
			var u := float(col) / (HEM.size() - 1)
			var pin := Vector3(-0.015, 0.075 - 0.075 * absf(2.0 * u - 1.0), (u - 0.5) * 0.44)
			if not _red:
				# Follow the seam below the collar from the nape to the near pauldron.
				var near_side := smoothstep(0.32, 1.0, u)
				pin = trunk * Vector3(
					-0.035 + 0.16 * near_side,
					0.054 - 0.082 * near_side + 0.012 * sin(PI * u),
					-0.206 + 0.45 * u)
			var p := pin.lerp(HEM[col], t)
			# Tuck behind the cuirass before opening out into the wind.
			p.x -= 0.105 * lift
			p.y += (u - 0.7) * 0.13 * lift
			var gust := sin(wave + 2.4 * u)
			var flutter := sin(1.82 * wave - 3.6 * u + 0.75)
			p.x += t * (0.052 * gust + 0.025 * flutter)
			p.y += t * (0.092 * gust + 0.037 * flutter)
			p.z += t * (0.062 * cos(wave - 2.0 * u) + 0.028 * flutter)
			p += _lag * (t * t)
			# Keep the near edge behind the rear leg even when recoiling.
			var clearance := -0.48 * t - 0.095 * lift
			if not _red:
				var mantle := 1.0 - smoothstep(0.0, 0.63, t)
				clearance += maxf(0.0, pin.x) * mantle
				p.y -= 0.12 * u * sin(PI * t) * mantle
				p.z += 0.085 * u * sin(PI * t) * mantle
			p.x = minf(p.x, clearance)
			p += anchor
			p.y = maxf(0.035, p.y)
			_points[row * HEM.size() + col] = p
	if not _red:
		_smooth_pleats()
	_draw_folds()


func _smooth_pleats() -> void:
	var width := HEM.size()
	for row in ROWS.size():
		for col in width:
			var i := row * width + col
			var along := _points[mini(i + width, _points.size() - width + col)] - _points[maxi(i - width, col)]
			var across := _points[mini(i + 1, row * width + width - 1)] - _points[maxi(i - 1, row * width)]
			_normals[i] = along.cross(across).normalized()


func _draw_folds() -> void:
	_cloth.clear_surfaces()
	_cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _fabric)
	for row in ROWS.size() - 1:
		for col in HEM.size() - 1:
			var i := row * HEM.size() + col
			var j := i + HEM.size()
			var tint := _colors[col]
			if not _red:
				tint = tint.lerp(Color("2e3faf"), 0.25)
			if row == ROWS.size() - 2:
				tint = Color("efbd69") if col % 2 == 0 else Color("b58043")
			var shade := tint.darkened(0.13 if _red else 0.055)
			if (row + col) % 2 == 0:
				_face(i, i + 1, j, tint)
				_face(i + 1, j + 1, j, shade)
			else:
				_face(i, i + 1, j + 1, shade)
				_face(i, j + 1, j, tint)
	_cloth.surface_end()


func _face(a: int, b: int, c: int, color: Color) -> void:
	var normal := (_points[c] - _points[a]).cross(_points[b] - _points[a]).normalized()
	_cloth.surface_set_color(color)
	for i: int in [a, b, c]:
		var n := normal
		if not _red:
			var smooth_normal := _normals[i]
			if smooth_normal.dot(n) < 0.0:
				smooth_normal = -smooth_normal
			n = n.lerp(smooth_normal, 0.65).normalized()
		_cloth.surface_set_normal(n)
		_cloth.surface_add_vertex(_points[i])
