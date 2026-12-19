extends SceneTree
func _init() -> void:
	var t := TrackGenerator.galets()
	for i in range(48, 54):
		print(i, " curve=", t.slices[i]["curve"], " ", t.slices[i]["objects"])
	quit()
