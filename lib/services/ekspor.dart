import 'dart:io';

import 'package:excel/excel.dart' as xl;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/database.dart';
import '../widgets/format.dart';
import 'hitung.dart';

/// Ekspor ke Excel, cadangkan, dan pulihkan data.
///
/// Cadangan ke Google Drive memakai menu "Bagikan" bawaan HP:
/// file dibuat, lalu pengguna memilih "Drive" di daftar aplikasi.
/// Cara ini tidak butuh akun Google Cloud atau pengaturan rumit.

final _db = AppDatabase.instance;

String _cap() {
  final n = DateTime.now();
  String d(int x) => x.toString().padLeft(2, '0');
  return '${n.year}${d(n.month)}${d(n.day)}_${d(n.hour)}${d(n.minute)}';
}

xl.CellValue _sel(Object? v) {
  if (v == null) return xl.TextCellValue('');
  if (v is int) return xl.IntCellValue(v);
  if (v is double) return xl.DoubleCellValue(v);
  return xl.TextCellValue(v.toString());
}

void _tabel(xl.Excel e, String nama, List<String> judul, List<List<Object?>> baris) {
  final s = e[nama];
  s.appendRow([for (final j in judul) xl.TextCellValue(j)]);
  for (var c = 0; c < judul.length; c++) {
    s.cell(xl.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0)).cellStyle =
        xl.CellStyle(bold: true);
    s.setColumnWidth(c, 18);
  }
  for (final b in baris) {
    s.appendRow([for (final v in b) _sel(v)]);
  }
}

/// Buat file Excel lalu buka menu Bagikan (WhatsApp, Drive, email, dll).
Future<void> eksporExcel({String? dari, String? sampai, required String labelPeriode}) async {
  final e = xl.Excel.createExcel();
  final args = <Object?>[];
  var w = '1=1';
  if (dari != null) {
    w = 'x.tanggal BETWEEN ? AND ?';
    args.addAll([dari, sampai]);
  }

  // Laba Rugi
  final lr = await hitungLabaRugi(dari: dari, sampai: sampai);
  _tabel(e, 'Laba Rugi', ['Pos', 'Jumlah (Rp)', 'Keterangan'], [
    ['Periode', labelPeriode, ''],
    ['Penjualan', lr.penjualan, ''],
    ['Kulak (pembelian)', lr.pembelian, ''],
    ['Sisa ayam awal', lr.stokAwal, ''],
    ['Sisa ayam akhir', lr.stokAkhir, ''],
    ['Harga pokok ayam', lr.hargaPokok, 'Kulak + sisa awal - sisa akhir'],
    ['Laba kotor', lr.labaKotor, ''],
    ['BIAYA USAHA', null, ''],
    for (final b in lr.biaya.entries) [b.key, b.value, ''],
    ['Jumlah biaya usaha', lr.totalBiaya, ''],
    ['Laba sebelum pajak', lr.labaSebelumPajak, ''],
    ['PPh Final (perkiraan)', lr.pajak, '${lr.persenPajak}% dari penjualan'],
    ['Laba bersih', lr.labaBersih, ''],
    ['Susut / mati (kg)', lr.kgSusut, '± ${rp(lr.nilaiSusut)}, sudah masuk harga pokok'],
  ]);

  // Neraca
  final n = await hitungNeraca(sampai: sampai);
  _tabel(e, 'Neraca', ['Pos', 'Jumlah (Rp)'], [
    ['ASET', null],
    for (final a in n.aset) [a.key, a.value],
    ['Total aset', n.totalAset],
    ['KEWAJIBAN', null],
    for (final k in n.kewajiban) [k.key, k.value],
    ['Total kewajiban', n.totalKewajiban],
    ['MODAL', null],
    ['Modal pemilik', n.modal],
    ['Total kewajiban + modal', n.totalKewajiban + n.modal],
  ]);

  final beli = await _db.sql(
      'SELECT x.*, k.nama FROM pembelian x JOIN kontak k ON k.id = x.broker_id WHERE $w ORDER BY x.tanggal', args);
  _tabel(e, 'Pembelian', ['Tanggal', 'Broker', 'Ekor', 'Kg', 'Harga/kg', 'Total', 'Catatan'], [
    for (final r in beli)
      [r['tanggal'], r['nama'], r['ekor'], r['kg'], r['harga_kg'],
       ((r['kg'] as num) * (r['harga_kg'] as num)).round(), r['catatan']],
  ]);

  final jual = await _db.sql(
      'SELECT x.*, k.nama FROM penjualan x JOIN kontak k ON k.id = x.penjagal_id WHERE $w ORDER BY x.tanggal', args);
  _tabel(e, 'Penjualan', ['Tanggal', 'Penjagal', 'Ekor', 'Kg', 'Harga/kg', 'Total', 'Catatan'], [
    for (final r in jual)
      [r['tanggal'], r['nama'], r['ekor'], r['kg'], r['harga_kg'],
       ((r['kg'] as num) * (r['harga_kg'] as num)).round(), r['catatan']],
  ]);

  final bayar = await _db.sql('''
      SELECT x.*, k.nama, k.jenis, a.nama AS akun, a.no_rekening
      FROM pembayaran x JOIN kontak k ON k.id = x.kontak_id JOIN akun_kas a ON a.id = x.akun_kas_id
      WHERE $w ORDER BY x.tanggal''', args);
  _tabel(e, 'Pembayaran', ['Tanggal', 'Nama', 'Jenis', 'Masuk', 'Keluar', 'Rekening', 'No. rekening', 'Catatan'], [
    for (final r in bayar)
      [r['tanggal'], r['nama'], r['jenis'], r['arah'] == 'masuk' ? r['jumlah'] : 0,
       r['arah'] == 'keluar' ? r['jumlah'] : 0, r['akun'], r['no_rekening'], r['catatan']],
  ]);

  final biaya = await _db.sql('''
      SELECT x.*, a.nama AS akun FROM biaya x JOIN akun_kas a ON a.id = x.akun_kas_id
      WHERE $w ORDER BY x.tanggal''', args);
  _tabel(e, 'Biaya', ['Tanggal', 'Untuk', 'Jumlah', 'Dibayar dari', 'Catatan'], [
    for (final r in biaya) [r['tanggal'], r['kategori'], r['jumlah'], r['akun'], r['catatan']],
  ]);

  final susut = await _db.sql('SELECT x.* FROM susut x WHERE $w ORDER BY x.tanggal', args);
  _tabel(e, 'Susut', ['Tanggal', 'Kg', 'Ekor mati', 'Catatan'], [
    for (final r in susut) [r['tanggal'], r['kg'], r['ekor'], r['catatan']],
  ]);

  final pj = await saldoKontak('penjagal', sampai: sampai);
  final br = await saldoKontak('broker', sampai: sampai);
  _tabel(e, 'Piutang & Utang', ['Nama', 'Jenis', 'Total tagihan', 'Sudah dibayar', 'Sisa'], [
    for (final r in [...pj, ...br])
      [r['nama'], r['jenis'], (r['tagihan'] as num).round(), (r['dibayar'] as num).round(), r['saldo']],
  ]);

  final akun = await saldoAkun(sampai: sampai);
  _tabel(e, 'Saldo Rekening', ['Nama', 'Bank', 'No. rekening', 'Atas nama', 'Saldo awal', 'Saldo'], [
    for (final a in akun)
      [a['nama'], a['bank'], a['no_rekening'], a['atas_nama'], a['saldo_awal'], a['saldo']],
  ]);

  e.setDefaultSheet('Laba Rugi');
  e.delete('Sheet1');

  final bytes = e.encode();
  if (bytes == null) throw Exception('Gagal membuat file Excel');
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/pembukuan_ayam_${_cap()}.xlsx');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file.path)],
    title: 'Pembukuan ayam $labelPeriode',
  ));
}

/// Salin file data ke folder sementara lalu bagikan (pilih "Drive").
Future<void> cadangkanData() async {
  final asal = await _db.lokasiFile();
  await _db.tutup(); // tutup dulu supaya isi file lengkap
  final dir = await getTemporaryDirectory();
  final tujuan = File('${dir.path}/cadangan_ayam_${_cap()}.db');
  await File(asal).copy(tujuan.path);
  await _db.db; // buka lagi
  await SharePlus.instance.share(ShareParams(
    files: [XFile(tujuan.path)],
    title: 'Cadangan data ayam',
  ));
}

/// Pilih file cadangan (dari Drive / penyimpanan HP), lalu ganti semua data.
/// Mengembalikan false kalau dibatalkan, melempar error kalau file salah.
Future<bool> pilihFileCadangan(Future<bool> Function() konfirmasi) async {
  final f = await FilePicker.pickFile(dialogTitle: 'Pilih file cadangan');
  if (f == null) return false;
  final isi = await f.readAsBytes();
  const tanda = 'SQLite format 3';
  if (isi.length < 100 || String.fromCharCodes(isi.sublist(0, tanda.length)) != tanda) {
    throw Exception('File ini bukan file cadangan aplikasi.');
  }
  if (!await konfirmasi()) return false;
  await _db.pulihkanDari(isi);
  return true;
}
