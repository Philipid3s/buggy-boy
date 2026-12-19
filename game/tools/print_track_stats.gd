extends SceneTree
## godot --headless --path game --script res://tools/print_track_stats.gd
## Affiche les statistiques de rythme du circuit généré, à comparer aux cibles du game design.

func _init() -> void:
	var t := TrackGenerator.galets()
	var st := t.stats()
	for k in st:
		print("%-24s %s" % [k, st[k]])
	var counts := {}
	for sl in t.slices:
		for o in sl["objects"]:
			counts[o["type"]] = counts.get(o["type"], 0) + 1
	print(counts)
	quit()
