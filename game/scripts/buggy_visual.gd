class_name BuggyVisual
extends Node3D
## « Pebble » : buggy surélevé à arceau, pneus ballon. Visuel seulement ; la physique est dans game.gd.

var _body: Node3D
var _wheels: Array[Node3D] = []
var _bob := 0.0


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var orange := Props.mat(Color(1.0, 0.48, 0.1))
	var dark := Props.mat(Color(0.12, 0.12, 0.14))
	var cage := Props.mat(Color(0.2, 0.2, 0.25))
	var teal := Props.mat(Color(0.1, 0.8, 0.75), 0.3)
	Props.part(_body, Props.box(Vector3(1.5, 0.4, 2.5)), orange, Vector3(0, 0.75, 0))
	Props.part(_body, Props.prism(Vector3(1.5, 0.35, 0.8), 0.0), orange, Vector3(0, 0.75, -1.5), Vector3(-90, 0, 0))
	Props.part(_body, Props.box(Vector3(1.3, 0.12, 0.5)), Props.mat(Color(1, 0.9, 0.3), 0.6), Vector3(0, 0.98, -1.0))
	# Arceau
	for sx in [-0.6, 0.6]:
		Props.part(_body, Props.box(Vector3(0.1, 1.0, 0.1)), cage, Vector3(sx, 1.4, 0.35))
		Props.part(_body, Props.box(Vector3(0.1, 0.1, 1.1)), cage, Vector3(sx, 1.9, -0.15), Vector3(-12, 0, 0))
	Props.part(_body, Props.box(Vector3(1.3, 0.1, 0.1)), cage, Vector3(0, 1.9, 0.35))
	# Pilote
	Props.part(_body, Props.sphere(0.3, 0.6, 10), teal, Vector3(0, 1.45, 0.05))
	Props.part(_body, Props.box(Vector3(0.36, 0.12, 0.05)), dark, Vector3(0, 1.48, -0.25))
	# Aileron arrière
	Props.part(_body, Props.box(Vector3(1.6, 0.08, 0.4)), Props.mat(Color(0.1, 0.8, 0.75)), Vector3(0, 1.3, 1.25))
	# Roues
	for p in [Vector3(-0.95, 0.5, -0.9), Vector3(0.95, 0.5, -0.9), Vector3(-0.95, 0.5, 0.95), Vector3(0.95, 0.5, 0.95)]:
		var w := Node3D.new()
		w.position = p
		add_child(w)
		Props.part(w, Props.cyl(0.5, 0.5, 0.5, 14), dark, Vector3.ZERO, Vector3(0, 0, 90))
		Props.part(w, Props.cyl(0.22, 0.22, 0.52, 8), Props.mat(Color(0.85, 0.85, 0.8)), Vector3.ZERO, Vector3(0, 0, 90))
		_wheels.append(w)


## speed en m/s, steer -1..1, roll et pitch en radians, spin = rotation de cabriole.
func update_visual(delta: float, speed: float, steer: float, roll: float, pitch: float, spin: float, on_ground: bool) -> void:
	for w in _wheels:
		w.rotate_x(-speed * delta / 0.5)
	for k in 2:
		_wheels[k].rotation.y = -steer * 0.35
	_bob += delta * (8.0 + speed * 0.3)
	var bob := sin(_bob) * 0.03 * clampf(speed / 20.0, 0.0, 1.0) if on_ground else 0.0
	_body.position.y = bob
	rotation = Vector3(pitch, -steer * 0.12 + spin, roll)
