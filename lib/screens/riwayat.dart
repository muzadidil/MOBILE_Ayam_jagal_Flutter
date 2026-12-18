import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../widgets/format.dart';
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

  static const _ikon = {
    'beli': Icons.shopping_cart,
    'jual': Icons.local_shipping,
    'bayar': Icons.payments,
    'biaya': Icons.receipt_long,
    'susut': Icons.trending_down,
  };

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
                : ListView.separated(
                    itemCount: _baris.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final b = _baris[i];
                      return ListTile(
                        leading: Icon(_ikon[b['t']]),
                        title: Text(b['judul']),
                        subtitle: Text([tglTampil(b['d']['tanggal']), if ((b['isi'] as String).isNotEmpty) b['isi']]
                            .join(' · ')),
                        trailing: b['nilai'] == null
                            ? null
                            : Text(rp(b['nilai']), style: const TextStyle(fontWeight: FontWeight.bold)),
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => _form(b)));
                          _segarkan();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
