class_name TrackData
extends RefCounted
## Circuit au format DUSTKICK (docs/game-design.md § 12) : une file de tranches sur
## une grille de 15 couloirs, avec une courbure par tranche.

var id := ""
var name := ""
var slice_length := Cfg.SLICE_LEN
var start_time := Cfg.START_TIME
var legs: Array = []        # [{length, time_bonus_s}]
var slices: Array = []      # [{curve, hill, surface, objects: [{lane, type, color?}]}]


func slice_count() -> int:
	return slices.size()


## Index de tranche de fin de chaque étape (checkpoints puis arrivée).
func leg_ends() -> PackedInt32Array:
	var out := PackedInt32Array()
	var acc := 0
	for leg in legs:
		acc += int(leg["length"])
		out.append(acc)
	return out


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "slice_length_m": slice_length,
		"start_time_s": start_time, "legs": legs, "slices": slices,
	}


static func from_dict(d: Dictionary) -> TrackData:
	var t := TrackData.new()
	t.id = str(d.get("id", ""))
	t.name = str(d.get("name", ""))
	t.slice_length = float(d.get("slice_length_m", Cfg.SLICE_LEN))
	t.start_time = float(d.get("start_time_s", Cfg.START_TIME))
	t.legs = d.get("legs", [])
	t.slices = d.get("slices", [])
	return t


static func load_json(path: String) -> TrackData:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Circuit illisible : %s" % path)
		return null
	return from_dict(parsed)


func save_json(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(to_dict(), "\t"))


## Statistiques de rythme, à comparer aux cibles du game design.
func stats() -> Dictionary:
	var n := slices.size()
	var total_objects := 0
	var empty_play := 0
	var pennant_slices := 0
	var wide := PackedInt32Array()
	var straight := 0
	for i in n:
		var sl: Dictionary = slices[i]
		var objs: Array = sl["objects"]
		total_objects += objs.size()
		if int(sl["curve"]) == 0:
			straight += 1
		var play := 0
		var has_pennant := false
		for o in objs:
			var k: String = o["type"]
			var cat: String = Cfg.KINDS[k]["cat"]
			if cat != "edge" and cat != "banner":
				play += 1
			if k == "pennant":
				has_pennant = true
			if k == "wall_wide" or k == "boat_wide":
				wide.append(i)
		if play == 0:
			empty_play += 1
		if has_pennant:
			pennant_slices += 1
	var gaps := []
	for j in range(1, wide.size()):
		gaps.append(wide[j] - wide[j - 1])
	gaps.sort()
	return {
		"slices": n,
		"objects_per_slice": float(total_objects) / n,
		"pennant_slice_ratio": float(pennant_slices) / n,
		"empty_playfield_ratio": float(empty_play) / n,
		"wide_obstacles": wide.size(),
		"wide_gap_median": gaps[gaps.size() / 2] if gaps.size() > 0 else 0,
		"straight_ratio": float(straight) / n,
	}
