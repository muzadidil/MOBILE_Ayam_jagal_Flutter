import 'package:material_ui/material_ui.dart';

import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/umum.dart';

/// Laporan Laba Rugi: untung atau rugi dalam satu periode.
class LayarLabaRugi extends StatefulWidget {
  const LayarLabaRugi({super.key});
  @override
  State<LayarLabaRugi> createState() => _LayarLabaRugiState();
}

class _LayarLabaRugiState extends State<LayarLabaRugi> {
  Periode _periode = Periode(DateTime(DateTime.now().year, DateTime.now().month));
  LabaRugi? _lr;

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final lr = await hitungLabaRugi(dari: _periode.dari, sampai: _periode.sampai);
    setState(() => _lr = lr);
  }

  @override
  Widget build(BuildContext context) {
    final lr = _lr;
    return Scaffold(
      appBar: AppBar(title: const Text('Laba Rugi')),
      body: lr == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                PemilihPeriode(
                    periode: _periode,
                    onBerubah: (p) {
                      _periode = p;
                      _segarkan();
                    }),
                Card(
                  margin: const EdgeInsets.all(12),
                  color: lr.labaBersih < 0 ? Colors.red.shade50 : Colors.green.shade50,
                  child: ListTile(
                    title: Text(lr.labaBersih < 0 ? 'RUGI' : 'UNTUNG'),
                    subtitle: Text(rp(lr.labaBersih),
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  ),
                ),
                BarisLaporan('Penjualan', lr.penjualan, tebal: true),
                BarisLaporan('Harga pokok ayam (kulak)', -lr.hargaPokok,
                    keterangan: lr.stokAwal == 0 && lr.stokAkhir == 0
                        ? null
                        : 'Kulak ${rp(lr.pembelian)}, sisa ayam awal ${rp(lr.stokAwal)}, '
                            'sisa ayam akhir ${rp(lr.stokAkhir)}'),
                BarisLaporan('Laba kotor', lr.labaKotor, tebal: true),
                const JudulBagian('BIAYA USAHA'),
                if (lr.biaya.isEmpty) const BarisLaporan('Belum ada biaya', 0, indent: 1),
                for (final e in lr.biaya.entries) BarisLaporan(e.key, -e.value, indent: 1),
                BarisLaporan('Jumlah biaya usaha', -lr.totalBiaya, tebal: true),
                const Divider(),
                BarisLaporan('Laba sebelum pajak', lr.labaSebelumPajak, tebal: true),
                if (lr.persenPajak > 0)
                  BarisLaporan('PPh Final ${angkaPersen(lr.persenPajak)}% (perkiraan)', -lr.pajak),
                BarisLaporan('Laba bersih', lr.labaBersih, tebal: true),
                const JudulBagian('AYAM'),
                _info('Dibeli', '${kg(lr.kgBeli)}${lr.ekorBeli > 0 ? ' · ${angka(lr.ekorBeli)} ekor' : ''}'),
                _info('Dijual', '${kg(lr.kgJual)}${lr.ekorJual > 0 ? ' · ${angka(lr.ekorJual)} ekor' : ''}'),
                _info('Susut / mati',
                    '${kg(lr.kgSusut)}${lr.ekorMati > 0 ? ' · ${angka(lr.ekorMati)} ekor' : ''} '
                        '(± ${rp(lr.nilaiSusut)}, sudah masuk harga pokok)'),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _info(String a, String b) => ListTile(dense: true, title: Text(a), subtitle: Text(b));
}

String angkaPersen(double p) => p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString().replaceAll('.', ',');

/// Neraca: apa yang dimiliki (aset), apa yang harus dibayar (kewajiban),
/// dan sisanya milik pemilik (modal).
class LayarNeraca extends StatefulWidget {
  const LayarNeraca({super.key});
  @override
  State<LayarNeraca> createState() => _LayarNeracaState();
}

class _LayarNeracaState extends State<LayarNeraca> {
  Periode _periode = const Periode(null);
  Neraca? _n;

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final n = await hitungNeraca(sampai: _periode.sampai);
    setState(() => _n = n);
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    return Scaffold(
      appBar: AppBar(title: const Text('Neraca')),
      body: n == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                PemilihPeriode(
                    periode: _periode,
                    onBerubah: (p) {
                      _periode = p;
                      _segarkan();
                    }),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _periode.sampai == null ? 'Posisi sampai hari ini' : 'Posisi per ${tglTampil(_periode.sampai)}',
                    textAlign: TextAlign.center,
                  ),
                ),
                const JudulBagian('ASET (yang kita punya)'),
                for (final e in n.aset) BarisLaporan(e.key, e.value, indent: 1),
                BarisLaporan('Total aset', n.totalAset, tebal: true),
                const JudulBagian('KEWAJIBAN (yang harus kita bayar)'),
                for (final e in n.kewajiban) BarisLaporan(e.key, e.value, indent: 1),
                BarisLaporan('Total kewajiban', n.totalKewajiban, tebal: true),
                const JudulBagian('MODAL'),
                BarisLaporan('Modal pemilik', n.modal,
                    tebal: true, keterangan: 'Aset dikurangi kewajiban'),
                BarisLaporan('Total kewajiban + modal', n.totalKewajiban + n.modal, tebal: true),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Mobil, peralatan, dan pinjaman bank diisi di Pengaturan > Aset & Pinjaman. '
                    'Pajak PPh Final masih perkiraan; angka pasti dari kantor pajak.',
                  ),
                ),
              ],
            ),
    );
  }
}
