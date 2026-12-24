@tool
extends Node3D
## Analytic two-link IK. Both hands follow one rigid sword, feet follow planted targets.
const Armor = preload("res://lowpoly/armor.gd")
const Cape = preload("res://lowpoly/cape.gd")
var joints := {}
var cape := Cape.new()
var red := false
var _last_pin := Vector3.ZERO
var _fatigue := 0.0
var _breath_phase := 0.0
var _armor: ShaderMaterial
var health := 1.0:
	set(value):
		health = clampf(value, 0.0, 1.0)
		if _armor:
			_armor.set_shader_parameter("damage", 1.0 - health)
var guard := 0.0
var charge := 0.0
var kneel := 0.0

func setup(is_red: bool) -> void:
	red = is_red
	rotation.y = PI if red else 0.0
	for key in ["pelvis","chest","head","sword"]:
		_joint(key)
	for i in 2:
		for limb in ["upper_arm","forearm","hand","thigh","shin","foot"]:
			_joint(limb + "_" + str(i))
	_armor = Armor.dress(joints, red)
	_armor.set_shader_parameter("damage", 1.0 - health)
	add_child(cape)
	cape.setup(red)
	for i in 2:
		var contact := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = .24
		disc.bottom_radius = .24
		disc.height = .001
		disc.radial_segments = 12
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.albedo_color = Color(.07,.025,.12,.6)
		disc.material = ink
		contact.mesh = disc
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(contact)
		joints["contact_"+str(i)] = contact

func _joint(key: String) -> void:
	var pivot := Node3D.new()
	pivot.name = key
	add_child(pivot)
	joints[key] = pivot

func _segment(node: Node3D, origin: Vector3, end: Vector3) -> void:
	var y := (origin - end).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	node.transform = Transform3D(Basis(x, y, x.cross(y)), origin)

func _bend(a: Vector3, b: Vector3, pole: Vector3, first: float, second: float) -> Vector3:
	var axis := (b-a).normalized()
	var span := clampf(a.distance_to(b), absf(first-second)+0.001, first+second-0.0001)
	var along := (first*first - second*second + span*span) / (2.0*span)
	var height := sqrt(maxf(0.0, first*first - along*along))
	return a + axis*along + pole.slide(axis).normalized()*height

func _leg(i: int, hip: Vector3, foot: Vector3, side: float) -> void:
	var contact: MeshInstance3D = joints["contact_"+str(i)]
	contact.position = Vector3(foot.x+.06,.004,foot.z)
	contact.scale = Vector3(1,1,.68) * clampf(1.0 - (foot.y-.105)*5.0,.2,1)
	var knee := _bend(hip, foot, Vector3(1,0,side*0.36), .47,.47)
	var suffix := str(i)
	_segment(joints["thigh_"+suffix],hip,knee)
	_segment(joints["shin_"+suffix],knee,foot)
	joints["foot_"+suffix].transform = Transform3D(Basis(Vector3.UP, -side*(.1 if i == 0 else .58)),foot)

func _arm(i: int, shoulder: Vector3, grip: Transform3D, side: float) -> void:
	var hand := grip * Vector3(.093*side,0,0)
	var elbow := _bend(shoulder,hand,Vector3(-.55,-1,side*.58),.33,.32)
	var suffix := str(i)
	_segment(joints["upper_arm_"+suffix],shoulder,elbow)
	_segment(joints["forearm_"+suffix],elbow,hand)
	joints["hand_"+suffix].transform = Transform3D(grip.basis, hand)

func pose(t: float, dt: float, action: String, phase: float, defend: bool, prepare: bool, dead: bool) -> void:
	var target := 1.0 - health
	_fatigue = lerpf(_fatigue, target, 1.0 - exp(-dt*10.0)) if dt > 0 else target
	# Integrate frequency so taking damage cannot jump to another part of a breath.
	_breath_phase = fmod(_breath_phase + dt * (2.65 + 2.15*_fatigue), TAU)
	var breath := sin(_breath_phase + (2.4 if red else 0.0))
	guard = move_toward(guard,float(defend),dt*6)
	if prepare or phase == 0 or phase > .20:
		charge = move_toward(charge,float(prepare),dt*5)
	kneel = move_toward(kneel,float(dead),dt*2.6)
	var heavy := action == "heavy"
	var thrust := action == "medium"
	var attacking := action in ["light","medium","heavy"]
	var p := phase
	# Contact at 45%. The front foot lands before the sword, then pushes off.
	var step := smoothstep(.12,.40,p) - smoothstep(.65,.96,p)
	var drive := smoothstep(.18,.45,p) - smoothstep(.59,.96,p)
	var swing := smoothstep(.25,.49,p) - smoothstep(.54,.94,p)
	var draw := smoothstep(.0,.19,p) - smoothstep(.21,.40,p)
	var hit := smoothstep(.455,.56,p) - smoothstep(.55,.94,p)
	var evade := smoothstep(.19,.42,p) - smoothstep(.57,.96,p)
	# Gather strength for contact and sink back into the resting stance on recovery.
	var effort := maxf(guard, charge)
	if attacking:
		effort = maxf(effort, maxf(draw, drive))
	elif action != "":
		effort = maxf(effort, evade)
	var slump := _fatigue * (1.0 - effort) * (1.0 - kneel)
	breath *= 1.0 - kneel
	var bob := (.012 + .025*slump)*breath - .045*_fatigue - .065*slump
	var lean := .135 + .12*_fatigue + .18*slump + (.02 - .078*slump)*breath
	var x := 0.0
	var lift := 0.0
	var front := Vector3(.38,.105,.16)
	var rear := Vector3(-.38,.105,-.16)
	var angle := (-9.0 if red else 43.0) + breath*(1.8 + 1.7*slump)
	angle -= slump * (17.0 if red else 36.0)
	var grip_offset := Vector3(.373 - .065*slump, -.31 - .055*slump + breath*.01, .015)
	var twist := .46
	var block := maxf(guard,evade if action == "block" else 0.0)
	angle = lerpf(angle,68.0,block)
	grip_offset = grip_offset.lerp(Vector3(.42,-.18,0),block)
	lean -= .11*block
	if attacking or charge > 0:
		var wind := maxf(draw,charge*(1.0-smoothstep(.19,.37,p)))
		angle = lerpf(angle,141.0 if heavy else (5.0 if thrust else 72.0),wind)
		grip_offset = grip_offset.lerp(Vector3(.31,.24,0) if heavy else Vector3(.27,-.21,.12),wind)
		lean -= wind*.15
		bob -= .07*wind
		twist -= .52*wind
	if attacking:
		var reach := 1.05 if thrust else .98
		x = reach*drive - .09*draw
		front.x += reach*step
		front.y += .13*sin(PI*step)
		var follow := smoothstep(.21,.46,p) - smoothstep(.58,.89,p)
		rear.x += (reach-.17)*follow
		rear.y += .085*sin(PI*follow)
		lean += .32*drive
		twist += .18*drive
		bob -= .14*drive
		angle = lerpf(angle, -4.0 if thrust else (-26.0 if heavy else -18.0),swing)
		grip_offset = grip_offset.lerp(Vector3(.495,-.09,0),drive)
		grip_offset.z += sin(PI*swing)*.10
	elif action in ["dodge","hurt","block"]:
		var dodge := action == "dodge"
		var recoil := evade if dodge else hit
		x = -recoil*(.55 if dodge else (.13 if action == "block" else .25))
		lift = sin(PI*recoil)*(.12 if dodge else .035)
		front += Vector3(x if dodge else 0.0,lift,0)
		rear += Vector3(x,lift*.7 + (.0 if dodge else .052*sin(recoil*PI)),0)
		lean -= recoil*(.42 if dodge else .24)
		bob -= .11*recoil
		if not action == "block":
			angle += (24 if dodge else 45)*recoil
			twist -= .3*recoil
	angle = lerpf(angle,-30.0,kneel)
	lean += kneel*.76
	rear.x -= .22*kneel
	var hip := Vector3(x,.902+bob+lift-.44*kneel,0)
	# Lower the pelvis as the stance opens so the back leg never stretches.
	for ankle in [front,rear]:
		var dx: float = absf(ankle.x - hip.x)
		hip.y = minf(hip.y, ankle.y + sqrt(maxf(.01,.937*.937-dx*dx)))
	var trunk := Basis(Vector3.FORWARD,lean) * Basis(Vector3.UP,twist)
	joints.pelvis.transform = Transform3D(Basis(Vector3.FORWARD,kneel*.44) * Basis(Vector3.UP,twist*.6),hip)
	joints.chest.transform = Transform3D(trunk, hip)
	var nod := lean*.38 + kneel*.51 + slump*(.24 - .065*breath)
	joints.head.transform = Transform3D(Basis(Vector3.FORWARD,nod),hip+trunk*Vector3(0,.629,0))
	var shoulders := hip+trunk*Vector3(0,.514,0)
	var arc := smoothstep(40.0,79.0,angle)
	var blade := Basis(Vector3.RIGHT,arc*.96) * Basis(Vector3.BACK,deg_to_rad(angle))
	var grip := Transform3D(blade,shoulders+grip_offset)
	# Project the grip into the shared reach of both arms without separating the hands.
	for pass_index in 2:
		for side: float in [1.0,-1.0]:
			var origin := shoulders + trunk.z*.247*side
			var delta := (grip * Vector3(.093*side,0,0)) - origin
			grip.origin += delta.limit_length(.646) - delta
	joints.sword.transform = grip
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_arm(i, shoulders + trunk.z*.247*side,grip,side)
		_leg(i,hip+Vector3(0,0,.117*side),front if i == 0 else rear,side)
	var pin := shoulders - trunk.x*.125 + trunk.y*.036
	cape.update_cloth(pin,(pin-_last_pin)/dt if dt>0 else Vector3.ZERO,t,dt,trunk)
	_last_pin = pin
