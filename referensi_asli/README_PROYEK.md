# Simulator Guru SMA 3D

Simulator 3D karier guru SMA Indonesia, dari Guru Baru hingga Kepala Sekolah.
Godot 4.3+ (GDScript), 100% prosedural: tanpa aset eksternal, tanpa TTS. Target: Windows, Web (HTML5), Android.

## Menjalankan
1. Buka folder ini di Godot 4.3+ lalu tekan **F5**. Renderer: GL Compatibility.
2. Pertama kali, biarkan Godot mengimpor proyek agar `class_name` terdaftar.

## Kontrol
- PC: WASD / panah, **Shift** lari, **E** interaksi, **Esc** menu, scroll untuk zoom, klik lantai/objek untuk berjalan.
- Sentuh: joystick virtual (Pengaturan), ketuk lantai/objek.

## Alur
Title → Character Creation (nama, Pria/Wanita, mapel) → Gameplay → SK Promosi (XP 1.000 + Rep. Pimpinan 60 → Wakasek; XP 3.000 + Rep. 70 → Kepala Sekolah) → Ending (Akreditasi ≥ 90, bisa lanjut Endless).

## Tes otomatis
```
godot --headless --path . --import
godot --headless --path . -s res://tests/load_all.gd
godot --headless --path . res://tests/smoke.tscn
godot --headless --path . res://tests/features.tscn
```
Kode keluar 0 berarti lulus.

## Ekspor
Preset Web, Windows, dan Android ada di `export_presets.cfg`. CI GitHub Actions (`.github/workflows/build.yml`) menjalankan tes, mengekspor Web + Windows, dan menerbitkan Web ke GitHub Pages.
Android perlu keystore dan Android SDK, atur lewat editor.

## Struktur
- `scripts/` — g, data, ui_kit, mats, meshkit, art, human, scene3d, world, rain_fx, school_sim, school_view, main, title, hud, panel_base, modal, minigame, action_menu, chat_ui, ending
- `scripts/panels/` — jadwal, rpp, kegiatan, karir, wakasek, kepsek, guide, settings, slots
- `tests/`, `web/shell.html`, `.github/workflows/build.yml`
