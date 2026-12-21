import 'package:material_ui/material_ui.dart';

import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/tema.dart';
import '../widgets/umum.dart';

/// Kartu putih berisi beberapa baris laporan, dengan garis pemisah
/// sebelum baris total.
class _KartuLaporan extends StatelessWidget {
  final List<Widget> children;
  const _KartuLaporan(this.children);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Kartu(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: children),
        ),
      );
}

const _garisTotal = Divider(indent: 16, endIndent: 16);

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
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                PemilihPeriode(
                    periode: _periode,
                    onBerubah: (p) {
                      _periode = p;
                      _segarkan();
                    }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: _KartuHasil(laba: lr.labaBersih),
                ),
                const SizedBox(height: 14),
                _KartuLaporan([
                  BarisLaporan('Penjualan', lr.penjualan, tebal: true),
                  BarisLaporan('Harga pokok ayam (kulak)', -lr.hargaPokok,
                      keterangan: lr.stokAwal == 0 && lr.stokAkhir == 0
                          ? null
                          : 'Kulak ${rp(lr.pembelian)}, sisa ayam awal ${rp(lr.stokAwal)}, '
                              'sisa ayam akhir ${rp(lr.stokAkhir)}'),
                  _garisTotal,
                  BarisLaporan('Laba kotor', lr.labaKotor, tebal: true),
                ]),
                const JudulBagian('BIAYA USAHA'),
                _KartuLaporan([
                  if (lr.biaya.isEmpty) const BarisLaporan('Belum ada biaya', 0),
                  for (final e in lr.biaya.entries) BarisLaporan(e.key, -e.value),
                  _garisTotal,
                  BarisLaporan('Jumlah biaya usaha', -lr.totalBiaya, tebal: true),
                ]),
                const SizedBox(height: 14),
                _KartuLaporan([
                  BarisLaporan('Laba sebelum pajak', lr.labaSebelumPajak, tebal: true),
                  if (lr.persenPajak > 0)
                    BarisLaporan('PPh Final ${angkaPersen(lr.persenPajak)}% (perkiraan)', -lr.pajak),
                  _garisTotal,
                  BarisLaporan('Laba bersih', lr.labaBersih, tebal: true),
                ]),
                const JudulBagian('AYAM'),
                _KartuLaporan([
                  _info(Icons.shopping_cart_rounded, Rona.biru, 'Dibeli',
                      '${kg(lr.kgBeli)}${lr.ekorBeli > 0 ? ' · ${angka(lr.ekorBeli)} ekor' : ''}'),
                  _info(Icons.local_shipping_rounded, Rona.hijau, 'Dijual',
                      '${kg(lr.kgJual)}${lr.ekorJual > 0 ? ' · ${angka(lr.ekorJual)} ekor' : ''}'),
                  _info(
                      Icons.heart_broken_rounded,
                      Rona.ungu,
                      'Susut / mati',
                      '${kg(lr.kgSusut)}${lr.ekorMati > 0 ? ' · ${angka(lr.ekorMati)} ekor' : ''} '
                          '(± ${rp(lr.nilaiSusut)}, sudah masuk harga pokok)'),
                ]),
              ],
            ),
    );
  }

  Widget _info(IconData ikon, Rona rona, String a, String b) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
        child: Row(
          children: [
            Lencana(ikon, rona, ukuran: 40, lembut: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  Text(b, style: const TextStyle(fontSize: 14, color: Warna.teksLembut)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Kartu besar UNTUNG (hijau) atau RUGI (merah) di atas laporan.
class _KartuHasil extends StatelessWidget {
  final int laba;
  const _KartuHasil({required this.laba});

  @override
  Widget build(BuildContext context) {
    final rugi = laba < 0;
    final rona = rugi ? Rona.merah : Rona.hijau;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: rona.muda,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: rona.terang.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Lencana(rugi ? Icons.trending_down_rounded : Icons.trending_up_rounded, rona, ukuran: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rugi ? 'RUGI' : 'UNTUNG',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1, color: rona.warna)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(rp(laba),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: rugi ? Warna.rugi : Warna.untung,
                        fontFeatures: angkaRata,
                      )),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                PemilihPeriode(
                    periode: _periode,
                    onBerubah: (p) {
                      _periode = p;
                      _segarkan();
                    }),
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: Warna.utamaMuda, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      _periode.sampai == null ? 'Posisi sampai hari ini' : 'Posisi per ${tglTampil(_periode.sampai)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Warna.utamaTeks),
                    ),
                  ),
                ),
                const JudulBagian('ASET (yang kita punya)'),
                _KartuLaporan([
                  for (final e in n.aset) BarisLaporan(e.key, e.value),
                  _garisTotal,
                  BarisLaporan('Total aset', n.totalAset, tebal: true),
                ]),
                const JudulBagian('KEWAJIBAN (yang harus kita bayar)'),
                _KartuLaporan([
                  for (final e in n.kewajiban) BarisLaporan(e.key, e.value),
                  _garisTotal,
                  BarisLaporan('Total kewajiban', n.totalKewajiban, tebal: true),
                ]),
                const JudulBagian('MODAL'),
                _KartuLaporan([
                  BarisLaporan('Modal pemilik', n.modal, tebal: true, keterangan: 'Aset dikurangi kewajiban'),
                  _garisTotal,
                  BarisLaporan('Total kewajiban + modal', n.totalKewajiban + n.modal, tebal: true),
                ]),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: KotakInfo(
                    'Mobil, peralatan, dan pinjaman bank diisi di Pengaturan > Aset & Pinjaman. '
                    'Pajak PPh Final masih perkiraan; angka pasti dari kantor pajak.',
                  ),
                ),
              ],
            ),
    );
  }
}
