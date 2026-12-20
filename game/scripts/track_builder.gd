class_name TrackBuilder
extends Node3D
## Construit la piste en 3D à partir d'un TrackData : maillage de route (bandes alternées
## pour la sensation de vitesse) et objets construits seulement autour du joueur.

var track: TrackData
var pos := PackedVector3Array()
var head := PackedFloat32Array()
var runtime: Array = []          # par tranche : objets enrichis {id, kind, cat, x, hw, color, lane, span}
var _built := {}                 # index de tranche -> Node3D
var _nodes := {}                 # id d'objet -> Node3D
var _taken := {}                 # id d'objet ramassé -> true
var _objects_root: Node3D


func build(t: TrackData) -> void:
	track = t
	var n := t.slice_count()
	pos.resize(n + 1)
	head.resize(n + 1)
	var p := Vector3.ZERO
	var h := 0.0
	for i in n + 1:
		pos[i] = p
		head[i] = h
		var c := 0
		if i < n:
			c = int(t.slices[i]["curve"])
		p += _forward(h) * Cfg.SLICE_LEN
		h += c * Cfg.CURVE_STEP
	_build_runtime()
	_build_road()
	_objects_root = Node3D.new()
	_objects_root.name = "Objects"
	add_child(_objects_root)


func _build_runtime() -> void:
	runtime.clear()
	for i in track.slice_count():
		var list := []
		var objs: Array = track.slices[i]["objects"]
		for j in objs.size():
			var o: Dictionary = objs[j]
			var kind: String = o["type"]
			var info: Dictionary = Cfg.KINDS[kind]
			var span: int = info["span"]
			var lane: int = int(o["lane"])
			list.append({
				"id": "%d:%d" % [i, j], "slice": i, "kind": kind, "cat": info["cat"],
				"x": Cfg.object_x(lane, span), "hw": float(info["hw"]), "lane": lane,
				"span": span, "color": str(o.get("color", "")),
			})
		runtime.append(list)


static func _forward(h: float) -> Vector3:
	return Vector3(sin(h), 0.0, -cos(h))


static func _right(h: float) -> Vector3:
	return Vector3(cos(h), 0.0, sin(h))


func total_length() -> float:
	return track.slice_count() * Cfg.SLICE_LEN


func curve_at(s: float) -> int:
	var i := clampi(int(s / Cfg.SLICE_LEN), 0, track.slice_count() - 1)
	return int(track.slices[i]["curve"])


func heading_at(s: float) -> float:
	var f := clampf(s / Cfg.SLICE_LEN, 0.0, float(track.slice_count()) - 0.001)
	var i := int(f)
	return lerpf(head[i], head[i + 1], f - i)


## Position monde d'un point (s le long de la piste, x latéral, y hauteur).
func to_world(s: float, x: float, y := 0.0) -> Vector3:
	var f := clampf(s / Cfg.SLICE_LEN, 0.0, float(track.slice_count()) - 0.001)
	var i := int(f)
	var t := f - i
	var h := lerpf(head[i], head[i + 1], t)
	return pos[i].lerp(pos[i + 1], t) + _right(h) * x + Vector3.UP * y


func basis_at(s: float) -> Basis:
	var h := heading_at(s)
	var r := _right(h)
	var fwd := _forward(h)
	return Basis(r, Vector3.UP, -fwd)


# --- Route -------------------------------------------------------------------

func _build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strips := [
		# [x0, x1, couleur A, couleur B]
		# Sable clair autour, piste damée plus foncée et plus chaude : on lit la route d'un coup d'œil.
		[-40.0, -10.9, Color(0.86, 0.74, 0.52), Color(0.83, 0.71, 0.49)],
		[-10.9, -10.4, Color(0.9, 0.2, 0.16), Color(0.92, 0.91, 0.88)],
		[-10.4, 10.4, Color(0.72, 0.53, 0.34), Color(0.67, 0.49, 0.31)],
		[10.4, 10.9, Color(0.9, 0.2, 0.16), Color(0.92, 0.91, 0.88)],
		[10.9, 40.0, Color(0.86, 0.74, 0.52), Color(0.83, 0.71, 0.49)],
	]
	var n := track.slice_count()
	for i in n:
		var r0 := _right(head[i])
		var r1 := _right(head[i + 1])
		# Bandes alternées tous les demi-tranches (4,4 m) : le défilement se lit mieux.
		for half in 2:
			var t0 := half * 0.5
			var t1 := t0 + 0.5
			var p0: Vector3 = pos[i].lerp(pos[i + 1], t0)
			var p1: Vector3 = pos[i].lerp(pos[i + 1], t1)
			var q0: Vector3 = r0.lerp(r1, t0).normalized()
			var q1: Vector3 = r0.lerp(r1, t1).normalized()
			for sdef in strips:
				var c: Color = sdef[2] if (i * 2 + half) % 2 == 0 else sdef[3]
				var a0: Vector3 = p0 + q0 * float(sdef[0])
				var a1: Vector3 = p0 + q0 * float(sdef[1])
				var b0: Vector3 = p1 + q1 * float(sdef[0])
				var b1: Vector3 = p1 + q1 * float(sdef[1])
				for v in [a0, b0, b1, a0, b1, a1]:
					st.set_color(c)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
		# Tirets centraux, une tranche sur deux.
		if i % 2 == 0:
			var c2 := Color(0.97, 0.95, 0.88)
			var a0: Vector3 = pos[i] + r0 * -0.12 + Vector3.UP * 0.01
			var a1: Vector3 = pos[i] + r0 * 0.12 + Vector3.UP * 0.01
			var b0: Vector3 = pos[i].lerp(pos[i + 1], 0.6) + r0 * -0.12 + Vector3.UP * 0.01
			var b1: Vector3 = pos[i].lerp(pos[i + 1], 0.6) + r0 * 0.12 + Vector3.UP * 0.01
			for v in [a0, b0, b1, a0, b1, a1]:
				st.set_color(c2)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- Objets autour du joueur ---------------------------------------------------

func update_window(cur: int) -> void:
	var lo := maxi(cur - Cfg.VIEW_BEHIND, 0)
	var hi := mini(cur + Cfg.VIEW_AHEAD, track.slice_count() - 1)
	for i in _built.keys():
		if i < lo or i > hi:
			_free_slice(i)
	for i in range(lo, hi + 1):
		if not _built.has(i):
			_build_slice(i)


func _build_slice(i: int) -> void:
	var root := Node3D.new()
	var s_center := (i + 0.5) * Cfg.SLICE_LEN
	root.transform = Transform3D(basis_at(s_center), to_world(s_center, 0.0))
	for o in runtime[i]:
		if _taken.has(o["id"]):
			continue
		var node := Props.build(o["kind"], o["color"], i * 7 + int(o["lane"]))
		node.position = Vector3(o["x"], 0, 0)
		var outward := signf(o["x"]) if o["cat"] == "edge" and absf(o["x"]) > 10.5 else 0.0
		node.position.x += outward * 0.4
		root.add_child(node)
		_nodes[o["id"]] = node
	# Décor lointain déterministe, sans collision.
	# Deux rangées de décor : une proche (14-24 m) qui file très vite, une lointaine.
	var hsh := (i * 2654435761) & 0x7fffffff
	for layer in 2:
		var h2 := (hsh >> (layer * 5)) & 0xffff
		if h2 % 100 < (75 if layer == 0 else 45):
			var side := -1.0 if (h2 >> 3) % 2 == 0 else 1.0
			var far := Props.build_far((h2 >> 4) % 23)
			var dist := 14.0 + float((h2 >> 6) % 10) if layer == 0 else 30.0 + float((h2 >> 6) % 45)
			far.position = Vector3(side * dist, 0, 0)
			root.add_child(far)
	_objects_root.add_child(root)
	_built[i] = root


func _free_slice(i: int) -> void:
	var root: Node3D = _built[i]
	for o in runtime[i]:
		_nodes.erase(o["id"])
	root.queue_free()
	_built.erase(i)


func take(id: String) -> void:
	_taken[id] = true
	if _nodes.has(id):
		var node: Node3D = _nodes[id]
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.12)
		tw.tween_callback(node.hide)


func reset() -> void:
	_taken.clear()
	for i in _built.keys():
		_free_slice(i)


## Fait tourner fanions et sabliers visibles.
func animate(delta: float) -> void:
	for node in _nodes.values():
		var spin := (node as Node3D).get_node_or_null("Spin")
		if spin:
			spin.rotate_y(delta * 3.0)
