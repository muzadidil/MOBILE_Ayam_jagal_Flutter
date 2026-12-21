import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/tema.dart';
import '../widgets/umum.dart';
import 'form_transaksi.dart';

final _db = AppDatabase.instance;

/// Semua catatan dalam satu daftar, terbaru di atas. Tekan untuk ubah/hapus.
class LayarRiwayat extends StatefulWidget {
  const LayarRiwayat({super.key});
  @override
  State<LayarRiwayat> createState() => _LayarRiwayatState();
}

class _LayarRiwayatState extends State<LayarRiwayat> {
  Periode _periode = Periode(DateTime(DateTime.now().year, DateTime.now().month));
  List<Map<String, dynamic>> _baris = [];

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final args = <Object?>[];
    var w = '1=1';
    if (_periode.dari != null) {
      w = 'x.tanggal BETWEEN ? AND ?';
      args.addAll([_periode.dari, _periode.sampai]);
    }
    Future<List<Map<String, dynamic>>> q(String s) => _db.sql(s.replaceAll('WHERE_', 'WHERE $w'), args);

    final beli = await q('SELECT x.*, k.nama AS nama FROM pembelian x JOIN kontak k ON k.id = x.broker_id WHERE_');
    final jual = await q('SELECT x.*, k.nama AS nama FROM penjualan x JOIN kontak k ON k.id = x.penjagal_id WHERE_');
    final bayar = await q('SELECT x.*, k.nama AS nama FROM pembayaran x JOIN kontak k ON k.id = x.kontak_id WHERE_');
    final biaya = await q('SELECT x.* FROM biaya x WHERE_');
    final susut = await q('SELECT x.* FROM susut x WHERE_');

    final semua = <Map<String, dynamic>>[
      for (final r in beli)
        {'t': 'beli', 'd': r, 'judul': 'Beli dari ${r['nama']}', 'isi': '${kg(r['kg'])} x ${rp(r['harga_kg'])}',
         'nilai': ((r['kg'] as num) * (r['harga_kg'] as num)).round()},
      for (final r in jual)
        {'t': 'jual', 'd': r, 'judul': 'Jual ke ${r['nama']}', 'isi': '${kg(r['kg'])} x ${rp(r['harga_kg'])}',
         'nilai': ((r['kg'] as num) * (r['harga_kg'] as num)).round()},
      for (final r in bayar)
        {'t': 'bayar', 'd': r,
         'judul': r['arah'] == 'masuk' ? 'Terima bayar dari ${r['nama']}' : 'Bayar ke ${r['nama']}',
         'isi': r['catatan'] ?? '', 'nilai': r['jumlah']},
      for (final r in biaya)
        {'t': 'biaya', 'd': r, 'judul': 'Biaya: ${r['kategori']}', 'isi': r['catatan'] ?? '', 'nilai': r['jumlah']},
      for (final r in susut)
        {'t': 'susut', 'd': r, 'judul': 'Susut / mati', 'isi': '${kg(r['kg'])} · ${r['ekor']} ekor', 'nilai': null},
    ];
    semua.sort((a, b) {
      final c = (b['d']['tanggal'] as String).compareTo(a['d']['tanggal'] as String);
      return c != 0 ? c : (b['d']['id'] as int).compareTo(a['d']['id'] as int);
    });
    setState(() => _baris = semua);
  }

  /// Ikon dan warna tiap jenis catatan, sama dengan tombol di beranda.
  (IconData, Rona) _gaya(Map<String, dynamic> b) {
    switch (b['t']) {
      case 'beli':
        return (Icons.shopping_cart_rounded, Rona.biru);
      case 'jual':
        return (Icons.local_shipping_rounded, Rona.hijau);
      case 'bayar':
        return b['d']['arah'] == 'masuk'
            ? (Icons.payments_rounded, Rona.tosca)
            : (Icons.send_rounded, Rona.oranye);
      case 'biaya':
        return (Icons.local_gas_station_rounded, Rona.merah);
      default:
        return (Icons.heart_broken_rounded, Rona.ungu);
    }
  }

  String _labelTanggal(String t) {
    final d = DateTime.parse(t);
    final kini = DateTime.now();
    final selisih = DateTime(kini.year, kini.month, kini.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    final teks = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
    if (selisih == 0) return 'Hari ini · $teks';
    if (selisih == 1) return 'Kemarin · $teks';
    return teks;
  }

  Widget _form(Map<String, dynamic> b) {
    final d = b['d'] as Map<String, dynamic>;
    switch (b['t']) {
      case 'beli':
        return FormBeli(data: d);
      case 'jual':
        return FormJual(data: d);
      case 'bayar':
        return FormBayar(arah: d['arah'], data: d);
      case 'biaya':
        return FormBiaya(data: d);
      default:
        return FormSusut(data: d);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sisipkan judul tanggal setiap kali tanggal berganti.
    // String = judul tanggal, Map = satu catatan.
    final entri = <Object>[];
    String? tglSebelum;
    for (final b in _baris) {
      final t = b['d']['tanggal'] as String;
      if (t != tglSebelum) {
        entri.add(t);
        tglSebelum = t;
      }
      entri.add(b);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Catatan')),
      body: Column(
        children: [
          PemilihPeriode(
              periode: _periode,
              onBerubah: (p) {
                _periode = p;
                _segarkan();
              }),
          Expanded(
            child: _baris.isEmpty
                ? const KosongInfo('Belum ada catatan di periode ini.')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: entri.length,
                    itemBuilder: (_, i) {
                      final e = entri[i];
                      if (e is String) {
                        return Padding(
                          padding: EdgeInsets.fromLTRB(6, i == 0 ? 6 : 14, 6, 8),
                          child: Text(
                            _labelTanggal(e),
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w800, color: Warna.utamaTeks),
                          ),
                        );
                      }
                      final b = e as Map<String, dynamic>;
                      final (ikon, rona) = _gaya(b);
                      final isi = b['isi'] as String;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Kartu(
                          bayangan: false,
                          sudut: 18,
                          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => _form(b)));
                            _segarkan();
                          },
                          child: Row(
                            children: [
                              Lencana(ikon, rona, ukuran: 42, lembut: true),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(b['judul'],
                                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                    if (isi.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(isi,
                                            style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                                      ),
                                  ],
                                ),
                              ),
                              if (b['nilai'] != null) ...[
                                const SizedBox(width: 8),
                                Text(rp(b['nilai']),
                                    style: const TextStyle(
                                        fontSize: 15.5, fontWeight: FontWeight.w800, fontFeatures: angkaRata)),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
