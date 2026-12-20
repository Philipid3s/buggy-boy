class_name Props
extends RefCounted
## Objets 3D originaux de DUSTKICK, construits en low-poly à partir de primitives.
## Maillages et matériaux sont mis en cache et partagés.

static var _mats := {}
static var _meshes := {}


static func mat(c: Color, emission := 0.0, metallic := 0.0, roughness := 0.85) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [c.to_html(), emission, metallic, roughness]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = roughness
		m.metallic = metallic
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = emission
		_mats[key] = m
	return _mats[key]


static func _mesh(key: String, maker: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = maker.call()
	return _meshes[key]


static func box(size: Vector3) -> Mesh:
	return _mesh("box%s" % size, func():
		var m := BoxMesh.new()
		m.size = size
		return m)


static func cyl(top: float, bottom: float, h: float, seg := 10) -> Mesh:
	return _mesh("cyl%s,%s,%s,%s" % [top, bottom, h, seg], func():
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		return m)


static func sphere(r: float, h: float, seg := 10) -> Mesh:
	return _mesh("sph%s,%s,%s" % [r, h, seg], func():
		var m := SphereMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = seg
		m.rings = maxi(4, seg / 2)
		return m)


static func prism(size: Vector3, ltr := 0.5) -> Mesh:
	return _mesh("pri%s,%s" % [size, ltr], func():
		var m := PrismMesh.new()
		m.size = size
		m.left_to_right = ltr
		return m)


static func torus(inner: float, outer: float, seg := 16) -> Mesh:
	return _mesh("tor%s,%s,%s" % [inner, outer, seg], func():
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = seg
		m.ring_segments = 8
		return m)


## Tube de rayon `r` tendu de `a` à `b` (arceaux, bras de suspension, antenne).
static func tube(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material, seg := 6) -> MeshInstance3D:
	var d := b - a
	var length := d.length()
	var y := d / length
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y)
	var mi := MeshInstance3D.new()
	mi.mesh = cyl(r, r, 1.0, seg)
	mi.material_override = m
	mi.transform = Transform3D(Basis(x, y * length, z), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


static func part(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3,
		rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Construit un objet de piste. `variant` sert à varier couleurs et formes.
static func build(kind: String, color := "", variant := 0) -> Node3D:
	var n := Node3D.new()
	match kind:
		"pennant":
			var c: Color = Cfg.COLORS.get(color, Color.WHITE)
			var spin := Node3D.new()
			spin.name = "Spin"
			n.add_child(spin)
			part(spin, cyl(0.05, 0.05, 2.0, 6), mat(Color(0.95, 0.95, 0.9)), Vector3(0, 1.0, 0))
			part(spin, prism(Vector3(0.75, 1.0, 0.08)), mat(c, 1.2), Vector3(0.5, 1.6, 0), Vector3(0, 0, -90))
			part(n, cyl(0.7, 0.7, 0.04, 16), mat(c, 0.6), Vector3(0, 0.03, 0))
		"hourglass":
			var spin := Node3D.new()
			spin.name = "Spin"
			n.add_child(spin)
			var c := Color(0.3, 1.0, 1.0)
			part(spin, cyl(0.0, 0.5, 0.7, 10), mat(c, 1.5), Vector3(0, 1.0, 0))
			part(spin, cyl(0.5, 0.0, 0.7, 10), mat(c, 1.5), Vector3(0, 1.7, 0))
			part(spin, cyl(0.55, 0.55, 0.08, 10), mat(Color(1, 0.85, 0.3)), Vector3(0, 2.08, 0))
			part(spin, cyl(0.55, 0.55, 0.08, 10), mat(Color(1, 0.85, 0.3)), Vector3(0, 0.62, 0))
		"rock":
			var c := Color(0.55, 0.5, 0.46) if variant % 2 == 0 else Color(0.62, 0.55, 0.47)
			part(n, sphere(0.85, 1.3, 8), mat(c), Vector3(0, 0.45, 0), Vector3(0, variant * 37, 0), Vector3(1.0, 0.8, 0.9))
			part(n, sphere(0.45, 0.7, 6), mat(c.darkened(0.15)), Vector3(0.45, 0.25, 0.3))
		"crate":
			part(n, box(Vector3(1.3, 1.3, 1.3)), mat(Color(0.75, 0.5, 0.25)), Vector3(0, 0.65, 0), Vector3(0, variant * 23, 0))
			part(n, box(Vector3(1.36, 0.18, 1.36)), mat(Color(0.5, 0.3, 0.12)), Vector3(0, 1.0, 0), Vector3(0, variant * 23, 0))
			part(n, box(Vector3(1.36, 0.18, 1.36)), mat(Color(0.5, 0.3, 0.12)), Vector3(0, 0.3, 0), Vector3(0, variant * 23, 0))
		"wall_wide":
			part(n, box(Vector3(4.6, 1.0, 1.0)), mat(Color(0.86, 0.76, 0.55)), Vector3(0, 0.5, 0))
			for k in 6:
				var c := Color(1, 0.2, 0.2) if k % 2 == 0 else Color(1, 1, 1)
				part(n, box(Vector3(0.78, 0.25, 1.04)), mat(c), Vector3(-1.95 + k * 0.78, 1.1, 0))
		"boat_wide":
			var hull: Color = [Color(0.18, 0.45, 0.8), Color(0.9, 0.35, 0.2), Color(0.2, 0.65, 0.55)][variant % 3]
			part(n, box(Vector3(4.6, 0.9, 1.7)), mat(hull), Vector3(0, 0.55, 0), Vector3(0, 0, 7))
			part(n, box(Vector3(4.2, 0.2, 1.3)), mat(Color(0.95, 0.92, 0.85)), Vector3(0, 1.0, 0), Vector3(0, 0, 7))
			part(n, cyl(0.07, 0.07, 3.0, 6), mat(Color(0.5, 0.35, 0.2)), Vector3(0.4, 2.2, 0), Vector3(0, 0, 7))
		"ramp":
			# Le bord haut est vers l'avant de la piste (-Z local).
			part(n, prism(Vector3(3.4, 1.1, 4.6), 1.0), mat(Color(1.0, 0.55, 0.1)), Vector3(0, 0.55, 0), Vector3(0, 90, 0))
			part(n, box(Vector3(4.7, 0.12, 0.25)), mat(Color(1, 0.95, 0.3), 0.8), Vector3(0, 1.08, -1.62))
		"log":
			part(n, cyl(0.38, 0.38, 20.8, 10), mat(Color(0.45, 0.28, 0.14)), Vector3(0, 0.36, 0), Vector3(0, 0, 90))
			part(n, cyl(0.39, 0.39, 0.1, 10), mat(Color(0.85, 0.7, 0.45)), Vector3(10.4, 0.36, 0), Vector3(0, 0, 90))
			part(n, cyl(0.39, 0.39, 0.1, 10), mat(Color(0.85, 0.7, 0.45)), Vector3(-10.4, 0.36, 0), Vector3(0, 0, 90))
		"bump":
			part(n, sphere(0.8, 0.7, 10), mat(Color(0.8, 0.62, 0.38)), Vector3(0, 0.0, 0))
			part(n, box(Vector3(0.9, 0.06, 0.2)), mat(Color(1, 0.95, 0.3), 0.8), Vector3(0, 0.36, 0))
		"arch":
			var post := mat(Color(1.0, 0.82, 0.2))
			part(n, cyl(0.3, 0.35, 4.8, 10), post, Vector3(-3.2, 2.4, 0))
			part(n, cyl(0.3, 0.35, 4.8, 10), post, Vector3(3.2, 2.4, 0))
			part(n, box(Vector3(7.2, 0.8, 0.8)), mat(Color(1.0, 0.25, 0.65), 0.8), Vector3(0, 4.9, 0))
			for k in 5:
				part(n, sphere(0.28, 0.56, 8), mat(Color(1, 1, 1), 1.0), Vector3(-2.6 + k * 1.3, 5.4, 0))
		"post":
			part(n, cyl(0.12, 0.14, 1.0, 8), mat(Color(0.97, 0.97, 0.95)), Vector3(0, 0.5, 0))
			part(n, cyl(0.13, 0.13, 0.22, 8), mat(Color(1, 0.25, 0.2), 0.4), Vector3(0, 0.95, 0))
		"palm":
			var lean := -8.0 if variant % 2 == 0 else 8.0
			var top := Node3D.new()
			n.add_child(top)
			top.rotation_degrees = Vector3(0, 0, lean)
			part(top, cyl(0.14, 0.24, 5.0, 8), mat(Color(0.55, 0.38, 0.22)), Vector3(0, 2.5, 0))
			for k in 6:
				var leaf := Node3D.new()
				top.add_child(leaf)
				leaf.position = Vector3(0, 5.0, 0)
				leaf.rotation_degrees = Vector3(0, k * 60 + variant * 13, 0)
				part(leaf, box(Vector3(2.4, 0.06, 0.55)), mat(Color(0.18, 0.7, 0.32)), Vector3(1.1, -0.3, 0), Vector3(0, 0, -22))
			part(top, sphere(0.2, 0.4, 6), mat(Color(0.4, 0.28, 0.12)), Vector3(0.2, 4.8, 0.15))
		"hut":
			var walls: Color = [Color(0.95, 0.6, 0.6), Color(0.55, 0.8, 0.95), Color(0.98, 0.9, 0.55), Color(0.6, 0.9, 0.7)][variant % 4]
			part(n, box(Vector3(1.8, 1.9, 1.8)), mat(walls), Vector3(0, 0.95, 0))
			part(n, prism(Vector3(2.2, 0.9, 2.2)), mat(Color(0.95, 0.95, 0.92)), Vector3(0, 2.35, 0))
			part(n, box(Vector3(0.6, 1.1, 0.05)), mat(Color(0.35, 0.25, 0.2)), Vector3(0, 0.55, 0.92))
		"rocks_deco":
			var c := Color(0.6, 0.56, 0.52)
			part(n, sphere(0.7, 1.0, 7), mat(c), Vector3(0, 0.35, 0))
			part(n, sphere(0.5, 0.8, 6), mat(c.lightened(0.1)), Vector3(0.6, 0.25, 0.4))
			part(n, sphere(0.4, 0.6, 6), mat(c.darkened(0.1)), Vector3(-0.5, 0.2, -0.3))
		"banner_start", "banner_checkpoint", "banner_finish":
			var col: Color = {"banner_start": Color(0.2, 0.85, 0.45), "banner_checkpoint": Color(1.0, 0.8, 0.15),
				"banner_finish": Color(1, 1, 1)}[kind]
			var txt: String = {"banner_start": "DÉPART", "banner_checkpoint": "CHECKPOINT", "banner_finish": "ARRIVÉE"}[kind]
			var pole := mat(Color(0.25, 0.25, 0.3))
			part(n, cyl(0.25, 0.3, 7.0, 8), pole, Vector3(-12.6, 3.5, 0))
			part(n, cyl(0.25, 0.3, 7.0, 8), pole, Vector3(12.6, 3.5, 0))
			if kind == "banner_finish":
				for k in 16:
					var c := Color(0.05, 0.05, 0.05) if k % 2 == 0 else Color(1, 1, 1)
					part(n, box(Vector3(25.2 / 16.0, 1.8, 0.3)), mat(c), Vector3(-12.6 + 25.2 / 32.0 + k * 25.2 / 16.0, 6.6, 0))
			else:
				part(n, box(Vector3(25.2, 1.8, 0.3)), mat(col, 0.5), Vector3(0, 6.6, 0))
			var label := Label3D.new()
			label.text = txt
			label.font_size = 160
			label.pixel_size = 0.012
			label.outline_size = 24
			label.modulate = Color(0.1, 0.1, 0.15) if kind != "banner_finish" else Color(1, 0.3, 0.2)
			label.outline_modulate = Color(1, 1, 1)
			label.position = Vector3(0, 6.6, 0.2)
			n.add_child(label)
	return n


## Décor lointain sans collision (palmiers, dunes, phare), pour la sensation de vitesse.
static func build_far(variant: int) -> Node3D:
	var n := Node3D.new()
	match variant % 5:
		0, 1:
			n.add_child(build("palm", "", variant))
			n.scale = Vector3.ONE * (1.2 + (variant % 3) * 0.25)
		2, 3:
			part(n, sphere(9.0, 5.0, 10), mat(Color(0.84, 0.71, 0.49)), Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.6, 1.0, 1.0))
		4:
			part(n, cyl(0.9, 1.4, 12.0, 10), mat(Color(0.9, 0.9, 0.88)), Vector3(0, 6, 0))
			for k in 3:
				part(n, cyl(1.0, 1.15, 1.2, 10), mat(Color(0.95, 0.2, 0.2)), Vector3(0, 2 + k * 3.5, 0))
			part(n, cyl(0.5, 0.8, 1.4, 10), mat(Color(1, 0.95, 0.6), 2.0), Vector3(0, 12.7, 0))
	return n
