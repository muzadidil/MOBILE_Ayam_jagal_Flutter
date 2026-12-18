import '../data/database.dart';

/// Semua hitungan laporan ada di sini, supaya layar tinggal menampilkan.
///
/// Prinsip sederhananya:
/// - Beli dari broker  -> utang ke broker bertambah.
/// - Jual ke penjagal  -> piutang penjagal bertambah.
/// - Pembayaran        -> mengurangi utang/piutang dan mengubah saldo kas/bank.
/// - Biaya             -> mengurangi saldo kas/bank dan mengurangi laba.

const kategoriBiaya = [
  'Sopir',
  'Kernet',
  'Solar',
  'Uang makan',
  'Gaji karyawan',
  'Servis / perbaikan mobil',
  'Lain-lain',
  kategoriBayarPajak,
  kategoriPrive,
];

/// Dua kategori ini bukan biaya usaha, jadi tidak mengurangi laba.
const kategoriBayarPajak = 'Bayar pajak';
const kategoriPrive = 'Ambil pribadi (prive)';

final _db = AppDatabase.instance;

String _antara(String kolom, String? dari, String? sampai, List<Object?> args) {
  final s = <String>[];
  if (dari != null) {
    s.add('$kolom >= ?');
    args.add(dari);
  }
  if (sampai != null) {
    s.add('$kolom <= ?');
    args.add(sampai);
  }
  return s.isEmpty ? '1=1' : s.join(' AND ');
}

Future<num> _jumlah(String sql, List<Object?> args) async {
  final r = await _db.sql(sql, args);
  return (r.first['n'] as num?) ?? 0;
}

Future<int> totalPenjualan({String? dari, String? sampai}) async {
  final a = <Object?>[];
  final w = _antara('tanggal', dari, sampai, a);
  return (await _jumlah('SELECT SUM(ROUND(kg * harga_kg)) AS n FROM penjualan WHERE $w', a)).round();
}

Future<int> totalPembelian({String? dari, String? sampai}) async {
  final a = <Object?>[];
  final w = _antara('tanggal', dari, sampai, a);
  return (await _jumlah('SELECT SUM(ROUND(kg * harga_kg)) AS n FROM pembelian WHERE $w', a)).round();
}

Future<double> _totalKg(String tabel, {String? dari, String? sampai}) async {
  final a = <Object?>[];
  final w = _antara('tanggal', dari, sampai, a);
  return (await _jumlah('SELECT SUM(kg) AS n FROM $tabel WHERE $w', a)).toDouble();
}

Future<int> _totalEkor(String tabel, {String? dari, String? sampai}) async {
  final a = <Object?>[];
  final w = _antara('tanggal', dari, sampai, a);
  return (await _jumlah('SELECT SUM(ekor) AS n FROM $tabel WHERE $w', a)).round();
}

Future<double> persenPph() async =>
    double.tryParse(await _db.ambilPengaturan('pph_persen') ?? '0.5') ?? 0.5;

Future<int> selisihHargaDefault() async =>
    int.tryParse(await _db.ambilPengaturan('selisih_harga') ?? '500') ?? 500;

/// Sisa ayam yang belum terjual sampai tanggal tertentu.
class Stok {
  final double kg;
  final int nilai;
  final double hargaRata;
  Stok(this.kg, this.nilai, this.hargaRata);
}

Future<Stok> stokSampai(String? sampai) async {
  final kgBeli = await _totalKg('pembelian', sampai: sampai);
  final kgJual = await _totalKg('penjualan', sampai: sampai);
  final kgSusut = await _totalKg('susut', sampai: sampai);
  final rupiahBeli = await totalPembelian(sampai: sampai);
  final rata = kgBeli > 0 ? rupiahBeli / kgBeli : 0.0;
  var sisa = kgBeli - kgJual - kgSusut;
  if (sisa < 0.01) sisa = 0; // tidak mungkin minus; anggap habis
  return Stok(sisa, (sisa * rata).round(), rata);
}

String? _sehariSebelum(String? tgl) {
  if (tgl == null) return null;
  final d = DateTime.parse(tgl).subtract(const Duration(days: 1));
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class LabaRugi {
  int penjualan = 0;
  int pembelian = 0;
  int stokAwal = 0;
  int stokAkhir = 0;
  int get hargaPokok => stokAwal + pembelian - stokAkhir;
  int get labaKotor => penjualan - hargaPokok;
  Map<String, int> biaya = {};
  int get totalBiaya => biaya.values.fold(0, (a, b) => a + b);
  int get labaSebelumPajak => labaKotor - totalBiaya;
  double persenPajak = 0;
  int get pajak => (penjualan * persenPajak / 100).round();
  int get labaBersih => labaSebelumPajak - pajak;

  double kgBeli = 0, kgJual = 0, kgSusut = 0;
  int ekorBeli = 0, ekorJual = 0, ekorMati = 0;
  double hargaRataBeli = 0;
  int get nilaiSusut => (kgSusut * hargaRataBeli).round();
}

Future<LabaRugi> hitungLabaRugi({String? dari, String? sampai}) async {
  final lr = LabaRugi();
  lr.penjualan = await totalPenjualan(dari: dari, sampai: sampai);
  lr.pembelian = await totalPembelian(dari: dari, sampai: sampai);
  lr.stokAwal = dari == null ? 0 : (await stokSampai(_sehariSebelum(dari))).nilai;
  final akhir = await stokSampai(sampai);
  lr.stokAkhir = akhir.nilai;
  lr.hargaRataBeli = akhir.hargaRata;

  final a = <Object?>[];
  final w = _antara('tanggal', dari, sampai, a);
  final rows = await _db.sql(
      'SELECT kategori, SUM(jumlah) AS n FROM biaya WHERE $w GROUP BY kategori', a);
  final map = {for (final r in rows) r['kategori'] as String: (r['n'] as num).round()};
  for (final k in kategoriBiaya) {
    if (k == kategoriBayarPajak || k == kategoriPrive) continue;
    if ((map[k] ?? 0) != 0) lr.biaya[k] = map[k]!;
  }
  // Kategori lama/lain yang tidak ada di daftar tetap dihitung.
  for (final e in map.entries) {
    if (!kategoriBiaya.contains(e.key)) lr.biaya[e.key] = e.value;
  }
  lr.persenPajak = await persenPph();

  lr.kgBeli = await _totalKg('pembelian', dari: dari, sampai: sampai);
  lr.kgJual = await _totalKg('penjualan', dari: dari, sampai: sampai);
  lr.kgSusut = await _totalKg('susut', dari: dari, sampai: sampai);
  lr.ekorBeli = await _totalEkor('pembelian', dari: dari, sampai: sampai);
  lr.ekorJual = await _totalEkor('penjualan', dari: dari, sampai: sampai);
  lr.ekorMati = await _totalEkor('susut', dari: dari, sampai: sampai);
  return lr;
}

/// Saldo tiap kontak. Penjagal: piutang (dia utang ke kita).
/// Broker: utang (kita utang ke dia).
Future<List<Map<String, dynamic>>> saldoKontak(String jenis, {String? sampai}) async {
  final args = <Object?>[];
  final tglJual = sampai == null ? '' : 'AND tanggal <= ?';
  final tglBayar = sampai == null ? '' : 'AND tanggal <= ?';
  final tabel = jenis == 'penjagal' ? 'penjualan' : 'pembelian';
  final kolom = jenis == 'penjagal' ? 'penjagal_id' : 'broker_id';
  final arah = jenis == 'penjagal' ? 'masuk' : 'keluar';
  if (sampai != null) args.add(sampai);
  if (sampai != null) args.add(sampai);
  args.add(jenis);
  final rows = await _db.sql('''
    SELECT k.*,
      COALESCE((SELECT SUM(ROUND(kg * harga_kg)) FROM $tabel t
                WHERE t.$kolom = k.id $tglJual), 0) AS tagihan,
      COALESCE((SELECT SUM(jumlah) FROM pembayaran b
                WHERE b.kontak_id = k.id AND b.arah = '$arah' $tglBayar), 0) AS dibayar
    FROM kontak k WHERE k.jenis = ? ORDER BY k.nama COLLATE NOCASE''', args);
  return [
    for (final r in rows)
      {
        ...r,
        'saldo': ((r['tagihan'] as num) - (r['dibayar'] as num)).round(),
      }
  ];
}

Future<List<Map<String, dynamic>>> saldoAkun({String? sampai}) async {
  final akun = await _db.semua('akun_kas', orderBy: 'id');
  final hasil = <Map<String, dynamic>>[];
  for (final a in akun) {
    final args = <Object?>[a['id']];
    final w = sampai == null ? '' : 'AND tanggal <= ?';
    if (sampai != null) args.add(sampai);
    final masuk = await _jumlah(
        "SELECT SUM(jumlah) AS n FROM pembayaran WHERE akun_kas_id = ? AND arah = 'masuk' $w", args);
    final keluar = await _jumlah(
        "SELECT SUM(jumlah) AS n FROM pembayaran WHERE akun_kas_id = ? AND arah = 'keluar' $w", args);
    final biaya = await _jumlah('SELECT SUM(jumlah) AS n FROM biaya WHERE akun_kas_id = ? $w', args);
    hasil.add({
      ...a,
      'saldo': ((a['saldo_awal'] as num) + masuk - keluar - biaya).round(),
    });
  }
  return hasil;
}

/// Mutasi satu akun kas/bank, seperti rekening koran.
Future<List<Map<String, dynamic>>> mutasiAkun(int akunId, {String? dari, String? sampai}) async {
  final a = <Object?>[akunId];
  final w = _antara('b.tanggal', dari, sampai, a);
  final a2 = <Object?>[akunId];
  final w2 = _antara('tanggal', dari, sampai, a2);
  final bayar = await _db.sql('''
    SELECT b.tanggal, b.arah, b.jumlah, b.catatan, k.nama AS kontak, k.jenis
    FROM pembayaran b JOIN kontak k ON k.id = b.kontak_id
    WHERE b.akun_kas_id = ? AND $w''', a);
  final biaya = await _db.sql('SELECT * FROM biaya WHERE akun_kas_id = ? AND $w2', a2);
  final list = <Map<String, dynamic>>[
    for (final b in bayar)
      {
        'tanggal': b['tanggal'],
        'keterangan': b['arah'] == 'masuk'
            ? 'Terima dari ${b['kontak']}'
            : 'Bayar ke ${b['kontak']}',
        'catatan': b['catatan'],
        'masuk': b['arah'] == 'masuk' ? b['jumlah'] : 0,
        'keluar': b['arah'] == 'keluar' ? b['jumlah'] : 0,
      },
    for (final b in biaya)
      {
        'tanggal': b['tanggal'],
        'keterangan': 'Biaya: ${b['kategori']}',
        'catatan': b['catatan'],
        'masuk': 0,
        'keluar': b['jumlah'],
      },
  ];
  list.sort((x, y) => (x['tanggal'] as String).compareTo(y['tanggal'] as String));
  return list;
}

class Neraca {
  final List<MapEntry<String, int>> aset = [];
  final List<MapEntry<String, int>> kewajiban = [];
  int get totalAset => aset.fold(0, (a, e) => a + e.value);
  int get totalKewajiban => kewajiban.fold(0, (a, e) => a + e.value);
  int get modal => totalAset - totalKewajiban;
}

Future<Neraca> hitungNeraca({String? sampai}) async {
  final n = Neraca();
  for (final a in await saldoAkun(sampai: sampai)) {
    n.aset.add(MapEntry(a['nama'] as String, a['saldo'] as int));
  }
  final piutang = (await saldoKontak('penjagal', sampai: sampai))
      .fold<int>(0, (s, r) => s + (r['saldo'] as int));
  n.aset.add(MapEntry('Piutang penjagal', piutang));
  final stok = await stokSampai(sampai);
  if (stok.nilai != 0) n.aset.add(MapEntry('Sisa ayam belum terjual', stok.nilai));

  final utangBroker = (await saldoKontak('broker', sampai: sampai))
      .fold<int>(0, (s, r) => s + (r['saldo'] as int));
  n.kewajiban.add(MapEntry('Utang ke broker', utangBroker));

  final persen = await persenPph();
  if (persen > 0) {
    final omzet = await totalPenjualan(sampai: sampai);
    final a = <Object?>[kategoriBayarPajak];
    final w = sampai == null ? '' : 'AND tanggal <= ?';
    if (sampai != null) a.add(sampai);
    final sudahBayar = await _jumlah('SELECT SUM(jumlah) AS n FROM biaya WHERE kategori = ? $w', a);
    n.kewajiban.add(MapEntry('Utang pajak PPh Final (perkiraan)',
        (omzet * persen / 100 - sudahBayar).round()));
  }

  for (final p in await _db.semua('pos_neraca', orderBy: 'id')) {
    final e = MapEntry(p['nama'] as String, (p['nilai'] as num).round());
    (p['jenis'] == 'aset' ? n.aset : n.kewajiban).add(e);
  }
  return n;
}
