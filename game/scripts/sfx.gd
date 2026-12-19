class_name Sfx
extends Node
## Sons synthétisés à la volée (aucun fichier audio) : moteur, ramassages, chocs, bips.

const RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _cache := {}
var _engine: AudioStreamPlayer
var _engine_pb: AudioStreamGeneratorPlayback
var _phase := 0.0
var _phase2 := 0.0
var engine_rpm := 0.0      # 0..1
var engine_load := 0.0     # 0..1
var engine_on := false


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_engine = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.08
	_engine.stream = gen
	_engine.volume_db = -14.0
	add_child(_engine)
	_engine.play()
	_engine_pb = _engine.get_stream_playback()


func _process(_delta: float) -> void:
	if _engine_pb == null:
		return
	var frames := _engine_pb.get_frames_available()
	var f1 := 38.0 + engine_rpm * 150.0
	var amp := (0.25 + engine_load * 0.35) if engine_on else 0.0
	for k in frames:
		_phase = fmod(_phase + f1 / RATE, 1.0)
		_phase2 = fmod(_phase2 + f1 * 2.01 / RATE, 1.0)
		var saw := _phase * 2.0 - 1.0
		var sq := 1.0 if _phase2 < 0.5 else -1.0
		var v := (saw * 0.6 + sq * 0.25) * amp
		_engine_pb.push_frame(Vector2(v, v))


func play(sound: String, pitch := 1.0) -> void:
	var stream: AudioStreamWAV = _stream(sound)
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.play()
			return


func _stream(sound: String) -> AudioStreamWAV:
	if not _cache.has(sound):
		match sound:
			"pickup": _cache[sound] = _tones([880.0, 1320.0], 0.05, "square", 0.35)
			"rainbow": _cache[sound] = _tones([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.07, "square", 0.4)
			"arch": _cache[sound] = _tones([392.0, 523.0, 784.0], 0.08, "saw", 0.4)
			"extend": _cache[sound] = _tones([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0], 0.09, "square", 0.45)
			"beep": _cache[sound] = _tones([880.0], 0.09, "square", 0.35)
			"go": _cache[sound] = _tones([1047.0], 0.35, "square", 0.4)
			"crash": _cache[sound] = _noise(0.45, 0.6)
			"thump": _cache[sound] = _noise(0.12, 0.4)
			"jump": _cache[sound] = _sweep(300.0, 700.0, 0.18, 0.3)
			"land": _cache[sound] = _noise(0.15, 0.45)
			"gear": _cache[sound] = _tones([220.0, 330.0], 0.03, "square", 0.25)
			"hourglass": _cache[sound] = _sweep(600.0, 1800.0, 0.25, 0.35)
			"squeeze": _cache[sound] = _tones([660.0, 990.0, 660.0, 990.0], 0.04, "square", 0.35)
	return _cache[sound]


func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


func _tones(freqs: Array, dur: float, wave: String, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var n := int(dur * RATE)
	for f in freqs:
		var ph := 0.0
		for i in n:
			ph = fmod(ph + float(f) / RATE, 1.0)
			var v := (1.0 if ph < 0.5 else -1.0) if wave == "square" else ph * 2.0 - 1.0
			var env := 1.0 - float(i) / n
			data.append(v * vol * env)
	return _wav(data)


func _noise(dur: float, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var n := int(dur * RATE)
	var last := 0.0
	for i in n:
		last = lerpf(last, randf_range(-1.0, 1.0), 0.35)
		data.append(last * vol * pow(1.0 - float(i) / n, 2.0))
	return _wav(data)


func _sweep(f0: float, f1: float, dur: float, vol: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph = fmod(ph + lerpf(f0, f1, t) / RATE, 1.0)
		data.append((1.0 if ph < 0.5 else -1.0) * vol * (1.0 - t))
	return _wav(data)
