@tool
extends RefCounted
## Rigid pieces in joint space. Each joint gets one flat-shaded, vertex-coloured mesh.
## The rig supplies the pose. X points towards the opponent, Y points up.

const STEEL := Color("a8aac4")
const EDGE := Color("e5e0ed")
const IRON := Color("646582")
const SHADE := Color("3e3d59")
const MAIL := Color("242237")
const GAP := Color("120f20")
const LEATHER := Color("663724")
const GOLD := Color("ffbf55")
const BRASS := Color("b46b30")
const LIGHT := Color("fff0ad")

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _alloy := ShaderMaterial.new()
var _cloth: Color
var _red: bool

static func dress(joints: Dictionary, red: bool) -> ShaderMaterial:
	var forge = new()
	forge._red = red
	forge._cloth = Color("b21635") if red else Color("233ddb")
	forge._alloy.shader = preload("res://lowpoly/armor.gdshader")
	forge._helmet()
	forge._attach(joints.head, "GreatHelm", Vector2(.035,.225), .49)
	forge._cuirass()
	forge._attach(joints.chest, "Cuirass", Vector2(.012,.28), .18)
	forge._belt()
	forge._attach(joints.pelvis, "Fauld")
	for i in 2:
		var suffix := "_%d" % i
		forge._shoulder()
		forge._attach(joints["upper_arm" + suffix], "Pauldron", Vector2(.015,.03), .02)
		forge._forearm()
		forge._attach(joints["forearm" + suffix], "Vambrace", Vector2(-.022,-.09), .33)
		forge._hand()
		forge._attach(joints["hand" + suffix], "Gauntlet")
		forge._thigh()
		forge._attach(joints["thigh" + suffix], "Tasset", Vector2(-.036,-.14), .57 + i*.09)
		forge._shin()
		forge._attach(joints["shin" + suffix], "Greave", Vector2(.036,.014), .73 + i*.08)
		forge._foot()
		forge._attach(joints["foot" + suffix], "Sabaton")
	forge._sword()
	forge._attach(joints.sword, "Longsword")
	return forge._alloy

func _attach(joint: Node3D, label: String, stain := Vector2.ZERO, onset := 2.0) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	# Coordinates are in plate space, so the marks follow the rigid joint through every pose.
	var coordinates := PackedVector2Array()
	var limits := PackedVector2Array()
	for p in _points:
		coordinates.append(Vector2(p.x,p.y) - stain)
		limits.append(Vector2(onset, -1.0 if _red else 1.0))
	data[Mesh.ARRAY_TEX_UV] = coordinates
	data[Mesh.ARRAY_TEX_UV2] = limits
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, _alloy)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	joint.add_child(piece)
	_points.clear()
	_normals.clear()
	_colors.clear()

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	if normal.is_zero_approx():
		return
	# Godot uses clockwise winding for front faces.
	for vertex: Vector3 in [a, c, b]:
		_points.append(vertex)
		_normals.append(normal)
		_colors.append(tint)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(a, b, c, tint)
	_tri(a, c, d, tint.darkened(0.045))

## Profile entries are [height, forward radius, lateral radius, optional forward offset,
## optional peak height at front and back]. Rows are ordered bottom to top.
func _plate(rows: Array, tones: Array, count := 8, tr := Transform3D.IDENTITY) -> void:
	var previous := PackedVector3Array()
	for j in rows.size():
		var row: Array = rows[j]
		var x: float = row[3] if row.size() > 3 else 0.0
		var peak: float = row[4] if row.size() > 4 else 0.0
		var center := tr * Vector3(x, row[0], 0)
		var ring := PackedVector3Array()
		for i in count:
			var angle := TAU * i / count
			ring.append(tr * Vector3(x + row[1]*cos(angle), row[0] + peak*absf(cos(angle)), row[2]*sin(angle)))
		for i in count:
			var k := (i + 1) % count
			if j == 0:
				_tri(center, ring[i], ring[k], tones[0].darkened(0.4))
			else:
				var tint: Color = tones[j - 1]
				if i % 3 == 1:
					tint = tint.darkened(0.10)
				_quad(previous[i], ring[i], ring[k], previous[k], tint)
			if j == rows.size() - 1:
				_tri(center, ring[k], ring[i], tones[-1])
		previous = ring

func _helmet() -> void:
	_plate([[-.008,.17,.155,-.03],[.045,.147,.143,-.029],[.166,.149,.15,-.025],
			[.207,.16,.157,-.015],[.267,.142,.146,-.015],[.325,.086,.10,-.012],[.35,.018,.023,-.012]],
			[IRON, SHADE, GAP, STEEL, IRON, STEEL], 10)
	_plate([[.197,.163,.16,-.015],[.209,.168,.163,-.015],[.219,.163,.16,-.015]], [IRON, EDGE], 10)
	# Flared visor with a folded brow, black sight slit and three vents per cheek.
	for side: int in [-1, 1]:
		var hinge := Vector3(-.033, .200, side*.164)
		var chin := Vector3(.001, .043, side*.150)
		var nose := Vector3(.218, .192, 0)
		var tip := Vector3(.171, .006, 0)
		var outer := Vector3(.130, .191, side*.131)
		var lower := Vector3(.109, .020, side*.111)
		var corner := Vector3(.112, .232, side*.107)
		_quad(chin, lower, outer, hinge, IRON)
		_quad(lower, tip, nose, outer, STEEL)
		_quad(hinge, outer, nose, corner, EDGE)
		_tri(hinge, corner, Vector3(.045,.246,side*.141), STEEL)
		_quad(hinge, outer, outer + Vector3.UP*.013, hinge + Vector3.UP*.013, GOLD)
		_quad(outer, nose, nose + Vector3.UP*.013, outer + Vector3.UP*.013, GOLD)
		_quad(chin, lower, lower + Vector3.DOWN*.012, chin + Vector3.DOWN*.012, BRASS)
		_quad(lower, tip, tip + Vector3.DOWN*.012, lower + Vector3.DOWN*.012, GOLD)
		for idx in 3:
			var offset := Vector3(.004, 0, side*.005)
			# Fit each grille slat to the two faceted visor panels.
			var start := .69 if idx == 0 else (.86 if idx == 1 else .22)
			var end := start + (.11 if idx < 2 else .28)
			var lo := chin.lerp(lower,start) if idx < 2 else lower.lerp(tip,start)
			var hi := hinge.lerp(outer,start) if idx < 2 else outer.lerp(nose,start)
			var lo2 := chin.lerp(lower,end) if idx < 2 else lower.lerp(tip,end)
			var hi2 := hinge.lerp(outer,end) if idx < 2 else outer.lerp(nose,end)
			_quad(lo.lerp(hi,.13)+offset, lo2.lerp(hi2,.13)+offset, lo2.lerp(hi2,.85)+offset, lo.lerp(hi,.85)+offset, GAP)
		var pivot := Transform3D(Basis(Vector3.RIGHT, side*PI*.5), Vector3(.002,.183,side*.164))
		_plate([[0,.028,.028],[.008,.025,.025],[.012,.016,.016],[.015,.01,.01]], [BRASS,GOLD,SHADE], 6, pivot)

func _cuirass() -> void:
	_plate([[.018,.14,.194],[.17,.149,.195],[.31,.181,.213],[.48,.204,.244,.011],
			[.547,.152,.215],[.58,.111,.14]], [MAIL,SHADE,IRON,STEEL,IRON])
	_plate([[.50,.095,.11],[.675,.098,.112]], [MAIL])
	_plate([[.465,.183,.228,0,-.115],[.54,.19,.23,0,-.085],[.586,.177,.209,0,-.05]],
			[_cloth if _red else STEEL, EDGE])
	_plate([[.55,.187,.229,0,-.078],[.59,.178,.205,0,-.063],[.612,.146,.175,0,-.034]],
			[IRON,STEEL])
	_plate([[.594,.164,.2,0,-.055],[.606,.167,.202,0,-.052]], [GOLD])
	if not _red:
		# Folded mantle runs from the cape pin at the nape over the gorget.
		_plate([[.531,.181,.211,-.04],[.557,.203,.238,-.036],[.569,.206,.242,-.035],
				[.602,.197,.212,-.035],[.632,.176,.179,-.035],[.646,.162,.149,-.036]],
				[_cloth.darkened(.4),BRASS,_cloth,_cloth.lightened(.12),_cloth.darkened(.23)],12)
	# Overlapping abdominal lames.
	for j in 3:
		var y := .07 + j*.061
		var r := .148 + j*.010
		_plate([[y,r,.202,0,-.035],[y+.012,r+.009,.207,0,-.035],[y+.081,r-.005,.206,0,-.035]],
				[IRON, _cloth.darkened(.18) if _red else STEEL])

func _belt() -> void:
	_plate([[-.174,.188,.257,0,.046],[-.078,.173,.225],[.021,.166,.212]], [MAIL,SHADE])
	_plate([[-.025,.171,.218],[.041,.17,.216],[.057,.161,.21]], [LEATHER,BRASS])
	_plate([[-.017,.176,.222],[.026,.174,.221]], [LEATHER.darkened(.3)])
	var buckle := Transform3D(Basis(Vector3.FORWARD,PI*.5),Vector3(.16,.012,0))
	_plate([[0,.052,.069],[.023,.048,.064],[.032,.036,.051],[.037,.025,.04]], [BRASS,GOLD,IRON,_cloth], 6, buckle)
	_tabard()

## A two-tone pennon sits diagonally across the outer hip. Its gold motif is
## geometry, so it remains sharp at any resolution without a texture atlas.
func _tabard() -> void:
	var sign_z := -1.0 if _red else 1.0
	var front := Vector3(.716,0,sign_z*.698)
	var across := Vector3(.698,0,-sign_z*.716)
	var down := Vector3(-.22,-1,sign_z*.195)
	var top := Vector3(.148,-.019,sign_z*.159)
	for layer in 2:
		var width := .13 - .022*layer
		var length := .561 - .027*layer
		var origin := top + front*(layer*.005)
		var center := origin + down*length
		var tint := GOLD if layer == 0 else _cloth
		for side: int in [-1,1]:
			var a := origin + across*(width*side*.77)
			var b := origin + across*(width*side) + down*(length - .059)
			_quad(origin, a, b, center, tint if side == 1 else tint.darkened(.21))
	var crest := top + down*.34 + front*.011
	if _red:
		_sigil(crest, across, down, [[-7,-5],[-3,-7],[-4,-10],[0,-7],[1,-3],[4,-8],[8,-8],[5,-5],[8,-5],[4,0],[7,0],[3,3],[1,3],[3,7],[1,10],[0,6],[-3,4],[-6,7],[-8,5],[-6,5],[-4,1],[-7,0],[-7,-3],[-5,-1],[-2,-1],[-2,-4],[-6,-3]])
	else:
		_sigil(crest, across, down, [[0,-11],[3,-6],[1,1],[5,-4],[8,-3],[8,1],[6,-1],[4,0],[2,3],[4,3],[4,4],[1,4],[2,6],[0,9],[-2,6],[-1,4],[-4,4],[-4,3],[-2,3],[-4,0],[-6,-1],[-8,1],[-8,-3],[-5,-4],[-1,1],[-3,-6]])

func _sigil(center: Vector3, across: Vector3, down: Vector3, outline: Array) -> void:
	var polygon := PackedVector2Array()
	var vertices := PackedVector3Array()
	for p in outline:
		polygon.append(Vector2(p[0], p[1]))
		vertices.append(center + across*(p[0]*.009) + down*(p[1]*.01))
	var indices := Geometry2D.triangulate_polygon(polygon)
	for i in range(0,indices.size(),3):
		_tri(vertices[indices[i]], vertices[indices[i+1]], vertices[indices[i+2]], GOLD)

func _shoulder() -> void:
	_plate([[-.352,.073,.077],[-.254,.085,.082],[-.041,.108,.11]], [MAIL,SHADE])
	_plate([[-.242,.106,.108],[-.227,.112,.114],[-.143,.104,.107],[-.048,.081,.092]], [GOLD,STEEL,IRON])
	_plate([[-.153,.139,.141],[-.127,.142,.15],[-.037,.117,.118]], [MAIL,IRON])
	_plate([[-.116,.174,.166,0,.05],[-.095,.178,.173,0,.05],[.032,.154,.149,0,.023],
			[.107,.088,.089],[.158,.012,.014,-.018]], [GOLD,STEEL,IRON,STEEL])
	_plate([[-.094,.179,.174,0,.05],[-.081,.177,.172,0,.05]], [EDGE])

func _forearm() -> void:
	_plate([[-.339,.053,.058],[-.215,.072,.066],[-.037,.087,.082],[.045,.073,.076]], [LEATHER,MAIL,SHADE])
	_plate([[-.12,.095,.101,-.014],[-.024,.113,.12,-.025],[.061,.081,.087,-.025]],
			[IRON,STEEL], 6)
	_plate([[-.286,.067,.071],[-.252,.070,.074],[-.108,.106,.104],[-.075,.111,.109],[-.061,.091,.095]],
			[IRON,STEEL,EDGE,IRON])
	_plate([[-.304,.07,.072],[-.287,.073,.074],[-.271,.07,.073]], [LEATHER,BRASS])

func _hand() -> void:
	var along := Transform3D(Basis(Vector3.FORWARD, PI*.5),Vector3.ZERO)
	_plate([[-.076,.061,.064],[.074,.07,.066]], [MAIL], 8, along)
	for i in 4:
		var x := -.072 + i*.037
		_plate([[x,.071,.068],[x+.006,.076,.077],[x+.029,.075,.076],[x+.035,.066,.068]],
				[IRON,STEEL,IRON],8,along)
	_plate([[-.077,.061,.062,-.018],[-.066,.08,.077,-.012],[-.032,.072,.079,-.009]], [IRON,STEEL])

func _thigh() -> void:
	_plate([[-.5,.084,.087],[-.39,.095,.094],[-.205,.125,.112],[.015,.116,.124]], [MAIL,SHADE,MAIL])
	_plate([[-.307,.138,.141,0,.028],[-.292,.145,.147,0,.028],[-.152,.135,.131],[-.058,.114,.11]],
			[GOLD,STEEL,IRON])
	_plate([[-.198,.157,.148,0,.035],[-.175,.161,.151,0,.035],[-.041,.128,.128],[.004,.107,.107]],
			[BRASS,IRON,STEEL])
	_plate([[-.158,.158,.15,0,.035],[-.132,.151,.145,0,.035]], [LEATHER])

func _shin() -> void:
	_plate([[-.495,.064,.062],[-.34,.078,.069],[-.09,.092,.09],[.047,.081,.08]], [MAIL,SHADE,MAIL])
	_plate([[-.44,.103,.099,0,.033],[-.421,.103,.098,0,.033],[-.355,.078,.078],
			[-.168,.104,.098,-.008],[-.094,.099,.089,-.005]], [GOLD,EDGE,STEEL,IRON], 7)
	_plate([[-.129,.108,.102],[-.091,.111,.103]], [LEATHER])
	_plate([[-.108,.095,.103,.032],[-.013,.139,.126,.043],[.095,.082,.102,.036],[.126,.039,.068,.038]],
			[IRON,STEEL,EDGE],6)

func _foot() -> void:
	_plate([[-.105,.18,.096,.073],[-.081,.183,.103,.074],[-.066,.17,.098,.07]], [GAP,LEATHER])
	_plate([[-.078,.181,.102,.074],[-.041,.176,.1,.072],[.028,.101,.088,.017],[.064,.075,.079]],
			[IRON,STEEL,IRON])
	_plate([[-.084,.096,.089,.174],[-.065,.1,.092,.172],[-.028,.064,.077,.153]], [IRON,EDGE])

func _sword() -> void:
	var along := Transform3D(Basis(Vector3.FORWARD, PI*.5),Vector3.ZERO)
	_plate([[-.21,.024,.024],[.19,.024,.024]], [LEATHER],8,along)
	for i in 12:
		var x := -.187 + i*.031
		_plate([[x,.025,.025],[x+.006,.025,.025]], [BRASS if i%3==0 else MAIL],8,along)
	_plate([[-.247,.025,.025],[-.226,.049,.049],[-.19,.046,.046],[-.17,.023,.023]], [GOLD,BRASS,GOLD],8,along)
	var hilt := Transform3D(Basis.IDENTITY, Vector3(.19,0,0))
	_plate([[-.201,.027,.026],[-.184,.035,.038],[-.159,.024,.026],[0,.03,.035],
			[.159,.024,.026],[.184,.035,.038],[.201,.027,.026]], [GOLD,BRASS,GOLD,GOLD,BRASS,LIGHT], 6, hilt)
	_plate([[.157,.044,.046],[.194,.052,.05],[.23,.051,.039],[.244,.042,.027]],
			[BRASS,GOLD,LIGHT], 6, along)
	# Lenticular double-edged blade with broad silver bevels, narrow cutting edges and a raised ridge.
	for z in [-1,1]:
		for y in [-1,1]:
			var base := Vector3(.222,0,.025*z)
			var ridge := Vector3(1.196,0,.016*z)
			var bevel := Vector3(.222,.053*y,.006*z)
			var shoulder := Vector3(1.196,.037*y,.004*z)
			var edge := Vector3(.222,.062*y,0)
			var point := Vector3(1.196,.045*y,0)
			var tip := Vector3(1.43,0,0)
			var tint := Color("f3eeff") if y > 0 else Color("acabc9")
			_quad(base, ridge, shoulder, bevel, tint)
			_quad(bevel, shoulder, point, edge, EDGE)
			_tri(ridge, tip, shoulder, tint.lightened(.1))
			_tri(shoulder, tip, point, Color.WHITE)
