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

## Cara menjalankan

```
flutter pub get
flutter run
```

Membuat APK:

```
flutter build apk --release
```

File APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Belum dibuat

- Kirim nota lewat WhatsApp (ditunda).
