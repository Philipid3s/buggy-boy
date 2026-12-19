class_name Hud
extends CanvasLayer
## HUD minimal (game design § 11) : chrono énorme, étape, score ; vitesse, rapport,
## série Arc-en-ciel et multiplicateur. Plus les messages centraux qui claquent.

var time_label: Label
var score_label: Label
var leg_label: Label
var speed_label: Label
var gear_label: Label
var mult_label: Label
var center_label: Label
var sub_label: Label
var debug_label: Label
var dots: Array[Panel] = []
var _center_tween: Tween


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	time_label = _label(root, 110, Color(1, 0.9, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
	time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	time_label.position = Vector2(-150, 10)
	time_label.size = Vector2(300, 130)

	var time_caption := _label(root, 26, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	time_caption.text = "TEMPS"
	time_caption.set_anchors_preset(Control.PRESET_CENTER_TOP)
	time_caption.position = Vector2(-150, 0)
	time_caption.size = Vector2(300, 30)

	score_label = _label(root, 44, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
	score_label.position = Vector2(40, 24)

	leg_label = _label(root, 44, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT)
	leg_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	leg_label.position = Vector2(-440, 24)
	leg_label.size = Vector2(400, 60)

	speed_label = _label(root, 64, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
	speed_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	speed_label.position = Vector2(40, -150)

	gear_label = _label(root, 34, Color(0.3, 1, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
	gear_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	gear_label.position = Vector2(44, -70)

	var dots_box := HBoxContainer.new()
	dots_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dots_box.position = Vector2(-360, -120)
	dots_box.add_theme_constant_override("separation", 14)
	root.add_child(dots_box)
	for c in Cfg.PENNANT_COLORS:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(52, 52)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Cfg.COLORS[c]
		sb.set_corner_radius_all(26)
		sb.border_color = Color(1, 1, 1)
		sb.set_border_width_all(4)
		p.add_theme_stylebox_override("panel", sb)
		p.modulate = Color(1, 1, 1, 0.25)
		dots_box.add_child(p)
		dots.append(p)

	mult_label = _label(root, 34, Color(1, 0.4, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	mult_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mult_label.position = Vector2(-400, -60)
	mult_label.size = Vector2(360, 50)

	center_label = _label(root, 150, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	center_label.set_anchors_preset(Control.PRESET_CENTER)
	center_label.position = Vector2(-800, -200)
	center_label.size = Vector2(1600, 200)
	center_label.pivot_offset = Vector2(800, 100)

	sub_label = _label(root, 40, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	sub_label.set_anchors_preset(Control.PRESET_CENTER)
	sub_label.position = Vector2(-800, 10)
	sub_label.size = Vector2(1600, 400)

	debug_label = _label(root, 22, Color(0.8, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	debug_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	debug_label.position = Vector2(-500, -40)
	debug_label.size = Vector2(1000, 30)
	debug_label.visible = false


func _label(parent: Control, size: int, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = maxi(6, size / 9)
	ls.outline_color = Color(0.05, 0.05, 0.12)
	ls.shadow_size = 0
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func set_time(t: float) -> void:
	time_label.text = "%d" % ceili(maxf(t, 0.0))
	var urgent := t < 10.0
	time_label.label_settings.font_color = Color(1, 0.25, 0.2) if urgent else Color(1, 0.9, 0.2)
	if urgent:
		time_label.scale = Vector2.ONE * (1.0 + 0.12 * absf(sin(t * PI)))
		time_label.pivot_offset = time_label.size / 2
	else:
		time_label.scale = Vector2.ONE


func set_score(score: int) -> void:
	score_label.text = "SCORE\n%07d" % score


func set_leg(leg: int, total: int) -> void:
	leg_label.text = "ÉTAPE %d/%d" % [leg, total]


func set_speed(kmh: float, high_gear: bool) -> void:
	speed_label.text = "%3d km/h" % int(kmh)
	gear_label.text = "RAPPORT LONG" if high_gear else "RAPPORT COURT"


func set_series(series: Dictionary, mult: int) -> void:
	for k in Cfg.PENNANT_COLORS.size():
		dots[k].modulate = Color(1, 1, 1, 1.0 if series.has(Cfg.PENNANT_COLORS[k]) else 0.25)
	mult_label.text = "ARCHES ×%d" % mult


## Message central qui claque (compte à rebours, EXTEND !, ARC-EN-CIEL !…).
func flash(text: String, color := Color(1, 1, 1), hold := 0.7, size := 150) -> void:
	center_label.text = text
	center_label.label_settings.font_color = color
	center_label.label_settings.font_size = size
	center_label.modulate.a = 1.0
	center_label.scale = Vector2.ONE * 1.6
	if _center_tween:
		_center_tween.kill()
	_center_tween = create_tween()
	_center_tween.tween_property(center_label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	if hold > 0.0:
		_center_tween.tween_interval(hold)
		_center_tween.tween_property(center_label, "modulate:a", 0.0, 0.2)


func set_sub(text: String) -> void:
	sub_label.text = text


func clear_center() -> void:
	if _center_tween:
		_center_tween.kill()
	center_label.text = ""
	sub_label.text = ""
