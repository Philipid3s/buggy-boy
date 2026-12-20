class_name BuggyVisual
extends Node3D
## « Pebble » : buggy surélevé électrique-rétro, gros arceau et pneus ballon. Visuel seulement ;
## la physique est dans game.gd. L'avant est vers -Z ; l'arrière, côté caméra, est le plus soigné.
## Le transform de ce nœud est réservé à game.gd (position + cap de la piste) ; les rotations
## visuelles (braquage, roulis, tangage, cabriole) vont sur le pivot enfant pour ne pas l'écraser.

## [position du moyeu, rayon, largeur, directrice]
const WHEELS := [
	[Vector3(-0.98, 0.48, -0.98), 0.48, 0.42, true],
	[Vector3(0.98, 0.48, -0.98), 0.48, 0.42, true],
	[Vector3(-1.0, 0.55, 1.0), 0.55, 0.5, false],
	[Vector3(1.0, 0.55, 1.0), 0.55, 0.5, false],
]
const KNOBS := 14

var _pivot: Node3D
var _body: Node3D
var _flag: Node3D
var _wheels: Array[Node3D] = []
var _wheel_angles: Array[float] = []
var _bob := 0.0
var _flutter := 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	_body = Node3D.new()
	_pivot.add_child(_body)

	var paint := Props.mat(Color(1.0, 0.45, 0.08), 0.0, 0.1, 0.45)
	var accent := Props.mat(Color(0.08, 0.7, 0.66), 0.0, 0.1, 0.5)
	var glow := Props.mat(Color(0.2, 0.95, 0.9), 1.4)
	var dark := Props.mat(Color(0.1, 0.1, 0.12))
	var cage := Props.mat(Color(0.16, 0.17, 0.2), 0.0, 0.6, 0.4)
	var metal := Props.mat(Color(0.62, 0.64, 0.68), 0.0, 0.8, 0.35)
	var cream := Props.mat(Color(0.95, 0.92, 0.84))
	var seat := Props.mat(Color(0.2, 0.22, 0.27))
	var suit := Props.mat(Color(0.12, 0.42, 0.75))
	var helmet := Props.mat(Color(1.0, 0.84, 0.18), 0.0, 0.1, 0.3)
	var visor := Props.mat(Color(0.05, 0.07, 0.1), 0.0, 0.7, 0.15)
	var spring := Props.mat(Color(1.0, 0.8, 0.15), 0.0, 0.3, 0.5)
	var head_light := Props.mat(Color(1.0, 0.95, 0.7), 2.0)
	var tail_light := Props.mat(Color(1.0, 0.15, 0.1), 1.6)
	var b := _body

	# --- Châssis et carrosserie ---
	Props.part(b, Props.box(Vector3(1.15, 0.1, 2.7)), dark, Vector3(0, 0.5, 0))
	Props.part(b, Props.box(Vector3(1.25, 0.34, 1.45)), paint, Vector3(0, 0.76, 0.2))
	Props.part(b, Props.box(Vector3(1.29, 0.05, 1.49)), accent, Vector3(0, 0.95, 0.2))
	Props.part(b, Props.box(Vector3(1.05, 0.14, 0.95)), paint, Vector3(0, 0.8, -0.92), Vector3(-10, 0, 0))
	Props.part(b, Props.box(Vector3(0.95, 0.26, 0.25)), paint, Vector3(0, 0.66, -1.45))
	Props.part(b, Props.box(Vector3(0.6, 0.14, 0.04)), dark, Vector3(0, 0.66, -1.58))
	for sx in [-1.0, 1.0]:
		Props.part(b, Props.cyl(0.13, 0.13, 0.1, 12), dark, Vector3(sx * 0.36, 0.86, -1.37), Vector3(90, 0, 0))
		Props.part(b, Props.cyl(0.1, 0.1, 0.11, 12), head_light, Vector3(sx * 0.36, 0.86, -1.39), Vector3(90, 0, 0))
		# Pontons latéraux et marchepieds
		Props.part(b, Props.box(Vector3(0.22, 0.3, 1.05)), accent, Vector3(sx * 0.72, 0.72, 0.25))
		Props.tube(b, Vector3(sx * 0.8, 0.5, -0.45), Vector3(sx * 0.8, 0.5, 0.5), 0.045, metal)
	# Pare-buffle
	Props.tube(b, Vector3(-0.62, 0.52, -1.68), Vector3(0.62, 0.52, -1.68), 0.055, metal)
	Props.tube(b, Vector3(-0.38, 0.95, -1.6), Vector3(0.38, 0.95, -1.6), 0.045, metal)
	for sx in [-1.0, 1.0]:
		Props.tube(b, Vector3(sx * 0.4, 0.5, -1.4), Vector3(sx * 0.45, 0.52, -1.68), 0.05, metal)
		Props.tube(b, Vector3(sx * 0.45, 0.52, -1.68), Vector3(sx * 0.38, 0.95, -1.6), 0.045, metal)

	# --- Garde-boue et suspensions ---
	for w in WHEELS:
		var p: Vector3 = w[0]
		var r: float = w[1]
		var top := p.y + r + 0.08
		var sx := signf(p.x)
		Props.part(b, Props.box(Vector3(0.56, 0.05, 0.62)), paint, Vector3(p.x, top, p.z))
		Props.part(b, Props.box(Vector3(0.56, 0.05, 0.3)), paint, Vector3(p.x, top - 0.09, p.z - 0.42), Vector3(-35, 0, 0))
		Props.part(b, Props.box(Vector3(0.56, 0.05, 0.3)), paint, Vector3(p.x, top - 0.09, p.z + 0.42), Vector3(35, 0, 0))
		Props.part(b, Props.box(Vector3(0.4, 0.04, 0.3)), dark, Vector3(sx * 0.68, top - 0.02, p.z))
		Props.tube(b, Vector3(sx * 0.55, 0.52, p.z), Vector3(p.x * 0.88, p.y, p.z), 0.04, metal)
		Props.tube(b, Vector3(sx * 0.5, 0.95, p.z + 0.06), Vector3(p.x * 0.84, p.y + 0.08, p.z), 0.045, spring)

	# --- Arceau ---
	for sx in [-1.0, 1.0]:
		Props.tube(b, Vector3(sx * 0.55, 0.93, 0.55), Vector3(sx * 0.52, 1.86, 0.48), 0.045, cage)
		Props.tube(b, Vector3(sx * 0.5, 0.93, -0.5), Vector3(sx * 0.46, 1.72, -0.08), 0.045, cage)
		Props.tube(b, Vector3(sx * 0.46, 1.72, -0.08), Vector3(sx * 0.52, 1.86, 0.48), 0.045, cage)
		Props.tube(b, Vector3(sx * 0.52, 1.86, 0.48), Vector3(sx * 0.42, 0.95, 1.2), 0.04, cage)
	Props.tube(b, Vector3(-0.52, 1.86, 0.48), Vector3(0.52, 1.86, 0.48), 0.045, cage)
	Props.tube(b, Vector3(-0.46, 1.72, -0.08), Vector3(0.46, 1.72, -0.08), 0.045, cage)
	Props.tube(b, Vector3(-0.55, 1.0, 0.54), Vector3(0.52, 1.82, 0.48), 0.04, cage)

	# --- Siège et pilote ---
	Props.part(b, Props.box(Vector3(0.62, 0.66, 0.12)), seat, Vector3(0, 1.22, 0.47), Vector3(12, 0, 0))
	Props.part(b, Props.box(Vector3(0.3, 0.2, 0.1)), seat, Vector3(0, 1.62, 0.56), Vector3(12, 0, 0))
	Props.part(b, Props.box(Vector3(0.5, 0.48, 0.3)), suit, Vector3(0, 1.2, 0.25), Vector3(8, 0, 0))
	for sx in [-1.0, 1.0]:
		Props.tube(b, Vector3(sx * 0.26, 1.38, 0.22), Vector3(sx * 0.15, 1.18, -0.3), 0.07, suit)
	Props.part(b, Props.sphere(0.25, 0.5, 14), helmet, Vector3(0, 1.62, 0.18))
	Props.part(b, Props.box(Vector3(0.06, 0.05, 0.46)), accent, Vector3(0, 1.865, 0.18))
	Props.part(b, Props.box(Vector3(0.34, 0.13, 0.06)), visor, Vector3(0, 1.64, -0.05))
	Props.part(b, Props.torus(0.1, 0.15, 14), dark, Vector3(0, 1.18, -0.36), Vector3(65, 0, 0))
	Props.tube(b, Vector3(0, 1.16, -0.38), Vector3(0, 0.9, -0.75), 0.03, dark)

	# --- Arrière : bloc moteur électrique à ailettes ---
	Props.part(b, Props.box(Vector3(0.95, 0.42, 0.55)), cage, Vector3(0, 0.82, 1.05))
	for k in 5:
		Props.part(b, Props.box(Vector3(0.85, 0.12, 0.04)), metal, Vector3(0, 1.08, 0.85 + k * 0.1))
	Props.part(b, Props.box(Vector3(0.7, 0.05, 0.02)), glow, Vector3(0, 0.99, 1.33))
	Props.part(b, Props.cyl(0.17, 0.17, 0.03, 18), cream, Vector3(0, 0.76, 1.335), Vector3(90, 0, 0))
	var num := Label3D.new()
	num.text = "7"
	num.font_size = 64
	num.pixel_size = 0.0042
	num.outline_size = 0
	num.modulate = Color(0.1, 0.1, 0.14)
	num.position = Vector3(0, 0.76, 1.355)
	b.add_child(num)
	for sx in [-1.0, 1.0]:
		Props.part(b, Props.box(Vector3(0.16, 0.08, 0.03)), tail_light, Vector3(sx * 0.36, 0.76, 1.335))
		Props.part(b, Props.cyl(0.08, 0.09, 0.42, 10), metal, Vector3(sx * 0.4, 1.12, 1.1), Vector3(-15, 0, 0))
		Props.tube(b, Vector3(sx * 0.3, 1.03, 1.1), Vector3(sx * 0.3, 1.38, 1.25), 0.03, cage)
		Props.part(b, Props.box(Vector3(0.05, 0.26, 0.48)), accent, Vector3(sx * 0.86, 1.36, 1.27))
	# Aileron
	Props.part(b, Props.box(Vector3(1.7, 0.06, 0.42)), paint, Vector3(0, 1.4, 1.27), Vector3(-6, 0, 0))
	Props.part(b, Props.box(Vector3(1.71, 0.066, 0.1)), accent, Vector3(0, 1.41, 1.1), Vector3(-6, 0, 0))

	# --- Antenne et son fanion, qui flotte au vent ---
	var tip := Vector3(0.56, 2.55, 1.32)
	Props.tube(b, Vector3(0.48, 1.0, 1.2), tip, 0.012, dark, 4)
	_flag = Node3D.new()
	_flag.position = tip + Vector3(0, -0.12, 0)
	b.add_child(_flag)
	Props.part(_flag, Props.box(Vector3(0.012, 0.2, 0.36)), Props.mat(Color(1.0, 0.84, 0.18), 0.4), Vector3(0, 0, 0.18))

	# --- Roues ---
	for w in WHEELS:
		_wheels.append(_build_wheel(w[0], w[1], w[2]))
		_wheel_angles.append(0.0)


## Pneu ballon à crampons (on voit la roue tourner), jante claire et moyeu coloré.
func _build_wheel(pos: Vector3, r: float, width: float) -> Node3D:
	var tire := Props.mat(Color(0.09, 0.09, 0.1), 0.0, 0.0, 0.95)
	var rim := Props.mat(Color(0.85, 0.85, 0.82), 0.0, 0.7, 0.35)
	var hub := Props.mat(Color(1.0, 0.45, 0.08), 0.0, 0.1, 0.45)
	var axle := Vector3(0, 0, 90)
	var w := Node3D.new()
	w.position = pos
	_pivot.add_child(w)
	Props.part(w, Props.cyl(r * 0.97, r * 0.97, width * 0.8, 18), tire, Vector3.ZERO, axle)
	for sx in [-1.0, 1.0]:
		Props.part(w, Props.torus(r * 0.55, r * 0.97, 18), tire, Vector3(sx * width * 0.3, 0, 0), axle)
	Props.part(w, Props.cyl(r * 0.58, r * 0.58, width * 0.9, 12), rim, Vector3.ZERO, axle)
	Props.part(w, Props.cyl(r * 0.22, r * 0.22, width * 0.96, 8), hub, Vector3.ZERO, axle)
	for k in KNOBS:
		var a := TAU * k / KNOBS
		var x := width * 0.2 * (1.0 if k % 2 == 0 else -1.0)
		Props.part(w, Props.box(Vector3(width * 0.45, 0.08, 0.13)), tire,
			Vector3(x, cos(a) * r * 0.97, sin(a) * r * 0.97), Vector3(rad_to_deg(a), 0, 0))
	return w


## speed en m/s, steer -1..1, roll et pitch en radians, spin = rotation de cabriole.
func update_visual(delta: float, speed: float, steer: float, roll: float, pitch: float, spin: float, on_ground: bool) -> void:
	# Angles de roulement tenus à part : relire `rotation` après rotate_x passerait par une
	# décomposition d'Euler qui bascule au-delà de 90° et retournerait les roues avant.
	for k in _wheels.size():
		var r: float = WHEELS[k][1]
		_wheel_angles[k] = wrapf(_wheel_angles[k] - speed * delta / r, -PI, PI)
		var yaw := -steer * 0.35 if WHEELS[k][3] else 0.0
		_wheels[k].rotation = Vector3(_wheel_angles[k], yaw, 0.0)
	_bob += delta * (8.0 + speed * 0.3)
	var bob := sin(_bob) * 0.03 * clampf(speed / 20.0, 0.0, 1.0) if on_ground else 0.0
	_body.position.y = bob
	_pivot.rotation = Vector3(pitch, -steer * 0.12 + spin, roll)
	# Le fanion claque plus vite avec la vitesse.
	_flutter += delta * (3.0 + speed * 0.5)
	_flag.rotation.y = sin(_flutter) * lerpf(0.5, 0.15, clampf(speed / 40.0, 0.0, 1.0))
