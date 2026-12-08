class_name PanelKegiatan
extends PanelBase
## panel_kegiatan.gd — Piket, praktikum, rapat, MGMP, pelatihan, dan kepanitiaan hari besar.

const URUTAN: Array = ["piket", "praktikum", "rapat_sekolah", "mgmp", "pelatihan", "rapat_dinas"]

func _isi_panel() -> void:
	bagian("Kegiatan & Pengembangan")
	for id in URUTAN:
		var id_k := str(id)
		var info := Data.kegiatan_info(id_k)
		var aktif := true
		var catatan := "%s • Energi %d • +%d XP • %d JP" % [
			str(info["tempat"]), int(info["energi"]), int(info["xp"]), int(info["jp"])]
		if id_k == "praktikum" and not Data.mapel_berlab(G.mapel):
			aktif = false
			catatan = "Hanya untuk mapel IPA dan Informatika."
		elif id_k == "piket" and G.sudah_piket_hari_ini():
			aktif = false
			catatan = "Anda sudah piket hari ini."
		tambah(kartu_aksi(str(info["nama"]), str(info["deskripsi"]), "Ikuti",
			func() -> void: minta.emit("kegiatan", {"id": id_k}), aktif, catatan))
	bagian("Hari Besar Nasional & Keagamaan")
	var hb := sim.hari_besar_minggu_ini()
	if hb.is_empty():
		var berikut := (int(G.minggu / 4.0) + 1) * 4
		tambah(UIKit.muted("Tidak ada hari besar pada minggu ini. Berikutnya pada minggu ke-%d." % berikut))
		return
	var id_hb := str(hb["id"])
	var peran := sim.peran_panitia(id_hb)
	var selesai := bool(G.flags.get("hb_selesai_%s@%d" % [id_hb, G.minggu], false))
	var kartu := UIKit.card()
	var v := UIKit.vbox(6)
	kartu.add_child(v)
	v.add_child(UIKit.label("%s  [%s]" % [str(hb["nama"]), str(hb["jenis"])], 16))
	v.add_child(UIKit.muted("%s Anggaran acara: %s." % [str(hb["deskripsi"]), UIKit.rupiah(int(hb["anggaran"]))]))
	if selesai:
		v.add_child(UIKit.label("✔ Kepanitiaan telah diselesaikan.", 14, UIKit.C_OK))
	elif peran == "":
		var baris := UIKit.hbox(8)
		var b1 := UIKit.button("Daftar sebagai Anggota", func() -> void: minta.emit("panitia_daftar", {"id": id_hb, "peran": "anggota"}))
		var b2 := UIKit.button("Daftar sebagai Ketua", func() -> void: minta.emit("panitia_daftar", {"id": id_hb, "peran": "ketua"}), true)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baris.add_child(b1)
		baris.add_child(b2)
		v.add_child(baris)
	else:
		v.add_child(UIKit.label("Peran Anda: %s panitia" % peran, 14, UIKit.C_ACCENT))
		v.add_child(UIKit.button("Jalankan Kepanitiaan (decision card)", func() -> void: minta.emit("panitia_selesai", {"id": id_hb}), true))
	tambah(kartu)
