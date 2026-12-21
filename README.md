# Catatan Ayam (Flutter, Android)

Aplikasi sederhana untuk **pengirim ayam**: beli ayam dari broker, jual (utang dulu) ke banyak penjagal, lalu catat siapa yang sudah bayar. Semua data disimpan di HP.

## Isi aplikasi

Layar utama hanya berisi tombol besar:

- **Beli Ayam**: ayam dari broker (otomatis jadi utang ke broker).
- **Jual Ayam**: ayam ke penjagal (otomatis jadi utang penjagal). Harga jual terisi otomatis = harga beli terakhir + selisih (default Rp500/kg).
- **Terima Bayar**: penjagal membayar, pilih masuk ke Tunai atau rekening bank.
- **Bayar Broker**: bayar utang ke broker.
- **Biaya**: sopir, kernet, solar, uang makan, gaji, servis mobil, dll.
- **Susut / Mati**: berat susut atau ayam mati di jalan.
- **Utang Penjagal / Utang ke Broker**: sisa utang tiap orang dan riwayatnya.
- **Laporan Untung**: Laba Rugi per bulan.
- **Riwayat**: semua catatan, bisa diubah atau dihapus.

Yang rumit ada di **Pengaturan** (ikon gerigi):

- Uang tunai & rekening bank (BCA, Mandiri, dll. + nomor rekening + saldo awal). Tiap rekening punya mutasi seperti rekening koran, jadi mudah dicocokkan dengan mutasi bank.
- Daftar penjagal dan broker, termasuk **Tempel banyak nama sekaligus** (satu nama per baris).
- Aset & pinjaman (mobil, peralatan, pinjaman bank) untuk Neraca.
- Harga & pajak: selisih harga jual default dan persen PPh Final (default 0,5%).
- Neraca, Ekspor ke Excel, Cadangkan ke Google Drive, Pulihkan dari cadangan.

## Cadangan ke Google Drive

Pengaturan → **Cadangkan ke Google Drive** → pilih **Drive** di menu bagikan. Untuk memulihkan, unduh file `.db` dari Drive lalu Pengaturan → **Pulihkan dari cadangan**. Tidak perlu akun Google Cloud.

## Data awal

Repositori ini publik, jadi **nama penjagal, broker, dan nomor rekening asli tidak disimpan di sini**. Isi lewat aplikasi: Pengaturan → Tempel banyak nama sekaligus, dan Pengaturan → Uang tunai & rekening bank.

## Package yang dipakai

| Package | Untuk |
|---|---|
| sqflite, path, path_provider | Database di HP |
| intl | Format rupiah dan tanggal Indonesia |
| excel | Membuat file Excel |
| share_plus | Mengirim file ke Drive/WhatsApp/email |
| file_picker | Memilih file cadangan saat memulihkan |

## Tampilan

- Tema terang (krem dan oranye), sengaja tanpa warna gelap, juga saat HP memakai mode gelap: `lib/widgets/tema.dart`.
- Huruf Plus Jakarta Sans (lisensi SIL OFL) di `assets/fonts`.
- Logo (ayam, pisau jagal, pena) tersimpan di `desain/logo_jagal.png`. Ikon aplikasi (termasuk ikon adaptif dan monokrom), logo layar pembuka, dan gambar di `assets/logo/` dibuat dari berkas itu. Kalau logo diganti, timpa berkas tersebut lalu jalankan `python desain/olah_logo.py` (butuh Python 3 + Pillow).
- Tiap jenis catatan punya warna tetap: beli biru, jual hijau, terima bayar tosca, bayar broker oranye, biaya merah, susut ungu.

## Cara menjalankan

Butuh Flutter 3.50.3 (sama dengan GitHub Actions).

```
flutter pub get
flutter run
```

Membuat APK:

```
flutter build apk --release
```

File APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Kunci tanda tangan APK

Kunci tanda tangan sengaja ikut di repo (`android/key.properties` dan `android/app/catatan-ayam.jks`), supaya APK dari komputer mana pun dan dari GitHub Actions bertanda tangan sama. Dengan begitu APK baru bisa dipasang menimpa versi lama tanpa menghapus aplikasi, jadi data di HP tetap aman.

Jangan ganti atau hapus kedua file itu. Kalau kuncinya berubah, aplikasi di HP harus dihapus dulu (datanya ikut hilang) sebelum versi baru bisa dipasang.

## Belum dibuat

- Kirim nota lewat WhatsApp (ditunda).
