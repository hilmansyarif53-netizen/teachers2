extends Node
## smoke.gd — Membangun dunia 3D, HUD, semua panel, dan widget UI; memastikan tidak crash.
## Jalankan: godot --headless --path . res://tests/smoke.tscn

var _gagal := 0

func cek(ok: bool, nama: String) -> void:
	print(("  ✔ " if ok else "  ✘ ") + nama)
	if not ok:
		_gagal += 1

func _ready() -> void:
	print("== SMOKE ==")
	G.new_game("Uji Coba", "wanita", "Fisika")
	var view := SchoolView.new()
	add_child(view)
	await get_tree().process_frame
	await get_tree().process_frame
	cek(view.world != null and view.sim != null, "World dan Sim terbentuk")
	cek((view.world.data_sekolah["titik"] as Array).size() == 10, "10 titik interaksi")
	cek((view.world.data_sekolah["npc"] as Array).size() == 12, "12 NPC")
	cek(view.pemain != null and view.model != null and view.kamera != null, "Pemain, model, kamera")
	view.world.atur_hujan(true)
	for jp in range(1, 9):
		view.world.atur_waktu(jp, false)
	await get_tree().process_frame
	cek(view.world.hujan != null, "Efek hujan")
	view.teleport_ke("kelas")
	await get_tree().physics_frame
	await get_tree().physics_frame

	var lapisan := CanvasLayer.new()
	add_child(lapisan)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIKit.theme
	lapisan.add_child(root)
	var hud := HUD.new()
	root.add_child(hud)
	hud.siapkan(view)
	cek(hud.prompt != null, "HUD")

	var kelas_panel: Array = [PanelJadwal, PanelRpp, PanelKegiatan, PanelKarir, PanelWakasek,
		PanelKepsek, PanelGuide, PanelSettings, PanelSlots]
	for kp in kelas_panel:
		var p: PanelBase = kp.new()
		p.siapkan(view.sim, "Uji", view)
		p.buka_di(root)
		cek(p.isi.get_child_count() > 0, "Panel " + str(p.get_script().get_global_name()))
		p.tutup()
	await get_tree().process_frame

	var judul := TitleScreen.new()
	root.add_child(judul)
	var mg := MiniGame.tanya(root)
	var mg2 := MiniGame.urutan(root, "Uji", "Uji", ["a", "b", "c"])
	var md := Modal.tampil(root, "Uji", "Teks", [{"label": "OK"}])
	var am := ActionMenu.tampil(root, "Uji", [{"label": "A", "cb": Callable()}])
	var ch := ChatUI.tampil(root, "Uji", "Halo", [])
	var ed := EndingScreen.new().siapkan()
	root.add_child(ed)
	await get_tree().process_frame
	cek(Modal.jumlah_aktif >= 5, "Penghitung modal aktif")
	for n in [judul, mg, mg2, md, am, ch, ed]:
		(n as Node).queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	cek(Modal.jumlah_aktif == 0, "Penghitung modal kembali 0")

	print("== SMOKE %s ==" % ("LULUS" if _gagal == 0 else "GAGAL (%d)" % _gagal))
	get_tree().quit(1 if _gagal > 0 else 0)
