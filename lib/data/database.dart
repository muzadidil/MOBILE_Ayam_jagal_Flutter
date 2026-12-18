import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Semua data aplikasi disimpan di satu file SQLite di HP.
///
/// Analogi: file ini seperti satu buku besar. Tiap "tabel" adalah satu bab
/// (pembelian, penjualan, pembayaran, dst).
///
/// Uang disimpan sebagai angka bulat (rupiah), berat (kg) boleh desimal,
/// tanggal disimpan sebagai teks 'yyyy-MM-dd' supaya mudah diurutkan.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const namaFile = 'ayam_jagal.db';
  static const versi = 1;

  Database? _db;

  Future<Database> get db async => _db ??= await _buka();

  Future<String> lokasiFile() async =>
      p.join(await getDatabasesPath(), namaFile);

  Future<Database> _buka() async {
    return openDatabase(
      await lokasiFile(),
      version: versi,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _buatTabel,
    );
  }

  Future<void> _buatTabel(Database db, int version) async {
    // Master akun kas: uang tunai dan rekening bank (BCA, Mandiri, dll).
    await db.execute('''
      CREATE TABLE akun_kas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        jenis TEXT NOT NULL DEFAULT 'Bank',
        bank TEXT,
        no_rekening TEXT,
        atas_nama TEXT,
        saldo_awal INTEGER NOT NULL DEFAULT 0
      )''');
    // Master kontak: broker (tempat beli) dan penjagal (pembeli).
    await db.execute('''
      CREATE TABLE kontak (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        jenis TEXT NOT NULL,
        hp TEXT,
        catatan TEXT
      )''');
    // Pembelian dari broker. Otomatis jadi utang ke broker.
    await db.execute('''
      CREATE TABLE pembelian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        broker_id INTEGER NOT NULL REFERENCES kontak(id),
        ekor INTEGER NOT NULL DEFAULT 0,
        kg REAL NOT NULL,
        harga_kg INTEGER NOT NULL,
        catatan TEXT
      )''');
    // Penjualan ke penjagal. Otomatis jadi piutang penjagal.
    await db.execute('''
      CREATE TABLE penjualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        penjagal_id INTEGER NOT NULL REFERENCES kontak(id),
        ekor INTEGER NOT NULL DEFAULT 0,
        kg REAL NOT NULL,
        harga_kg INTEGER NOT NULL,
        catatan TEXT
      )''');
    // Pembayaran: 'masuk' = penjagal bayar, 'keluar' = kita bayar broker.
    await db.execute('''
      CREATE TABLE pembayaran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        kontak_id INTEGER NOT NULL REFERENCES kontak(id),
        arah TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        akun_kas_id INTEGER NOT NULL REFERENCES akun_kas(id),
        catatan TEXT
      )''');
    // Biaya operasional: sopir, kernet, solar, makan, gaji, servis, dll.
    await db.execute('''
      CREATE TABLE biaya (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        kategori TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        akun_kas_id INTEGER NOT NULL REFERENCES akun_kas(id),
        catatan TEXT
      )''');
    // Pos neraca lain yang diisi manual: mobil, peralatan, pinjaman bank.
    await db.execute('''
      CREATE TABLE pos_neraca (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jenis TEXT NOT NULL,
        nama TEXT NOT NULL,
        nilai INTEGER NOT NULL,
        catatan TEXT
      )''');

    // Susut berat / ayam mati di jalan. Mengurangi sisa ayam (stok).
    await db.execute('''
      CREATE TABLE susut (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        ekor INTEGER NOT NULL DEFAULT 0,
        kg REAL NOT NULL,
        catatan TEXT
      )''');
    // Pengaturan sederhana (kunci = nilai), misalnya selisih harga default.
    await db.execute('''
      CREATE TABLE pengaturan (
        kunci TEXT PRIMARY KEY,
        nilai TEXT
      )''');

    await db.insert('pengaturan', {'kunci': 'selisih_harga', 'nilai': '500'});
    await db.insert('akun_kas', {
      'nama': 'Kas Tunai',
      'jenis': 'Tunai',
      'saldo_awal': 0,
    });
    // Nomor rekening sengaja kosong: diisi sendiri di Pengaturan.
    await db.insert('akun_kas', {
      'nama': 'BCA',
      'jenis': 'Bank',
      'bank': 'BCA',
      'saldo_awal': 0,
    });
  }

  // ---------- Fungsi umum (dipakai semua layar) ----------

  Future<List<Map<String, dynamic>>> semua(String tabel,
      {String? where, List<Object?>? args, String? orderBy}) async {
    final d = await db;
    return d.query(tabel, where: where, whereArgs: args, orderBy: orderBy);
  }

  Future<List<Map<String, dynamic>>> sql(String query,
      [List<Object?>? args]) async {
    final d = await db;
    return d.rawQuery(query, args);
  }

  /// Simpan data. Kalau ada 'id' berarti ubah, kalau tidak berarti tambah.
  Future<int> simpan(String tabel, Map<String, dynamic> data) async {
    final d = await db;
    final id = data['id'];
    if (id == null) {
      final isi = Map<String, dynamic>.from(data)..remove('id');
      return d.insert(tabel, isi);
    }
    await d.update(tabel, data, where: 'id = ?', whereArgs: [id]);
    return id as int;
  }

  Future<void> hapus(String tabel, int id) async {
    final d = await db;
    await d.delete(tabel, where: 'id = ?', whereArgs: [id]);
  }

  /// Hitung berapa transaksi yang memakai satu master (untuk cegah hapus).
  Future<int> jumlahPemakaian(String tabel, String kolom, int id) async {
    final r = await sql('SELECT COUNT(*) AS n FROM $tabel WHERE $kolom = ?', [id]);
    return (r.first['n'] as int?) ?? 0;
  }

  Future<String?> ambilPengaturan(String kunci) async {
    final r = await semua('pengaturan', where: 'kunci = ?', args: [kunci]);
    return r.isEmpty ? null : r.first['nilai'] as String?;
  }

  Future<void> simpanPengaturan(String kunci, String nilai) async {
    final d = await db;
    await d.insert('pengaturan', {'kunci': kunci, 'nilai': nilai},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------- Cadangan ----------

  Future<void> tutup() async {
    await _db?.close();
    _db = null;
  }

  /// Ganti seluruh data dengan isi file cadangan.
  Future<void> pulihkanDari(List<int> isiFile) async {
    final lokasi = await lokasiFile();
    await tutup();
    // Simpan salinan data lama, berjaga-jaga kalau salah pilih file.
    if (await File(lokasi).exists()) {
      await File(lokasi).copy('$lokasi.sebelum_pulihkan');
    }
    await File(lokasi).writeAsBytes(isiFile, flush: true);
    // Buang file pendamping lama supaya tidak bercampur dengan data baru.
    for (final akhiran in ['-journal', '-wal', '-shm']) {
      final f = File('$lokasi$akhiran');
      if (await f.exists()) await f.delete();
    }
    await db;
  }
}
