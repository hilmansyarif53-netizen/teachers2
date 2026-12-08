extends SceneTree
func _init() -> void:
	DirAccess.remove_absolute("user://simpan.json")
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for i in 60:
		g.dekat = "Ruang Guru" if g.s.energi < 30 else "Laboratorium"
		g.aksi()
		g.dekat = "Kantor Kepsek"
		g.aksi()
	var ok: bool = g.s.jab == 2
	print("LULUS" if ok else "GAGAL ", g.s)
	DirAccess.remove_absolute("user://simpan.json")
	quit(0 if ok else 1)
