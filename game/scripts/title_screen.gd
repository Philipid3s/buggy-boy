class_name TitleScreen
extends CanvasLayer
## Écran de lancement : logo, invitation à jouer, record et commandes. Le décor 3D derrière
## (caméra qui tourne autour du buggy) est piloté par game.gd. Une seule touche lance la course.

var _root: Control
var _logo: Label
var _prompt: Label
var _record: Label
var _tweens: Array[Tween] = []


static func display_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Impact", "Arial Black", "Segoe UI Black", "Sans-Serif"])
	f.font_weight = 900
	return f


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var font := display_font()

	# Voile sombre en haut et en bas : le texte reste lisible sur le décor clair.
	for top in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(0.03, 0.04, 0.12, 0.7))
		g.set_color(1, Color(0.03, 0.04, 0.12, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0) if top else Vector2(0, 1)
		gt.fill_to = Vector2(0, 1) if top else Vector2(0, 0)
		var veil := TextureRect.new()
		veil.texture = gt
		veil.stretch_mode = TextureRect.STRETCH_SCALE
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(veil)
		if top:
			Hud._place(veil, Control.PRESET_TOP_WIDE, Vector2(0, 0), Vector2(0, 470))
		else:
			Hud._place(veil, Control.PRESET_BOTTOM_WIDE, Vector2(0, -300), Vector2(0, 300))

	_logo = _label(font, 230, Color(1.0, 0.55, 0.1), 30)
	_logo.text = "DUSTKICK"
	_logo.label_settings.shadow_size = 0
	_logo.label_settings.shadow_color = Color(0.02, 0.02, 0.08, 0.6)
	_logo.label_settings.shadow_offset = Vector2(12, 12)
	Hud._place(_logo, Control.PRESET_CENTER_TOP, Vector2(-800, 40), Vector2(1600, 280))
	_logo.pivot_offset = Vector2(800, 140)
	_logo.rotation = deg_to_rad(-4.0)

	var tag := _label(font, 46, Color(0.25, 1.0, 0.92), 10)
	tag.text = "COUPE DE L'ARCHIPEL  ·  BAIE DES GALETS"
	Hud._place(tag, Control.PRESET_CENTER_TOP, Vector2(-800, 318), Vector2(1600, 70))

	_prompt = _label(font, 64, Color(1, 1, 1), 12)
	_prompt.text = "ENTRÉE  /  A   POUR JOUER"
	Hud._place(_prompt, Control.PRESET_CENTER_BOTTOM, Vector2(-800, -250), Vector2(1600, 90))

	_record = _label(null, 36, Color(1.0, 0.9, 0.25), 8)
	Hud._place(_record, Control.PRESET_CENTER_BOTTOM, Vector2(-800, -150), Vector2(1600, 50))

	var keys := _label(null, 26, Color(0.85, 0.9, 1.0), 6)
	keys.text = "← →  diriger     ↑  accélérer     ↓  freiner     Espace  changer de rapport     Échap  pause"
	Hud._place(keys, Control.PRESET_CENTER_BOTTOM, Vector2(-800, -80), Vector2(1600, 40))
	visible = false


func _label(font: Font, size: int, color: Color, outline: int) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	if font:
		ls.font = font
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = Color(0.03, 0.04, 0.12)
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


func show_screen(best: int) -> void:
	_kill_tweens()
	_record.text = "RECORD  %07d" % best
	_root.modulate.a = 1.0
	visible = true
	# Le logo claque à l'arrivée, puis respire doucement.
	_logo.scale = Vector2.ONE * 1.8
	_logo.modulate.a = 0.0
	var t := _track(create_tween())
	t.tween_property(_logo, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_logo, "modulate:a", 1.0, 0.15)
	t.tween_callback(func():
		var breathe := _track(create_tween().set_loops())
		breathe.tween_property(_logo, "scale", Vector2.ONE * 1.03, 0.9).set_trans(Tween.TRANS_SINE)
		breathe.tween_property(_logo, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE))
	var blink := _track(create_tween().set_loops())
	blink.tween_property(_prompt, "modulate:a", 0.25, 0.45)
	blink.tween_property(_prompt, "modulate:a", 1.0, 0.45)


func hide_screen() -> void:
	if not visible:
		return
	_kill_tweens()
	var t := _track(create_tween())
	t.tween_property(_root, "modulate:a", 0.0, 0.25)
	t.tween_callback(func(): visible = false)


func _track(t: Tween) -> Tween:
	_tweens.append(t)
	return t


func _kill_tweens() -> void:
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
