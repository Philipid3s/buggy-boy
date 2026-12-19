class_name TrackGenerator
extends RefCounted
## Génère la Baie des Galets en respectant les cibles de rythme du game design (§ 7) :
## 5 étapes de 200 tranches, ~1,8 objet par tranche, fanions sur ~30 % des tranches,
## un obstacle large toutes les ~7 tranches, ~80 % de virages.

const LEG_LEN := 200
const N_LEGS := 5
const RUNOUT := 18
const PLAY_MIN := 2
const PLAY_MAX := 12

var rng := RandomNumberGenerator.new()
var slices: Array = []
var occ: Array = []           # PackedByteArray(15) par tranche : couloirs pris
var hazards := PackedInt32Array()
var calm := PackedByteArray()  # 1 = pas de danger ici (approche d'arche, réception de saut…)
var reserved := PackedByteArray()  # 1 = tranche réservée (banderole, tronc)


static func galets(seed_value: int = 1985) -> TrackData:
	return TrackGenerator.new()._build(seed_value)


func _build(seed_value: int) -> TrackData:
	rng.seed = seed_value
	var total := LEG_LEN * N_LEGS
	var n := total + RUNOUT
	for i in n:
		slices.append({"curve": 0, "hill": 0, "surface": "packed", "objects": []})
		var b := PackedByteArray()
		b.resize(Cfg.LANES)
		occ.append(b)
	hazards.resize(n)
	calm.resize(n)
	reserved.resize(n)

	_curves(total)
	_banners(total)
	_edges(n)
	for k in N_LEGS:
		_leg(k)
	_fill_gaps(total)

	var t := TrackData.new()
	t.id = "galets"
	t.name = "Baie des Galets"
	var bonus := [36, 35, 34, 33, 0]
	for k in N_LEGS:
		t.legs.append({"length": LEG_LEN, "time_bonus_s": bonus[k]})
	t.slices = slices
	return t


# --- Courbes ---------------------------------------------------------------

func _curves(total: int) -> void:
	var i := 12
	while i < total - 16:
		var seg := rng.randi_range(4, 10)
		var leg := i / LEG_LEN
		var c := 0
		if rng.randf() > 0.17:
			var r := rng.randf()
			var mag := 1 if r < 0.45 else (2 if r < 0.85 else 3)
			if leg == 0:
				mag = mini(mag, 2)
			c = mag if rng.randf() < 0.5 else -mag
		for j in seg:
			if i + j < total - 16:
				slices[i + j]["curve"] = c
		i += seg
	for k in range(1, N_LEGS):
		for j in range(k * LEG_LEN - 3, k * LEG_LEN + 4):
			slices[j]["curve"] = 0


# --- Banderoles, bornes et décor ---------------------------------------------

func _banners(total: int) -> void:
	_put(4, 7, "banner_start")
	for k in range(1, N_LEGS):
		_put(k * LEG_LEN, 7, "banner_checkpoint")
	_put(total, 7, "banner_finish")
	for i in [4, total]:
		for j in range(i - 1, i + 2):
			reserved[j] = 1
	for k in range(1, N_LEGS):
		for j in range(k * LEG_LEN - 1, k * LEG_LEN + 2):
			reserved[j] = 1


func _edges(n: int) -> void:
	var deco := ["palm", "palm", "palm", "hut", "rocks_deco", "rocks_deco"]
	for i in n:
		if _has_banner(i):
			continue
		if i % 2 == 0:
			_put(i, 1, "post")
			_put(i, 13, "post")
		for lane in [0, 14]:
			if rng.randf() < 0.4:
				_put(i, lane, deco[rng.randi() % deco.size()])


func _has_banner(i: int) -> bool:
	for o in slices[i]["objects"]:
		if String(o["type"]).begins_with("banner"):
			return true
	return false


# --- Contenu d'une étape -------------------------------------------------------

func _leg(k: int) -> void:
	var a := k * LEG_LEN + (16 if k == 0 else 4)
	var b := (k + 1) * LEG_LEN - 4
	var dens: float = [0.7, 0.9, 1.0, 1.15, 1.0][k]

	# Troncs couchés : petit saut obligatoire, 2 par étape.
	for m in 2:
		var s := rng.randi_range(a + 12, b - 12)
		if reserved[s] == 0 and _play_count(s) == 0:
			_put(s, PLAY_MIN, "log")
			reserved[s] = 1
			calm[s - 1] = 1
			calm[s + 1] = 1

	# Arches bonus : 3 par étape, approche dégagée.
	for m in 3:
		var s := rng.randi_range(a + 6, b - 6)
		if reserved[s] == 1 or calm[s] == 1:
			continue
		var lane := rng.randi_range(PLAY_MIN, PLAY_MAX - 4)
		if _free(s, lane, 5):
			_put(s, lane, "arch")
			for j in range(s - 2, s + 1):
				calm[j] = 1

	# Tremplins : environ tous les 45, avec une ligne de fanions après la réception.
	var s_ramp := a + rng.randi_range(18, 30)
	while s_ramp < b - 12:
		var lane := rng.randi_range(PLAY_MIN + 1, PLAY_MAX - 3)
		if reserved[s_ramp] == 0 and calm[s_ramp] == 0 and _free(s_ramp, lane, 3):
			_put(s_ramp, lane, "ramp")
			for j in range(s_ramp - 2, s_ramp + 8):
				calm[j] = 1
			for j in 3:
				if _free(s_ramp + 6 + j, lane + 1, 1):
					_put(s_ramp + 6 + j, lane + 1, "pennant", _color())
		s_ramp += rng.randi_range(38, 52)

	# Bosses + passage étroit juste après : l'occasion du « Faufilage ».
	var s_bump := a + rng.randi_range(10, 20)
	while s_bump < b - 6:
		var g := rng.randi_range(4, 10)
		if reserved[s_bump] == 0 and calm[s_bump] == 0 and calm[s_bump + 3] == 0 \
				and _free(s_bump, g, 1) and _free(s_bump + 3, g - 1, 3):
			_put(s_bump, g, "bump")
			_put(s_bump + 3, g - 1, "rock")
			_put(s_bump + 3, g + 1, "rock")
			hazards[s_bump + 3] += 2
			calm[s_bump + 1] = 1
			calm[s_bump + 2] = 1
		s_bump += int(rng.randi_range(20, 30) / dens)

	# Obstacles larges : la vraie contrainte de pilotage.
	var wide_slices := []
	var s_wide := a + rng.randi_range(3, 8)
	while s_wide < b:
		if reserved[s_wide] == 0 and calm[s_wide] == 0 and hazards[s_wide] == 0:
			var lane := rng.randi_range(PLAY_MIN, PLAY_MAX - 2)
			if _free(s_wide, lane, 3):
				_put(s_wide, lane, "wall_wide" if rng.randf() < 0.6 else "boat_wide")
				hazards[s_wide] += 1
				wide_slices.append([s_wide, lane])
		s_wide += maxi(4, int(round(rng.randi_range(4, 8) / dens)))

	# Sablier : 1 par étape, collé à un obstacle large (ligne risquée).
	if wide_slices.size() > 0:
		var w: Array = wide_slices[rng.randi() % wide_slices.size()]
		var side_lane: int = w[1] - 1 if w[1] > PLAY_MIN else w[1] + 3
		if side_lane <= PLAY_MAX and _free(w[0], side_lane, 1):
			_put(w[0], side_lane, "hourglass")

	# Séries de fanions.
	var s := a
	while s < b:
		var run := rng.randi_range(3, 5)
		var step := 1 if rng.randf() < 0.6 else 2
		var lane := rng.randi_range(PLAY_MIN + 1, PLAY_MAX - 1)
		for r in run:
			var ss := s + r * step
			if ss >= b:
				break
			lane = clampi(lane + rng.randi_range(-1, 1), PLAY_MIN, PLAY_MAX)
			if reserved[ss] == 0 and _free(ss, lane, 1):
				_put(ss, lane, "pennant", _color())
		s += run * step + rng.randi_range(5, 12)

	# Petits obstacles, en gardant toujours un passage d'au moins 3 couloirs.
	for si in range(a, b):
		if reserved[si] == 1 or calm[si] == 1 or hazards[si] >= 2:
			continue
		if rng.randf() < 0.3 * dens:
			var lane := rng.randi_range(PLAY_MIN, PLAY_MAX)
			if _free(si, lane, 1):
				occ[si][lane] = 1
				if _max_free_run(si) >= 3:
					occ[si][lane] = 0
					_put(si, lane, "rock" if rng.randf() < 0.6 else "crate")
					hazards[si] += 1
				else:
					occ[si][lane] = 0


## Jamais deux tranches vides d'affilée à partir de l'étape 2 (§ 2 bis).
func _fill_gaps(total: int) -> void:
	for i in range(LEG_LEN, total):
		if reserved[i] == 0 and _play_count(i) == 0 and _play_count(i - 1) == 0:
			var lane := rng.randi_range(PLAY_MIN + 1, PLAY_MAX - 1)
			if _free(i, lane, 1):
				_put(i, lane, "pennant", _color())


# --- Outils ---------------------------------------------------------------

func _color() -> String:
	return Cfg.PENNANT_COLORS[rng.randi() % Cfg.PENNANT_COLORS.size()]


func _put(i: int, lane: int, kind: String, color: String = "") -> void:
	var o := {"lane": lane, "type": kind}
	if color != "":
		o["color"] = color
	slices[i]["objects"].append(o)
	var span: int = Cfg.KINDS[kind]["span"]
	for l in range(lane, mini(lane + span, Cfg.LANES)):
		occ[i][l] = 1


func _free(i: int, lane: int, span: int) -> bool:
	if lane < 0 or lane + span > Cfg.LANES:
		return false
	for l in range(lane, lane + span):
		if occ[i][l] == 1:
			return false
	return true


func _play_count(i: int) -> int:
	var c := 0
	for o in slices[i]["objects"]:
		var cat: String = Cfg.KINDS[o["type"]]["cat"]
		if cat != "edge" and cat != "banner":
			c += 1
	return c


func _max_free_run(i: int) -> int:
	var best := 0
	var cur := 0
	for l in range(PLAY_MIN, PLAY_MAX + 1):
		if occ[i][l] == 0:
			cur += 1
			best = maxi(best, cur)
		else:
			cur = 0
	return best
