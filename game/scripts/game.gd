extends Node3D
## DUSTKICK — boucle de course : contrôle du buggy dans l'espace de la piste (s, x, y),
## collisions par tranche, chrono, checkpoints, score et relance instantanée.

enum State { TITLE, COUNTDOWN, RACING, ENDED }

var track: TrackData
var builder: TrackBuilder
var buggy: BuggyVisual
var cam: Camera3D
var hud: Hud
var title: TitleScreen
var sfx: Sfx
var leg_ends := PackedInt32Array()

var state := State.TITLE
var paused := false
var t_state := 0.0

# État du buggy, dans l'espace de la piste.
var s := 0.0
var x := 0.0
var y := 0.0
var vy := 0.0
var v := 0.0
var high_gear := false
var steer := 0.0
var crash_t := 0.0
var crash_spin := 0.0
var crash_target_x := 0.0
var two_t := 0.0
var two_side := 1.0
var air_t := 0.0
var bounce_cd := 0.0
var shake := 0.0

# Course.
var time_left := 60.0
var score := 0
var leg := 0
var series := {}
var mult := 1
var handled := {}
var last_beep := -1
var best := 0
var fov := 72.0
var autopilot := false   # F4 : pilote de test pour mesurer le rythme (pas une fonction de jeu)
var crashes := 0
var _last_log := -1

# Passage en douceur de la caméra de l'écran titre à la caméra de course.
var _cam_blend := 1.0
var _title_eye := Vector3.ZERO
var _title_look := Vector3.ZERO

# Mesure de l'énergie (F3).
var _crossed: Array[float] = []
var _last_slice := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_setup_world()
	track = TrackGenerator.galets()
	builder = TrackBuilder.new()
	add_child(builder)
	builder.build(track)
	leg_ends = track.leg_ends()
	buggy = BuggyVisual.new()
	add_child(buggy)
	cam = Camera3D.new()
	cam.far = 600.0
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	title = TitleScreen.new()
	add_child(title)
	sfx = Sfx.new()
	add_child(sfx)
	best = _load_best()
	reset_run(true)


# --- Mise en place ----------------------------------------------------------

func _setup_world() -> void:
	# Lumière chaude mais contenue : exposition plus basse, ambiance moins forte et soleil
	# plus rasant, pour que les volumes et les ombres donnent du relief au lieu de tout blanchir.
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.09, 0.3, 0.78)
	sky_mat.sky_horizon_color = Color(0.47, 0.68, 0.92)
	sky_mat.ground_horizon_color = Color(0.72, 0.62, 0.45)
	sky_mat.ground_bottom_color = Color(0.5, 0.42, 0.3)
	sky_mat.sun_angle_max = 12.0
	sky_mat.energy_multiplier = 0.9
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.6, 0.76, 0.93)
	env.fog_depth_begin = 160.0
	env.fog_depth_end = 380.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_hdr_threshold = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.shadow_enabled = true
	sun.shadow_blur = 0.6
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	# Sol de sable qui suit la caméra.
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	ground.mesh = pm
	ground.material_override = Props.mat(Color(0.82, 0.69, 0.47))
	ground.position.y = -0.05
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _setup_input() -> void:
	_action("accelerate", [KEY_UP, KEY_W], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("brake", [KEY_DOWN, KEY_S], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_action("steer_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("steer_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("gear", [KEY_SPACE], [JOY_BUTTON_A], [])
	_action("confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A, JOY_BUTTON_START], [])
	_action("restart", [KEY_R], [JOY_BUTTON_BACK], [])
	_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [])
	_action("to_title", [KEY_T], [], [])
	_action("debug", [KEY_F3], [], [])
	_action("autopilot", [KEY_F4], [], [])


func _action(name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, 0.2)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(name, e)
	for a in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		InputMap.action_add_event(name, e)


# --- Cycle de course --------------------------------------------------------

## Remet la course à zéro, puis lance le compte à rebours ou, avec `to_title`, l'écran titre.
func reset_run(to_title := false) -> void:
	s = 2.0 * Cfg.SLICE_LEN
	x = 0.0
	y = 0.0
	vy = 0.0
	v = 0.0
	high_gear = false
	crash_t = 0.0
	crash_spin = 0.0
	two_t = 0.0
	air_t = 0.0
	bounce_cd = 0.0
	time_left = track.start_time
	score = 0
	leg = 0
	series.clear()
	mult = 1
	handled.clear()
	last_beep = -1
	shake = 0.0
	paused = false
	_crossed.clear()
	_last_slice = -1
	crashes = 0
	builder.reset()
	builder.update_window(int(s / Cfg.SLICE_LEN))
	t_state = 0.0
	hud.clear_center()
	if to_title:
		state = State.TITLE
		hud.visible = false
		title.show_screen(best)
		return
	if state == State.TITLE:
		_cam_blend = 0.0
	state = State.COUNTDOWN
	hud.visible = true
	title.hide_screen()
	hud.flash("3", Color(1, 0.9, 0.2), 0.3)
	sfx.play("beep")
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.TITLE:
		if t_state > 0.3 and (event.is_action_pressed("confirm") or event.is_action_pressed("restart")):
			reset_run()
		return
	if event.is_action_pressed("restart"):
		reset_run()
		return
	if state == State.ENDED and t_state > 0.4:
		if event.is_action_pressed("confirm"):
			reset_run()
		elif event.is_action_pressed("pause"):
			reset_run(true)
		return
	if paused and event.is_action_pressed("to_title"):
		reset_run(true)
		return
	if state != State.ENDED and event.is_action_pressed("pause"):
		paused = not paused
		if paused:
			hud.flash("PAUSE", Color(1, 1, 1), 0.0)
			hud.set_sub("Échap : reprendre   ·   R : recommencer   ·   T : écran titre")
		else:
			hud.clear_center()


func _physics_process(delta: float) -> void:
	# Bascules de test, lues par interrogation pour marcher aussi avec l'entrée simulée du MCP.
	if Input.is_action_just_pressed("debug"):
		hud.debug_label.visible = not hud.debug_label.visible
	if Input.is_action_just_pressed("autopilot"):
		autopilot = not autopilot
		hud.debug_label.visible = hud.debug_label.visible or autopilot
	if paused:
		sfx.engine_on = false
		return
	t_state += delta
	match state:
		State.TITLE:
			pass
		State.COUNTDOWN:
			_countdown()
		State.RACING:
			_drive(delta)
			time_left -= delta
			_time_beeps()
			if time_left <= 0.0:
				time_left = 0.0
				_end_run(false)
		State.ENDED:
			v = move_toward(v, 0.0, 12.0 * delta)
			s = minf(s + v * delta, builder.total_length() - 1.0)
	_update_view(delta)
	_update_hud()


func _countdown() -> void:
	var step := int(t_state / 0.5)
	if step != last_beep and step < 3:
		last_beep = step
		if step > 0:
			hud.flash(str(3 - step), Color(1, 0.9, 0.2), 0.3)
			sfx.play("beep")
	if t_state >= 1.5:
		state = State.RACING
		t_state = 0.0
		last_beep = -1
		hud.flash("GO !", Color(0.3, 1, 0.5), 0.4)
		sfx.play("go")


func _time_beeps() -> void:
	if time_left < 10.0:
		var sec := int(ceil(time_left))
		if sec != last_beep:
			last_beep = sec
			sfx.play("beep", 1.0 if sec > 5 else 1.35)


# --- Pilotage ---------------------------------------------------------------

func _drive(delta: float) -> void:
	var acc := Input.get_action_strength("accelerate")
	var brk := Input.get_action_strength("brake")
	steer = Input.get_axis("steer_left", "steer_right")
	if Input.is_action_just_pressed("gear"):
		high_gear = not high_gear
		sfx.play("gear")
	if autopilot:
		acc = 1.0
		brk = 0.0
		steer = _autopilot_steer()
		if not high_gear and v > 26.0:
			high_gear = true
		elif high_gear and v < 12.0:
			high_gear = false
	bounce_cd = maxf(bounce_cd - delta, 0.0)
	two_t = maxf(two_t - delta, 0.0)

	var s_prev := s
	if crash_t > 0.0:
		crash_t -= delta
		crash_spin += delta * TAU / Cfg.CRASH_TIME
		v = move_toward(v, 0.0, 40.0 * delta)
		x = move_toward(x, crash_target_x, 6.0 * delta)
		s += v * delta
		if crash_t <= 0.0:
			crash_spin = 0.0
		_vertical(delta)
		return

	var vmax := Cfg.VMAX_HIGH if high_gear else Cfg.VMAX_LOW
	if absf(x) > Cfg.ROAD_HALF:
		vmax *= Cfg.OFFROAD_FACTOR
	if v > vmax:
		v = move_toward(v, vmax, Cfg.OVERSPEED_DECEL * delta)
	elif acc > 0.0:
		var a := (Cfg.ACC_HIGH if high_gear else Cfg.ACC_LOW) * acc
		if high_gear:
			a *= clampf(0.3 + v / Cfg.VMAX_LOW, 0.3, 1.0)
		v = minf(v + a * delta, vmax)
	else:
		v = move_toward(v, 0.0, Cfg.COAST * delta)
	if brk > 0.0:
		v = move_toward(v, 0.0, Cfg.BRAKE * brk * delta)

	var grip := 1.0 if y < 0.3 else 0.4
	var lat := steer * Cfg.STEER_SPEED * (0.4 + 0.6 * minf(v / Cfg.VMAX_LOW, 1.0)) * grip
	var cf := builder.curve_at(s) * v * v * Cfg.CENTRIFUGAL * grip
	x = clampf(x + (lat - cf) * delta, -Cfg.OFFROAD_LIMIT, Cfg.OFFROAD_LIMIT)
	_vertical(delta)
	s += v * delta
	_collide(s_prev, s)
	_checkpoints()


## Pilote de test : vise le couloir le moins risqué sur les prochaines tranches,
## attiré par les fanions et les arches, et compense la force centrifuge.
func _autopilot_steer() -> float:
	var cur := int(s / Cfg.SLICE_LEN)
	var best_x := x
	var best_cost := INF
	for lane in range(2, 13):
		var cx := Cfg.lane_x(lane)
		var cost := absf(cx - x) * 0.15
		for k in range(0, 5):
			var i := cur + k
			if i >= track.slice_count():
				break
			var w := 1.0 / (1.0 + k)
			for o in builder.runtime[i]:
				var d := absf(cx - float(o["x"]))
				var reach := float(o["hw"]) + Cfg.HALF_W + 0.4
				var ox := float(o["x"])
				match o["cat"]:
					"hazard", "edge":
						if d < reach:
							cost += 50.0 * w
						elif k <= 1 and ox > minf(x, cx) - reach and ox < maxf(x, cx) + reach:
							cost += 40.0  # le trajet latéral traverserait l'obstacle
					"arch":
						if d > 2.4:
							cost += 50.0 * w
						else:
							cost -= 4.0 * w
					"pickup":
						if not handled.has(o["id"]) and d < 1.2:
							cost -= 3.0 * w
		if cost < best_cost:
			best_cost = cost
			best_x = cx
	var cf := builder.curve_at(s) * v * v * Cfg.CENTRIFUGAL
	var want := (best_x - x) * 2.5 + cf
	return clampf(want / Cfg.STEER_SPEED, -1.0, 1.0)


func _vertical(delta: float) -> void:
	if y > 0.0 or vy > 0.0:
		vy -= Cfg.GRAVITY * delta
		y += vy * delta
		air_t += delta
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			if air_t > 0.5 and crash_t <= 0.0:
				var pts := int(air_t * 10.0) * Cfg.JUMP_POINTS_PER_TENTH
				_add_score(pts, "SAUT +%d" % pts, Color(1, 0.8, 0.3))
			air_t = 0.0
			shake = maxf(shake, 0.25)
			sfx.play("land")


# --- Collisions par tranche -------------------------------------------------

func _collide(sp: float, sn: float) -> void:
	var hw := Cfg.HALF_W_TWO if two_t > 0.0 else Cfg.HALF_W
	var L := Cfg.SLICE_LEN
	var i0 := maxi(int((sp - 2.0) / L), 0)
	var i1 := mini(int((sn + 2.0) / L), track.slice_count() - 1)
	for i in range(i0, i1 + 1):
		var so := (i + 0.5) * L
		var crossing := sp < so and sn >= so
		if crossing:
			_count_crossed(i)
		if not (sp - Cfg.HALF_L < so + 0.4 and sn + Cfg.HALF_L > so - 0.4):
			continue
		var crashed := false
		for o in builder.runtime[i]:
			var id: String = o["id"]
			var dx := absf(x - float(o["x"]))
			var ohw: float = o["hw"]
			match o["cat"]:
				"pickup":
					if not handled.has(id) and dx < ohw + hw and y < 2.6:
						_collect(o)
				"hazard":
					if y < 1.0 and dx < ohw + hw:
						_crash(o, so)
						return
				"edge":
					if y < 1.0 and dx < ohw + hw and bounce_cd <= 0.0:
						_bounce(o)
				"ramp":
					if not handled.has(id) and y < 0.2 and dx < ohw + hw * 0.5:
						handled[id] = true
						vy = 5.0 + v * 0.11
						y = 0.01
						sfx.play("jump")
				"log":
					if not handled.has(id) and y < 0.2:
						handled[id] = true
						vy = 4.2
						y = 0.01
						v *= 0.95
						shake = maxf(shake, 0.15)
						sfx.play("thump")
				"bump":
					if not handled.has(id) and y < 0.2 and dx < ohw + hw * 0.6:
						handled[id] = true
						two_t = Cfg.TWO_WHEELS_TIME
						two_side = 1.0 if x >= float(o["x"]) else -1.0
						sfx.play("thump", 1.3)
				"arch":
					if crossing and not handled.has(id):
						handled[id] = true
						var lx := float(o["x"]) - 3.2
						var rx := float(o["x"]) + 3.2
						if y < 4.3 and (absf(x - lx) < 0.35 + hw or absf(x - rx) < 0.35 + hw):
							_crash(o, so)
							return
						if x > lx and x < rx:
							var pts := Cfg.ARCH_POINTS * mult
							_add_score(pts, "ARCHE +%d" % pts, Color(1, 0.4, 0.8))
							sfx.play("arch")
		if crossing and not crashed and two_t > 0.0:
			_check_squeeze(i)


func _check_squeeze(i: int) -> void:
	var left := -INF
	var right := INF
	for o in builder.runtime[i]:
		if o["cat"] != "hazard":
			continue
		var ox := float(o["x"])
		var ohw := float(o["hw"])
		if ox < x:
			left = maxf(left, ox + ohw)
		else:
			right = minf(right, ox - ohw)
	if left > -INF and right < INF and right - left < 2.0 * Cfg.HALF_W:
		_add_score(Cfg.SQUEEZE_POINTS, "FAUFILAGE ! +%d" % Cfg.SQUEEZE_POINTS, Color(0.4, 1, 1))
		sfx.play("squeeze")


func _collect(o: Dictionary) -> void:
	handled[o["id"]] = true
	builder.take(o["id"])
	if o["kind"] == "hourglass":
		time_left += Cfg.HOURGLASS_SECONDS
		_popup("+3 s", Color(0.3, 1, 1))
		sfx.play("hourglass")
		return
	var col: String = o["color"]
	series[col] = true
	_add_score(Cfg.PENNANT_POINTS, "+%d" % Cfg.PENNANT_POINTS, Cfg.COLORS.get(col, Color.WHITE))
	sfx.play("pickup", pow(2.0, (series.size() - 1) * 2.0 / 12.0))
	if series.size() == Cfg.PENNANT_COLORS.size():
		series.clear()
		mult = mini(mult + 1, Cfg.MAX_MULT)
		score += Cfg.RAINBOW_POINTS
		hud.flash("ARC-EN-CIEL !", Color(1, 0.5, 0.9), 0.5, 110)
		hud.set_sub("+%d   ·   ARCHES ×%d" % [Cfg.RAINBOW_POINTS, mult])
		get_tree().create_timer(0.9).timeout.connect(func(): if state == State.RACING: hud.set_sub(""))
		sfx.play("rainbow")


func _crash(o: Dictionary, so: float) -> void:
	crash_t = Cfg.CRASH_TIME
	crash_spin = 0.0
	v = minf(v, 6.0)
	s = so - 0.4 - Cfg.HALF_L - 0.05
	var ox := float(o["x"])
	var ohw := float(o["hw"])
	if o["cat"] == "arch":
		var lx := ox - 3.2
		var rx := ox + 3.2
		var post := lx if absf(x - lx) < absf(x - rx) else rx
		ox = post
		ohw = 0.35
	var side := 1.0 if x >= ox else -1.0
	crash_target_x = clampf(ox + side * (ohw + Cfg.HALF_W + 0.3), -Cfg.ROAD_HALF, Cfg.ROAD_HALF)
	if absf(crash_target_x - ox) < ohw + Cfg.HALF_W:
		crash_target_x = ox - side * (ohw + Cfg.HALF_W + 0.3)
	series.clear()
	two_t = 0.0
	shake = 0.7
	crashes += 1
	if autopilot:
		print("[choc] %s slice=%d ox=%.2f x=%.2f cible=%.2f s=%.1f" % [o["kind"], o["slice"], float(o["x"]), x, crash_target_x, s])
	sfx.play("crash")


func _bounce(o: Dictionary) -> void:
	bounce_cd = 0.35
	var ox := float(o["x"])
	var toward_center := -signf(ox) if ox != 0.0 else 1.0
	x = ox + toward_center * (float(o["hw"]) + Cfg.HALF_W + 0.15)
	v *= Cfg.BOUNCE_SPEED_KEEP
	shake = maxf(shake, 0.3)
	sfx.play("thump")


func _checkpoints() -> void:
	if leg >= leg_ends.size():
		return
	var end_s := (leg_ends[leg] + 0.5) * Cfg.SLICE_LEN
	if s < end_s:
		return
	if leg < leg_ends.size() - 1:
		var bonus: int = Cfg.LEG_BONUS[mini(leg, Cfg.LEG_BONUS.size() - 1)]
		var secs := float(track.legs[leg]["time_bonus_s"])
		score += bonus
		time_left += secs
		leg += 1
		last_beep = -1
		hud.flash("EXTEND !", Color(0.3, 1, 0.5), 0.6)
		hud.set_sub("+%d s   ·   ÉTAPE +%d" % [int(secs), bonus])
		get_tree().create_timer(1.0).timeout.connect(func(): if state == State.RACING: hud.set_sub(""))
		sfx.play("extend")
	else:
		leg += 1
		_end_run(true)


func _end_run(finished: bool) -> void:
	state = State.ENDED
	t_state = 0.0
	crash_t = 0.0
	crash_spin = 0.0
	sfx.engine_on = false
	var lines := []
	if finished:
		var time_pts := int(ceil(time_left)) * Cfg.TIME_LEFT_POINTS
		score += Cfg.FINISH_BONUS + time_pts
		lines.append("Arrivée  +%d" % Cfg.FINISH_BONUS)
		lines.append("Temps restant %d s  +%d" % [int(ceil(time_left)), time_pts])
		hud.flash("ARRIVÉE !", Color(1, 0.9, 0.2), 0.0)
		sfx.play("extend")
	else:
		hud.flash("TEMPS ÉCOULÉ", Color(1, 0.3, 0.25), 0.0, 130)
		sfx.play("crash")
	var record := score > best
	if record:
		best = score
		_save_best(best)
	lines.append("SCORE  %d%s" % [score, "   NOUVEAU RECORD !" if record else ""])
	lines.append("Record  %d" % best)
	lines.append("")
	lines.append("Entrée / A : rejouer     Échap : écran titre")
	hud.set_sub("\n".join(lines))


# --- Score et effets --------------------------------------------------------

func _add_score(pts: int, text: String, color: Color) -> void:
	score += pts
	_popup(text, color)


func _popup(text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.pixel_size = 0.012
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0.05, 0.05, 0.12)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	add_child(l)
	l.global_position = builder.to_world(s + 7.0, x, 2.2 + y)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3.UP * 2.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


func _count_crossed(i: int) -> void:
	if i == _last_slice:
		return
	_last_slice = i
	var now := Time.get_ticks_msec() / 1000.0
	for k in builder.runtime[i].size():
		_crossed.append(now)


# --- Vue, son et HUD ----------------------------------------------------------

func _update_view(delta: float) -> void:
	builder.update_window(int(s / Cfg.SLICE_LEN))
	builder.animate(delta)
	shake = maxf(shake - delta * 2.0, 0.0)
	var roll := -two_side * 0.42 * minf(two_t * 4.0, 1.0) if two_t > 0.0 else 0.0
	var pitch := clampf(-vy * 0.025, -0.35, 0.35) if y > 0.0 else 0.0
	buggy.global_transform = Transform3D(builder.basis_at(s), builder.to_world(s, x, y))
	buggy.update_visual(delta, v, steer, roll, pitch, crash_spin, y <= 0.0)

	# Lisibilité : caméra assez haute et visée loin, pour voir arriver les obstacles ;
	# le buggy reste dans le tiers bas de l'écran. FOV vertical (Godot), modéré.
	var speed_k := clampf(v / Cfg.VMAX_HIGH, 0.0, 1.0)
	var target_fov := lerpf(Cfg.CAM_FOV_MIN, Cfg.CAM_FOV_MAX, speed_k * speed_k)
	fov = lerpf(fov, target_fov, 1.0 - exp(-4.0 * delta))
	cam.fov = fov
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.35
	var tms := Time.get_ticks_msec()
	var rumble := Vector3(sin(tms * 0.071) * 0.5, sin(tms * 0.053), 0) * 0.035 * speed_k * (1.0 if y <= 0.0 else 0.2)
	var back := lerpf(Cfg.CAM_BACK, Cfg.CAM_BACK - 0.8, speed_k)
	var eye := builder.to_world(s - back, x * 0.85, Cfg.CAM_HEIGHT + y * 0.5) + jitter + rumble
	var look := builder.to_world(s + Cfg.CAM_LOOK_AHEAD, x * 0.5, Cfg.CAM_LOOK_HEIGHT + y * 0.25)
	if state == State.TITLE:
		# Vitrine : la caméra tourne lentement autour du buggy arrêté sur la ligne de départ,
		# visée au-dessus de lui pour le laisser sous le logo.
		var center := builder.to_world(s, x, 0.0)
		var ang := 2.3 + t_state * 0.22
		var off := builder.basis_at(s) * Vector3(sin(ang) * 8.0, 2.6 + sin(t_state * 0.5) * 0.3, cos(ang) * 8.0)
		eye = center + off
		look = center + Vector3.UP * 1.3
		cam.fov = 48.0
		fov = Cfg.CAM_FOV_MIN
		_title_eye = eye
		_title_look = look
	elif _cam_blend < 1.0:
		_cam_blend = minf(_cam_blend + delta / 1.1, 1.0)
		var k := smoothstep(0.0, 1.0, _cam_blend)
		eye = _title_eye.lerp(eye, k)
		look = _title_look.lerp(look, k)
		cam.fov = lerpf(48.0, fov, k)
	cam.look_at_from_position(eye, look, Vector3.UP)
	var ground: Node3D = get_node("Ground")
	ground.global_position = Vector3(eye.x, -0.05, eye.z)

	sfx.engine_on = state == State.COUNTDOWN or state == State.RACING
	var vmax := Cfg.VMAX_HIGH if high_gear else Cfg.VMAX_LOW
	sfx.engine_rpm = clampf(v / vmax, 0.0, 1.0)
	sfx.engine_load = Input.get_action_strength("accelerate")


func _update_hud() -> void:
	hud.set_time(time_left)
	hud.set_score(score)
	hud.set_leg(mini(leg + 1, leg_ends.size()), leg_ends.size())
	hud.set_speed(v * 3.6, high_gear)
	hud.set_series(series, mult)
	if autopilot and state == State.RACING and int(t_state) != _last_log:
		_last_log = int(t_state)
		print("[mesure] t=%d s=%.0f v=%.0fkm/h x=%.1f tranches/s=%.1f objets/s=%d chocs=%d temps=%.1f score=%d etape=%d fps=%d" % [
			_last_log, s, v * 3.6, x, v / Cfg.SLICE_LEN, _crossed.size(), crashes, time_left, score, leg + 1,
			Engine.get_frames_per_second()])
	if hud.debug_label.visible:
		var now := Time.get_ticks_msec() / 1000.0
		while _crossed.size() > 0 and _crossed[0] < now - 1.0:
			_crossed.pop_front()
		hud.debug_label.text = "%d img/s   ·   %.1f tranches/s   ·   %d objets/s   ·   chocs %d%s" % [
			Engine.get_frames_per_second(), v / Cfg.SLICE_LEN, _crossed.size(), crashes,
			"   ·   PILOTE AUTO" if autopilot else ""]


# --- Record local -------------------------------------------------------------

func _load_best() -> int:
	var cf := ConfigFile.new()
	if cf.load("user://record.cfg") == OK:
		return int(cf.get_value("galets", "best", 0))
	return 0


func _save_best(value: int) -> void:
	var cf := ConfigFile.new()
	cf.load("user://record.cfg")
	cf.set_value("galets", "best", value)
	cf.save("user://record.cfg")
