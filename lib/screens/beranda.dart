import 'package:material_ui/material_ui.dart';

import '../services/hitung.dart';
import '../widgets/format.dart';
import 'form_transaksi.dart';
import 'kontak.dart';
import 'laporan.dart';
import 'pengaturan.dart';
import 'riwayat.dart';

/// Layar utama: ringkasan singkat + tombol besar untuk pekerjaan harian.
class Beranda extends StatefulWidget {
  const Beranda({super.key});
  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  int? _laba;
  int _piutang = 0;
  int _utang = 0;

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final s = DateTime.now();
    final lr = await hitungLabaRugi(
      dari: tglSimpan(DateTime(s.year, s.month, 1)),
      sampai: tglSimpan(DateTime(s.year, s.month + 1, 0)),
    );
    final penjagal = await saldoKontak('penjagal');
    final broker = await saldoKontak('broker');
    if (!mounted) return;
    setState(() {
      _laba = lr.labaBersih;
      _piutang = penjagal.fold(0, (a, b) => a + (b['saldo'] as int));
      _utang = broker.fold(0, (a, b) => a + (b['saldo'] as int));
    });
  }

  Future<void> _buka(Widget layar) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => layar));
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Ayam'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            iconSize: 30,
            icon: const Icon(Icons.settings),
            onPressed: () => _buka(const LayarPengaturan()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _segarkan,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Untung bulan ini (${namaBulan(DateTime.now())})',
                        style: const TextStyle(fontSize: 16)),
                    Text(
                      _laba == null ? '...' : rp(_laba),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: (_laba ?? 0) < 0 ? Colors.red : Colors.green.shade800,
                      ),
                    ),
                    const Divider(),
                    _ringkas('Penjagal masih utang', rp(_piutang)),
                    _ringkas('Saya masih utang ke broker', rp(_utang)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.35,
              children: [
                _tombol(Icons.shopping_cart, 'BELI AYAM', warna.primaryContainer,
                    () => _buka(const FormBeli())),
                _tombol(Icons.local_shipping, 'JUAL AYAM', warna.primaryContainer,
                    () => _buka(const FormJual())),
                _tombol(Icons.payments, 'TERIMA BAYAR', Colors.green.shade100,
                    () => _buka(const FormBayar(arah: 'masuk'))),
                _tombol(Icons.send, 'BAYAR BROKER', Colors.orange.shade100,
                    () => _buka(const FormBayar(arah: 'keluar'))),
                _tombol(Icons.local_gas_station, 'BIAYA', Colors.orange.shade100,
                    () => _buka(const FormBiaya())),
                _tombol(Icons.heart_broken, 'SUSUT / MATI', Colors.grey.shade300,
                    () => _buka(const FormSusut())),
                _tombol(Icons.groups, 'UTANG PENJAGAL', warna.secondaryContainer,
                    () => _buka(const DaftarKontak(jenis: 'penjagal'))),
                _tombol(Icons.store, 'UTANG KE BROKER', warna.secondaryContainer,
                    () => _buka(const DaftarKontak(jenis: 'broker'))),
                _tombol(Icons.bar_chart, 'LAPORAN UNTUNG', warna.tertiaryContainer,
                    () => _buka(const LayarLabaRugi())),
                _tombol(Icons.history, 'RIWAYAT', warna.tertiaryContainer,
                    () => _buka(const LayarRiwayat())),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ringkas(String label, String nilai) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
            Text(nilai, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      );

  Widget _tombol(IconData ikon, String label, Color latar, VoidCallback tap) => Material(
        color: latar,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: tap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, size: 44, color: Colors.black87),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87)),
            ],
          ),
        ),
      );
}
