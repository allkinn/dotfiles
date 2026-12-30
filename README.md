# Dotfiles Hyprland

Konfigurasi Arch Linux ini memakai Hyprland Lua dan Quickshell. Tema awalnya Anime Night. Gunakan logo Arch → Tema untuk memilih CyberBox, Glassmorphism, atau Anime Night.

| Pintasan | Fungsi |
| --- | --- |
| Super + Spasi | Launcher Rofi |
| Super + D | Dashboard, mixer, timer, tangkapan layar |
| Super + R | Tracker |
| Super + A | Runa |

## Pemasangan

Folder konfigurasi di akar repo ditujukan ke `~/.config`. Isi `home/` ditujukan ke direktori home. Periksa perbedaan dengan konfigurasi lokal dan buat cadangan sebelum menyalin.

```bash
mkdir -p ~/.config ~/.local/share/resolusi27 ~/.cache ~/Pictures/Wallpapers
cp -a hypr quickshell cyber-themes rofi dunst kitty wlogout gtk-3.0 gtk-4.0 ~/.config/
cp -a home/.local home/Pictures ~/
mkdir -p ~/.config/rara
cp -n rara/config.example.toml ~/.config/rara/config.toml
cp -n quickshell/tracker/topik.example.txt ~/.local/share/resolusi27/topik.txt
```

Konfigurasi ini memakai jalur `/home/allkinn` di beberapa file. Sesuaikan jalur tersebut, nama monitor `eDP-1`, avatar SDDM, dan lokasi PDF Proof of Skill dengan mesin lu. Tracker membuat database lokal saat pertama dijalankan. Isi 12 baris `topik.txt` dengan topik bulanan lu.

## Dependensi

- Hyprland dengan konfigurasi Lua, Hypridle, Quickshell, Dunst, Rofi, Kitty, Awww, Wlogout, Cava, dan font Noto Sans, JetBrainsMono Nerd Font, Symbols Nerd Font serta DSEG7 Classic.
- NetworkManager, BlueZ, UPower, PipeWire, WirePlumber, brightnessctl, playerctl, power-profiles-daemon, Python dengan DBus dan PyGObject.
- Untuk tangkapan layar dan clipboard, siapkan grim, slurp, wl-clipboard, dan cliphist. Perekam video lokal bisa dibangun dengan `quickshell/dashboard/scripts/rebuild-recorder` jika sumber debug wf-recorder-git dan dependensi build tersedia.
- Pemilih tema memakai Catppuccin Mocha Green dan Lavender untuk GTK serta kursor. Tautkan `assets`, `gtk.css` dan `gtk-dark.css` di `~/.config/gtk-4.0` ke berkas dengan nama yang sama di `/usr/share/themes/catppuccin-mocha-lavender-standard+default/gtk-4.0/`. Setelah Awww berjalan, pilih Anime Night di Settings untuk menerapkan wallpaper.
- Untuk prompt Kitty, arahkan `STARSHIP_CONFIG` ke `~/.config/kitty/cyberbox/starship.toml`. Skrip `portrait.py` menampilkan gambar terminal jika dipanggil dari konfigurasi shell.

## Runa dan Waybar

Runa memakai contoh konfigurasi lokal dengan izin baca saja. Model suara dan virtualenv tetap lokal di `~/.local/share/codex-voice`. Lihat [panduan Runa](quickshell/rara/README.md) untuk konfigurasi dan dependensi tambahan.

Waybar tersedia sebagai alternatif. Salin `waybar/` dan `scripts/` ke `~/.config/` untuk memakai tema dan menu Waybar. Autostart Hyprland menjalankan bar Quickshell.
