# Runa di Arch Linux dan Hyprland

Super+A saat ini menjalankan `~/.local/bin/rara`. Gunakan overlay dan proses Python yang sudah ada sebagai dasar. Kerjakan satu tahap per perubahan. Simpan salinan konfigurasi sebelum mengubah pintasan. Semua tahap awal berjalan tanpa API berbayar.

## 1. Perintah lokal

Pertahankan daftar aplikasi dan izin di `~/.config/rara/config.toml`. Uji “Cek jadwal”, “Buka Tracking”, dan “Buka Firefox” lewat kolom teks. Periksa pembacaan SQLite dalam mode baca saja. Cocokkan jadwal dengan Super+R, termasuk TA lanjutan pukul 14.00 yang belum dibaca oleh adapter lama. Pisahkan perintah lokal dari riwayat model.

Lulus jika ketiga perintah berjalan dengan provider lokal, izin yang dimatikan dihormati, dan aplikasi di luar daftar ditolak. Uji juga jadwal besok saat belum ada rencana tersimpan.

## 2. Satu giliran suara

Pakai ulang `voice.py`, Whisper, Silero dan Piper. Tekan Super+A, ucapkan “Cek jadwal”, tunggu jeda, lalu cocokkan transkrip dan suara. Uji mikrofon fisik bersama pengguna. Periksa indikator rekaman, tombol Stop, pembatalan dengan ×, waktu habis tanpa ucapan, dan pembukaan ulang.

Lulus jika pengguna mendengar jawaban yang sesuai, mikrofon berhenti setelah satu giliran, dan menutup panel saat berbicara membatalkan perintah. Ukur waktu dari akhir ucapan sampai suara pertama.

## 3. Identitas Runa

Pusatkan nama dan gaya percakapan dalam satu konfigurasi. Gunakan nama Runa di panel, pesan lokal, dan instruksi model. Pertahankan model suara Indonesia dan jalur Super+A. Uji percakapan baru dan penghapusan riwayat sesi.

Lulus jika nama dan suara konsisten di seluruh jalur, termasuk ketika model diganti. Tahap ini menyelesaikan MVP lokal.

## 4. Model pilihan

Gunakan adapter Ollama atau Chat Completions yang sudah tersedia. Aktifkan setelah pengguna memilih model dan biaya. Kunci API disimpan di keyring. Uji pergantian provider dengan respons simulasi, lalu koneksi nyata sesuai pilihan pengguna.

Lulus jika model hanya menerima percakapan yang perlu dijawab, mengembalikan teks, dan tidak menjalankan tindakan. Ketika koneksi gagal, tiga perintah lokal tetap bekerja.

## 5. Tindakan yang mengubah data

Mulai dengan satu tindakan terbatas, misalnya menambahkan agenda. Tampilkan tanggal dan isi yang akan disimpan. Minta konfirmasi eksplisit di overlay. Batalkan saat panel ditutup, waktu konfirmasi habis, atau rincian berubah.

Lulus jika pembatalan tidak menulis data, persetujuan hanya berlaku untuk satu tindakan, dan pengulangan tidak membuat agenda ganda. Perintah shell bebas tetap di luar cakupan.
