# Rara di Hyprland

Super+A membuka panel dan memulai satu rekaman. Super+A lagi atau × menutup panel dan membatalkan giliran. Tombol Stop rekaman mengakhiri ucapan dan mengirim transkrip. Rekaman juga berakhir setelah jeda sekitar 0,85 detik, 10 detik tanpa ucapan, atau 45 detik total. Tekan Bicara untuk giliran berikutnya. Ketik pesan membuka kolom teks.

## Komponen

- `~/.local/bin/rara` memanggil Quickshell melalui IPC dan memulai proses jika belum ada.
- `shell.qml` mengatur tampilan, transkrip, tombol dan indikator.
- `core.py` mengatur satu giliran, pembatalan, dan respons.
- `voice.py` memproses audio di memori dengan parec, Silero, Whisper dan Piper. Model lokal dan lingkungan Python yang sudah ada berada di `~/.local/share/codex-voice`.
- `agent.py` menangani izin dan perintah lokal. Jadwal dibaca dari SQLite Tracking dalam mode baca saja. Aplikasi dipilih dari daftar tetap, tanpa shell atau argumen dari teks pengguna.
- `providers.py` menangani koneksi model. Hanya pesan percakapan yang masuk ke riwayat model. Perintah lokal, isi database dan audio diproses di laptop. Riwayat disimpan di RAM dan dibersihkan saat memilih Percakapan baru atau mengganti profil model.

## Konfigurasi

Edit `~/.config/rara/config.toml` saat panel tertutup. Perubahan berlaku pada giliran berikutnya. Pertahankan `provider = "local"` untuk mode lokal. Untuk perintah lokal, coba “cek jadwal”, “buka Tracking”, “buka Firefox”, “buka alarm”, atau “jam berapa”.

Untuk Ollama, set `provider = "ollama"` dan `model` sesuai model yang kamu punya. Jalankan server Ollama lokal. Endpoint kosong menggunakan `http://127.0.0.1:11434/api/chat`.

Untuk API yang mendukung Chat Completions, set `provider = "openai_compatible"`, isi `model` dan `endpoint` dengan URL lengkap HTTPS. Teks pertanyaan kompleks dan riwayat percakapan model dikirim ke penyedia pilihanmu. Biaya mengikuti penyedia. Simpan kunci di keyring dengan perintah ini, lalu masukkan kunci lewat prompt interaktif.

```bash
secret-tool store --label="Rara API" service rara profile rara
```

Untuk provider lain gunakan `keyring_id` berbeda dan ganti argumen terakhir perintah di atas. Alternatifnya gunakan variabel lingkungan `RARA_API_KEY` pada proses Rara. Hindari menaruh kunci di TOML, kode, atau Git. Untuk adapter baru, tambahkan fungsi di `providers.py` yang menerima konfigurasi dan pesan lalu mengembalikan teks, kemudian daftarkan di `ADAPTERS`.

## Pemeliharaan

`qs log -c rara` menampilkan log panel. Untuk memuat ulang Python, tutup panel dan jalankan `qs kill -c rara`, kemudian tekan Super+A. Untuk mengembalikan pintasan sebelumnya, ganti perintah Super+A di `~/.config/hypr/modules/keybinds.lua` dengan `kitty --title Codex codex` lalu jalankan `hyprctl reload`.
