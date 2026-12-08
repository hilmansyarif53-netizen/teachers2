extends Node
## features.gd — Menguji logika permainan: jadwal, mengajar, RPP, kegiatan, hari besar,
## promosi, tugas, ending, upgrade, simpan/muat.
## Jalankan: godot --headless --path . res://tests/features.tscn

var _gagal := 0

func cek(ok: bool, nama: String) -> void:
	print(("  ✔ " if ok else "  ✘ ") + nama)
	if not ok:
		_gagal += 1

func _ready() -> void:
	print("== FITUR ==")
	cek(UIKit.rupiah(1500000) == "Rp 1.500.000", "Format rupiah")
	cek(Data.jam_mulai(1) == "07:00" and Data.jam_mulai(5) == "10:00", "Jam pelajaran")
	cek(Modal.ringkas_efek({"uang": -200000, "xp": 90}).contains("XP +90"), "Ringkas efek")

	G.new_game("Penguji", "pria", "Biologi")
	var sim := SchoolSim.new()
	add_child(sim)
	cek(sim.jumlah_jp_terjadwal() == 24, "Jadwal Guru = 24 JP")
	cek(G.panggilan() == "Pak Penguji", "Panggilan Pak")

	var n := 0
	while not sim.bisa_mengajar_sekarang() and n < 45:
		G.maju_jp()
		n += 1
	cek(sim.bisa_mengajar_sekarang(), "Menemukan slot mengajar")
	var xp0 := G.xp
	var h := sim.ajar(0.9)
	cek(bool(h.get("ok", false)) and G.xp > xp0, "Mengajar memberi XP")

	G.energi = 100.0
	var tp := str(sim.topik_rpp()[0])
	cek(bool(sim.buat_rpp(tp, 0.8).get("ok", false)) and G.rpp_selesai.size() == 1, "Membuat RPP")
	G.energi = 100.0
	cek(not bool(sim.buat_rpp(tp, 0.8).get("ok", false)), "RPP duplikat ditolak")

	G.energi = 100.0
	cek(sim.lakukan_kegiatan("rapat_sekolah"), "Rapat sekolah")
	G.energi = 100.0
	cek(sim.lakukan_kegiatan("praktikum"), "Praktikum untuk Biologi")
	G.mapel = "Matematika"
	G.energi = 100.0
	cek(not sim.lakukan_kegiatan("praktikum"), "Praktikum ditolak untuk Matematika")
	G.mapel = "Biologi"
	G.set_jp(1)
	G.energi = 100.0
	cek(sim.lakukan_kegiatan("piket"), "Piket pertama")
	G.energi = 100.0
	cek(not sim.lakukan_kegiatan("piket"), "Piket kedua di hari sama ditolak")

	G.minggu = 4
	var hb := sim.hari_besar_minggu_ini()
	cek(not hb.is_empty(), "Hari besar muncul pada minggu 4")
	G.energi = 100.0
	cek(sim.daftar_panitia(str(hb["id"]), "anggota"), "Daftar panitia")
	cek(not sim.selesaikan_panitia(str(hb["id"]), 0).is_empty(), "Selesaikan panitia")

	G.uang = 5000000
	cek(sim.beli_upgrade("laptop") and G.upgrade_laptop == 1, "Upgrade laptop")

	G.xp = 1000
	G.rep_pimpinan = 60
	cek(G.bisa_jadi_wakasek(), "Syarat Wakasek")
	G.promosikan("kurikulum")
	sim.pastikan_jadwal()
	cek(G.max_jp() == 12 and sim.jumlah_jp_terjadwal() == 12, "Wakasek: beban 12 JP")
	G.energi = 100.0
	cek(sim.kerjakan_tugas(Data.tugas_kurikulum[0]), "Tugas Wakasek Kurikulum")

	G.xp = 3000
	G.rep_pimpinan = 70
	cek(G.bisa_jadi_kepsek(), "Syarat Kepala Sekolah")
	G.promosikan("kepsek")
	sim.pastikan_jadwal()
	cek(G.max_jp() == 0 and sim.jumlah_jp_terjadwal() == 0, "Kepsek: beban 0 JP")
	G.energi = 100.0
	var a0 := G.anggaran
	cek(sim.kerjakan_tugas(Data.tugas_kepsek[3], true) and G.anggaran < a0, "Tugas Kepsek memakai anggaran")
	G.energi = 100.0
	G.minggu = 5
	cek(sim.setujui_proposal("kurikulum", true), "Setujui proposal Wakasek")
	G.akreditasi = 85
	G.tambah_akreditasi(6)
	cek(G.ending_tercapai, "Ending saat Akreditasi ≥ 90")

	G.xp = 1234
	cek(G.simpan(3), "Simpan slot 3")
	G.xp = 0
	cek(G.muat(3) and G.xp == 1234, "Muat slot 3")
	G.hapus_slot(3)
	cek(not G.slot_terisi(3), "Hapus slot 3")

	var dlg := sim.dialog_untuk("siswa_pria")
	cek(dlg != "" and not dlg.contains("{panggilan}"), "Dialog NPC terformat")

	print("== FITUR %s ==" % ("LULUS" if _gagal == 0 else "GAGAL (%d)" % _gagal))
	get_tree().quit(1 if _gagal > 0 else 0)
