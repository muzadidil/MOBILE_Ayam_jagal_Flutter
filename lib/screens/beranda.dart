import 'package:material_ui/material_ui.dart';

import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/logo_ayam.dart';
import '../widgets/tema.dart';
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
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: 20,
        title: Row(
          children: [
            const LogoAyam(ukuran: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Catatan Ayam'),
                  Text(
                    _sapaan(),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Warna.teksLembut),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Material(
              color: Warna.kartu,
              shape: const CircleBorder(side: BorderSide(color: Warna.garis)),
              child: IconButton(
                tooltip: 'Pengaturan',
                iconSize: 26,
                icon: const Icon(Icons.settings_rounded, color: Warna.teks),
                onPressed: () => _buka(const LayarPengaturan()),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _segarkan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            _KartuUntung(laba: _laba, piutang: _piutang, utang: _utang),
            const SizedBox(height: 26),
            const JudulSeksi('Catat transaksi', ket: 'Pilih sesuai kejadian hari ini'),
            const SizedBox(height: 12),
            _Petak(
              children: [
                _TombolAksi(Icons.shopping_cart_rounded, 'Beli Ayam', 'Dari broker', Rona.biru,
                    () => _buka(const FormBeli())),
                _TombolAksi(Icons.local_shipping_rounded, 'Jual Ayam', 'Ke penjagal', Rona.hijau,
                    () => _buka(const FormJual())),
                _TombolAksi(Icons.payments_rounded, 'Terima Bayar', 'Dari penjagal', Rona.tosca,
                    () => _buka(const FormBayar(arah: 'masuk'))),
                _TombolAksi(Icons.send_rounded, 'Bayar Broker', 'Lunasi utang', Rona.oranye,
                    () => _buka(const FormBayar(arah: 'keluar'))),
                _TombolAksi(Icons.local_gas_station_rounded, 'Biaya', 'Solar, sopir, makan', Rona.merah,
                    () => _buka(const FormBiaya())),
                _TombolAksi(Icons.heart_broken_rounded, 'Susut / Mati', 'Ayam hilang di jalan', Rona.ungu,
                    () => _buka(const FormSusut())),
              ],
            ),
            const SizedBox(height: 26),
            const JudulSeksi('Lihat catatan'),
            const SizedBox(height: 12),
            GrupMenu([
              BarisMenu(
                ikon: Icons.groups_rounded,
                rona: Rona.nila,
                judul: 'Utang Penjagal',
                ket: 'Siapa saja yang belum bayar',
                onTap: () => _buka(const DaftarKontak(jenis: 'penjagal')),
              ),
              BarisMenu(
                ikon: Icons.store_rounded,
                rona: Rona.kuning,
                judul: 'Utang ke Broker',
                ket: 'Yang masih harus saya bayar',
                onTap: () => _buka(const DaftarKontak(jenis: 'broker')),
              ),
              BarisMenu(
                ikon: Icons.bar_chart_rounded,
                rona: Rona.pink,
                judul: 'Laporan Untung',
                ket: 'Laba rugi per bulan',
                onTap: () => _buka(const LayarLabaRugi()),
              ),
              BarisMenu(
                ikon: Icons.history_rounded,
                rona: Rona.langit,
                judul: 'Riwayat',
                ket: 'Semua catatan, bisa diubah',
                onTap: () => _buka(const LayarRiwayat()),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  String _sapaan() {
    final jam = DateTime.now().hour;
    if (jam >= 4 && jam < 11) return 'Selamat pagi';
    if (jam >= 11 && jam < 15) return 'Selamat siang';
    if (jam >= 15 && jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }
}

/// Kartu besar bergradasi oranye: untung bulan ini + ringkasan utang.
class _KartuUntung extends StatelessWidget {
  final int? laba;
  final int piutang;
  final int utang;
  const _KartuUntung({required this.laba, required this.piutang, required this.utang});

  @override
  Widget build(BuildContext context) {
    final rugi = (laba ?? 0) < 0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: Warna.matahari,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x40F59E3A), blurRadius: 26, offset: Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned(right: -46, top: -56, child: _bulatan(170, 0.22)),
            Positioned(right: 70, bottom: -80, child: _bulatan(140, 0.14)),
            const Positioned(
              right: 12,
              top: 12,
              child: LogoAyam(ukuran: 86, latar: false, warna: Color(0xE6FFFFFF)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0x8CFFFFFF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      namaBulan(DateTime.now()),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Warna.teks),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Untung bulan ini',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Warna.teks)),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(right: 92),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        laba == null ? '...' : rp(laba),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: Warna.teks,
                          fontFeatures: angkaRata,
                        ),
                      ),
                    ),
                  ),
                  if (rugi)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.trending_down_rounded, size: 18, color: Warna.rugi),
                          SizedBox(width: 4),
                          Text('Rugi',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Warna.rugi)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                            child: _Ringkas(Icons.groups_rounded, Rona.nila, 'Penjagal masih utang', rp(piutang))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _Ringkas(Icons.store_rounded, Rona.kuning, 'Saya masih utang ke broker', rp(utang))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bulatan(double d, double tembus) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: tembus)),
      );
}

class _Ringkas extends StatelessWidget {
  final IconData ikon;
  final Rona rona;
  final String label;
  final String nilai;
  const _Ringkas(this.ikon, this.rona, this.label, this.nilai);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: const Color(0xE6FFFFFF),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Lencana(ikon, rona, ukuran: 30, lembut: true),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: Warna.teksLembut, height: 1.25)),
            const Spacer(),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              // softWrap: false supaya tinggi kotak dihitung satu baris angka.
              child: Text(nilai,
                  softWrap: false,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, fontFeatures: angkaRata)),
            ),
          ],
        ),
      );
}

/// Susun tombol dua per baris; tinggi tiap baris mengikuti isi, jadi tetap
/// rapi walau ukuran huruf HP dibesarkan.
class _Petak extends StatelessWidget {
  final List<Widget> children;
  const _Petak({required this.children});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < children.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: children[i]),
                  const SizedBox(width: 12),
                  Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
                ],
              ),
            ),
          ],
        ],
      );
}

/// Tombol besar di beranda: lencana berwarna, nama, dan keterangan singkat.
class _TombolAksi extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String ket;
  final Rona rona;
  final VoidCallback tap;
  const _TombolAksi(this.ikon, this.label, this.ket, this.rona, this.tap);

  @override
  Widget build(BuildContext context) => Kartu(
        sudut: 22,
        onTap: tap,
        child: Stack(
          children: [
            Positioned(
              right: -26,
              top: -26,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: rona.muda, shape: BoxShape.circle),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Lencana(ikon, rona, ukuran: 52),
                  const SizedBox(height: 14),
                  Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.2)),
                  const SizedBox(height: 3),
                  Text(ket, style: const TextStyle(fontSize: 13, color: Warna.teksLembut, height: 1.25)),
                ],
              ),
            ),
          ],
        ),
      );
}
