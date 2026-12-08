extends Node
## main.gd — Bootstrapper alur permainan:
## Title → Character Creation → Gameplay (SK Promosi, event, kepanitiaan) → Ending.

const PRAKTIKUM: Array = [
	"Kenakan jas lab dan kacamata pelindung",
	"Siapkan alat dan bahan sesuai LKPD",
	"Lakukan percobaan sesuai prosedur",
	"Catat hasil pengamatan",
	"Bersihkan alat dan cuci tangan",
]
const JABATAN_SAH: Array = ["Guru", "Wakasek Kurikulum", "Wakasek Kesiswaan", "Kepala Sekolah"]

var view: SchoolView
var hud: HUD
var lapisan: CanvasLayer
var ui_root: Control

var _aktif := false
var _ending_tampil := false

func _ready() -> void:
	PanelSettings.muat()
	lapisan = CanvasLayer.new()
	add_child(lapisan)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = UIKit.theme
	lapisan.add_child(ui_root)
	G.toast_requested.connect(func(teks: String, jenis: String) -> void: UIKit.toast(lapisan, teks, jenis))
	G.state_changed.connect(_cek_status)
	G.time_changed.connect(_on_waktu_berubah)
	G.promosi_tersedia.connect(_on_promosi_tersedia)
	_tampil_judul()

# ---------------------------------------------------------------- ALUR
func _bersihkan() -> void:
	_aktif = false
	_ending_tampil = false
	if view != null and is_instance_valid(view):
		remove_child(view)
		view.queue_free()
	view = null
	hud = null
	for c in ui_root.get_children():
		c.queue_free()

func _tampil_judul() -> void:
	_bersihkan()
	G.reset_state()
	var j := TitleScreen.new()
	ui_root.add_child(j)
	j.mulai.connect(_on_mulai)
	j.lanjutkan.connect(_muat_slot.bind(0))
	j.buka_slot.connect(_buka_slot_judul)

func _on_mulai(nama: String, gender: String, mapel: String) -> void:
	G.new_game(nama, gender, mapel)
	_mulai_gameplay(true)

func _mulai_gameplay(baru: bool) -> void:
	_bersihkan()
	view = SchoolView.new()
	add_child(view)
	hud = HUD.new()
	ui_root.add_child(hud)
	hud.siapkan(view)
	hud.menu_diminta.connect(_buka_menu)
	hud.lewati_diminta.connect(_lewati_jp)
	view.interaksi_dipilih.connect(_on_interaksi)
	view.npc_diajak.connect(_on_npc)
	view.sim.event_muncul.connect(_on_event)
	_aktif = true
	_ending_tampil = G.ending_tercapai
	_terapkan_pengaturan()
	if baru:
		ChatUI.tampil(ui_root, "Dr. Wahyudi, M.Pd. (Kepala Sekolah)",
			"Selamat datang di SMA Nusantara, %s. Beban mengajar Anda 24 JP per minggu. Hadiri kelas sesuai jadwal, susun RPP tepat waktu, dan jaga energi Anda. Dekati objek bercahaya lalu tekan E untuk berinteraksi." % G.panggilan())

func _lewati_jp() -> void:
	if view != null:
		view.sim.maju(1)

func _on_waktu_berubah() -> void:
	if _aktif and G.jp == 1:
		_simpan_otomatis()

func _simpan_otomatis() -> void:
	if not _aktif:
		return
	var f := FileAccess.open(G.slot_path(0), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(G.to_dict(), "\t"))
	f.close()

func _muat_slot(slot: int) -> void:
	if G.muat(slot):
		if not (G.jabatan in JABATAN_SAH):
			G.jabatan = "Guru"
		_mulai_gameplay(false)

func _buka_slot_judul() -> void:
	var p := PanelSlots.new()
	p.bisa_simpan = false
	p.siapkan(null, "Slot Simpanan")
	p.minta.connect(_on_minta)
	p.buka_di(ui_root)

func _terapkan_pengaturan() -> void:
	if hud != null:
		hud.joystick.visible = DisplayServer.is_touchscreen_available() or PanelSettings.ambil("joystick")
	if view != null and view.world != null and view.world.matahari != null:
		view.world.matahari.shadow_enabled = PanelSettings.ambil("bayangan", true)
		if not PanelSettings.ambil("hujan", true):
			view.world.atur_hujan(false)
	if not OS.has_feature("web"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if PanelSettings.ambil("layar_penuh") else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)

# ---------------------------------------------------------------- INTERAKSI DUNIA
func _on_interaksi(t: Dictionary) -> void:
	match str(t.get("aksi", "")):
		"ajar":
			_mulai_ajar()
		"rpp":
			_pilih_rpp()
		"istirahat":
			view.sim.istirahat()
		"praktikum":
			_praktikum()
		"kegiatan":
			_pilih_kegiatan(t)
		"pimpinan":
			_buka_panel_jabatan()
		"pengumuman":
			_panel(PanelKegiatan.new(), "Kegiatan & Hari Besar")

func _mulai_ajar() -> void:
	var s := view.sim.slot_sekarang()
	if str(s.get("tipe", "")) != "ajar":
		G.toast("Tidak ada jadwal mengajar pada JP ini.", "warn")
		return
	if not view.sim.bisa_mengajar_sekarang():
		G.toast("Anda sudah mengajar pada JP ini atau beban JP minggu ini penuh.", "warn")
		return
	if G.energi < SchoolSim.ENERGI_AJAR:
		G.toast("Energi tidak cukup. Istirahat dulu di Ruang Guru.", "warn")
		return
	var mg := MiniGame.tanya(ui_root)
	mg.selesai.connect(_hasil_ajar)

func _hasil_ajar(kualitas: float) -> void:
	view.mainkan_animasi("mengajar", 2.5)
	view.sim.ajar(kualitas)

func _pilih_rpp() -> void:
	var items: Array = []
	for tp in view.sim.topik_rpp():
		var topik := str(tp)
		var selesai := G.rpp_selesai.has("%s: %s" % [G.mapel, topik])
		items.append({"label": ("✔ " if selesai else "") + topik, "nonaktif": selesai,
			"cb": func() -> void: _mulai_rpp(topik)})
	ActionMenu.tampil(ui_root, "Pilih Topik RPP", items)

func _mulai_rpp(topik: String) -> void:
	if topik == "":
		return
	if G.energi < view.sim.biaya_energi_rpp():
		G.toast("Energi tidak cukup untuk menyusun RPP. Istirahat dulu.", "warn")
		return
	var mg := MiniGame.urutan(ui_root, "Menyusun RPP: " + topik,
		"Susun komponen RPP dengan urutan yang benar.", Data.rpp_komponen)
	mg.selesai.connect(_hasil_rpp.bind(topik))

func _hasil_rpp(kualitas: float, topik: String) -> void:
	view.mainkan_animasi("bicara", 1.5)
	view.sim.buat_rpp(topik, kualitas)

func _praktikum() -> void:
	if not Data.mapel_berlab(G.mapel):
		G.toast("Mapel Anda tidak memiliki aktivitas praktikum.", "warn")
		return
	if G.energi < float(Data.kegiatan_info("praktikum")["energi"]):
		G.toast("Energi tidak cukup untuk memandu praktikum.", "warn")
		return
	var mg := MiniGame.urutan(ui_root, "Praktikum di Laboratorium",
		"Pandu siswa menjalankan prosedur praktikum dengan urutan yang benar.", PRAKTIKUM)
	mg.selesai.connect(_hasil_praktikum)

func _hasil_praktikum(kualitas: float) -> void:
	if view.sim.lakukan_kegiatan("praktikum"):
		view.mainkan_animasi("bicara", 2.0)
		G.tambah_xp(int(round(50.0 * kualitas)))
		if kualitas >= 0.8:
			G.tambah_rep("siswa", 2)

func _pilih_kegiatan(t: Dictionary) -> void:
	var daftar: Array = t.get("kegiatan", [])
	if daftar.is_empty():
		return
	if daftar.size() == 1:
		_jalankan_kegiatan(str(daftar[0]))
		return
	var items: Array = []
	for id in daftar:
		var id_k := str(id)
		var info := Data.kegiatan_info(id_k)
		items.append({"label": str(info["nama"]),
			"info": "Energi %d • +%d XP • %d JP" % [int(info["energi"]), int(info["xp"]), int(info["jp"])],
			"cb": func() -> void: _jalankan_kegiatan(id_k)})
	ActionMenu.tampil(ui_root, str(t.get("nama", "Kegiatan")), items)

func _jalankan_kegiatan(id: String) -> void:
	if id == "praktikum":
		_praktikum()
		return
	if view.sim.lakukan_kegiatan(id):
		view.mainkan_animasi("bicara", 2.0)

func _on_npc(info: Dictionary) -> void:
	var jenis := str(info.get("jenis", ""))
	var teks := view.dialog_npc(info)
	var pilihan: Array = []
	if jenis.begins_with("kepsek"):
		pilihan = [
			{"label": "Tanyakan syarat promosi jabatan", "cb": _info_karier},
			{"label": "Terima kasih, Pak", "cb": Callable()},
		]
	var peran := "Siswa"
	if jenis.begins_with("rekan"):
		peran = "Rekan Guru"
	elif jenis.begins_with("kepsek"):
		peran = "Kepala Sekolah"
	ChatUI.tampil(ui_root, "%s (%s)" % [str(info.get("nama", "")), peran], teks, pilihan)

func _info_karier() -> void:
	ChatUI.tampil(ui_root, "Dr. Wahyudi, M.Pd. (Kepala Sekolah)",
		"Untuk menjadi Wakasek, Anda perlu XP %d dan Reputasi Pimpinan minimal %d. Untuk Kepala Sekolah, XP %d dan Reputasi Pimpinan minimal %d. Saat ini XP Anda %d dan Reputasi Pimpinan %d." % [
			G.xp_ambang_wakasek, int(Data.ambang_wakasek_rep), G.xp_ambang_kepsek, int(Data.ambang_kepsek_rep),
			G.xp, G.rep_pimpinan])

# ---------------------------------------------------------------- PANEL & MENU
func _panel(p: PanelBase, judul: String) -> void:
	if Modal.jumlah_aktif > 0 or view == null:
		return
	p.siapkan(view.sim, judul, view)
	p.minta.connect(_on_minta)
	p.buka_di(ui_root)

func _buka_panel_jabatan() -> void:
	if G.jabatan == "Guru":
		_panel(PanelKarir.new(), "Karier & Promosi")
	elif G.jabatan == "Kepala Sekolah":
		_panel(PanelKepsek.new(), "Manajemen Kepala Sekolah")
	else:
		_panel(PanelWakasek.new(), "Tugas " + G.jabatan)

func _buka_menu() -> void:
	if Modal.jumlah_aktif > 0 or view == null:
		return
	var items: Array = [
		{"label": "Jadwal Mengajar (24 JP)", "cb": func() -> void: _panel(PanelJadwal.new(), "Jadwal Mengajar")},
		{"label": "RPP & Perangkat", "cb": func() -> void: _panel(PanelRpp.new(), "RPP & Perangkat")},
		{"label": "Kegiatan & Hari Besar", "cb": func() -> void: _panel(PanelKegiatan.new(), "Kegiatan & Hari Besar")},
		{"label": "Karier & Promosi", "cb": func() -> void: _panel(PanelKarir.new(), "Karier & Promosi")},
	]
	if G.jabatan.begins_with("Wakasek"):
		items.append({"label": "Tugas " + G.jabatan, "cb": func() -> void: _panel(PanelWakasek.new(), "Tugas " + G.jabatan)})
	elif G.jabatan == "Kepala Sekolah":
		items.append({"label": "Manajemen Kepala Sekolah", "cb": func() -> void: _panel(PanelKepsek.new(), "Manajemen Kepala Sekolah")})
	items.append({"label": "Panduan", "cb": func() -> void: _panel(PanelGuide.new(), "Panduan")})
	items.append({"label": "Simpan / Muat", "cb": func() -> void: _panel(PanelSlots.new(), "Slot Simpanan")})
	items.append({"label": "Pengaturan", "cb": func() -> void: _panel(PanelSettings.new(), "Pengaturan")})
	ActionMenu.tampil(ui_root, "Menu", items)

func _on_minta(aksi: String, data: Dictionary) -> void:
	match aksi:
		"rpp":
			_mulai_rpp(str(data.get("topik", "")))
		"kegiatan":
			_jalankan_kegiatan(str(data.get("id", "")))
		"panitia_daftar":
			view.sim.daftar_panitia(str(data.get("id", "")), str(data.get("peran", "anggota")))
		"panitia_selesai":
			_jalankan_panitia(str(data.get("id", "")))
		"promosi":
			_promosi(str(data.get("cabang", "")))
		"muat":
			_muat_slot(int(data.get("slot", 0)))
		"menu":
			_simpan_otomatis()
			_tampil_judul()
		"pengaturan":
			_terapkan_pengaturan()

# ---------------------------------------------------------------- EVENT & KEPANITIAAN
func _opsi_dari(daftar: Array) -> Array:
	var opsi: Array = []
	for o in daftar:
		var od: Dictionary = o
		opsi.append({"label": str(od.get("label", "-")), "info": Modal.ringkas_efek(od.get("efek", {}) as Dictionary)})
	return opsi

func _on_event(ev: Dictionary) -> void:
	var m := Modal.tampil(ui_root, "Kejadian di Sekolah", str(ev.get("teks", "")), _opsi_dari(ev.get("opsi", [])))
	m.selesai.connect(func(i: int) -> void: view.sim.terapkan_pilihan_event(ev, i))

func _jalankan_panitia(id: String) -> void:
	var hb := Data.hari_besar_by_id(id)
	if hb.is_empty():
		return
	var skenario: Dictionary = hb.get("skenario", {})
	var teks := "[b]%s[/b]\nAnggaran acara: %s\n\n%s" % [
		str(hb["nama"]), UIKit.rupiah(int(hb["anggaran"])), str(skenario.get("teks", ""))]
	var m := Modal.tampil(ui_root, "Keputusan Panitia", teks, _opsi_dari(skenario.get("opsi", [])), 620.0)
	m.selesai.connect(func(i: int) -> void: view.sim.selesaikan_panitia(id, i))

# ---------------------------------------------------------------- PROMOSI
func _on_promosi_tersedia() -> void:
	if not _aktif:
		return
	var kunci := "sk_ditawar_" + G.jabatan
	if bool(G.flags.get(kunci, false)):
		return
	G.flags[kunci] = true
	_tampilkan_sk()

func _tampilkan_sk() -> void:
	var opsi: Array = []
	var peta: Array = []
	var teks := ""
	if G.bisa_jadi_wakasek():
		teks = "Berdasarkan kinerja, dedikasi, dan reputasi Anda, Kepala Sekolah menerbitkan SK Promosi Jabatan. Pilih cabang karier Anda."
		opsi = [
			{"label": "Wakasek Bidang Kurikulum", "aksen": true, "info": "Beban mengajar 12 JP. Jadwal, supervisi, RPP guru, ujian."},
			{"label": "Wakasek Bidang Kesiswaan", "aksen": true, "info": "Beban mengajar 12 JP. Tata tertib, OSIS, MPLS/PPDB, konseling, lomba."},
			{"label": "Nanti saja"},
		]
		peta = ["kurikulum", "kesiswaan", ""]
	elif G.bisa_jadi_kepsek():
		teks = "Dinas Pendidikan menunjuk Anda sebagai Kepala Sekolah SMA Nusantara. Bersediakah Anda menerima amanah ini?"
		opsi = [
			{"label": "Terima SK Kepala Sekolah", "aksen": true, "info": "Beban mengajar 0 JP. Kelola anggaran dan akreditasi."},
			{"label": "Nanti saja"},
		]
		peta = ["kepsek", ""]
	else:
		return
	var m := Modal.tampil(ui_root, "SK Promosi Jabatan", teks, opsi, 600.0)
	m.selesai.connect(_hasil_sk.bind(peta))

func _hasil_sk(i: int, peta: Array) -> void:
	var cabang := str(peta[i])
	if cabang != "":
		_promosi(cabang)

func _promosi(cabang: String) -> void:
	var sah := false
	if cabang == "kepsek":
		sah = G.bisa_jadi_kepsek()
	elif cabang == "kurikulum" or cabang == "kesiswaan":
		sah = G.bisa_jadi_wakasek()
	if not sah:
		G.toast("Syarat promosi belum terpenuhi.", "warn")
		return
	G.promosikan(cabang)
	_simpan_otomatis()
	ChatUI.tampil(ui_root, "SK Promosi Jabatan",
		"Selamat, %s! Anda resmi menjabat sebagai %s." % [G.panggilan(), G.jabatan])

# ---------------------------------------------------------------- ENDING
func _cek_status() -> void:
	if not _aktif or _ending_tampil:
		return
	if G.ending_tercapai and not G.endless:
		_ending_tampil = true
		call_deferred("_tampil_ending")

func _tampil_ending() -> void:
	if not _aktif:
		return
	var e := EndingScreen.new().siapkan()
	ui_root.add_child(e)
	e.endless_dipilih.connect(_pilih_endless.bind(e))
	e.menu_dipilih.connect(_ke_menu)

func _pilih_endless(e: EndingScreen) -> void:
	G.endless = true
	G.catat("Memilih melanjutkan permainan (mode Endless).")
	e.queue_free()
	_simpan_otomatis()
	G.toast("Mode Endless aktif. Terus kembangkan sekolah!", "ok")

func _ke_menu() -> void:
	_simpan_otomatis()
	_tampil_judul()
