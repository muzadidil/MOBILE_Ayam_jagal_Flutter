import 'package:material_ui/material_ui.dart';

import 'tema.dart';

/// Potongan tampilan yang dipakai berulang: kartu, lencana ikon, kotak info.
/// Hanya urusan tampilan, tidak ada hitungan di sini.

/// Kartu putih bersudut bulat dengan bayangan lembut. Bisa ditekan kalau
/// [onTap] diisi.
class Kartu extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color warna;
  final double sudut;
  final bool bayangan;
  const Kartu({
    super.key,
    required this.child,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.warna = Warna.kartu,
    this.sudut = 20,
    this.bayangan = true,
  });

  @override
  Widget build(BuildContext context) {
    final isi = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(sudut),
        boxShadow: bayangan ? bayanganLembut : null,
      ),
      child: Material(
        color: warna,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(sudut),
          side: const BorderSide(color: Warna.garis),
        ),
        child: onTap == null ? isi : InkWell(onTap: onTap, child: isi),
      ),
    );
  }
}

/// Kotak ikon berwarna. [lembut] = latar pucat dengan ikon berwarna
/// (untuk daftar panjang supaya tidak ramai).
class Lencana extends StatelessWidget {
  final IconData ikon;
  final Rona rona;
  final double ukuran;
  final bool lembut;
  const Lencana(this.ikon, this.rona, {super.key, this.ukuran = 48, this.lembut = false});

  @override
  Widget build(BuildContext context) => Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          color: lembut ? rona.muda : null,
          gradient: lembut ? null : rona.gradasi,
          borderRadius: BorderRadius.circular(ukuran * 0.32),
          boxShadow: lembut
              ? null
              : [
                  BoxShadow(
                    color: rona.warna.withValues(alpha: 0.25),
                    blurRadius: ukuran * 0.25,
                    offset: Offset(0, ukuran * 0.1),
                  ),
                ],
        ),
        child: Icon(ikon, color: lembut ? rona.warna : Colors.white, size: ukuran * 0.52),
      );
}

/// Lingkaran berisi huruf depan nama, untuk penjagal dan broker.
class AvatarNama extends StatelessWidget {
  final String nama;
  final Rona rona;
  final double ukuran;
  const AvatarNama(this.nama, this.rona, {super.key, this.ukuran = 46});

  String get _inisial {
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
    if (kata.isEmpty) return '?';
    final a = kata.first.characters.first;
    final b = kata.length > 1 ? kata[1].characters.first : '';
    return (a + b).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: ukuran,
        height: ukuran,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: rona.muda, shape: BoxShape.circle),
        child: Text(
          _inisial,
          style: TextStyle(fontSize: ukuran * 0.36, fontWeight: FontWeight.w800, color: rona.warna, height: 1),
        ),
      );
}

/// Kotak keterangan berwarna pucat dengan ikon di kiri.
class KotakInfo extends StatelessWidget {
  final String teks;
  final IconData ikon;
  final Rona rona;
  const KotakInfo(this.teks, {super.key, this.ikon = Icons.info_outline_rounded, this.rona = Rona.langit});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: rona.muda, borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, color: rona.warna, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                teks,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Warna.teks),
              ),
            ),
          ],
        ),
      );
}

/// Judul bagian di beranda: tulisan besar dengan keterangan kecil.
class JudulSeksi extends StatelessWidget {
  final String judul;
  final String? ket;
  const JudulSeksi(this.judul, {super.key, this.ket});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
            if (ket != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(ket!, style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
              ),
          ],
        ),
      );
}

/// Satu baris menu: lencana, judul, keterangan, panah.
class BarisMenu extends StatelessWidget {
  final IconData ikon;
  final Rona rona;
  final String judul;
  final String? ket;
  final VoidCallback onTap;
  const BarisMenu({
    super.key,
    required this.ikon,
    required this.rona,
    required this.judul,
    this.ket,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
          child: Row(
            children: [
              Lencana(ikon, rona, ukuran: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                    if (ket != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(ket!, style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Warna.teksSamar, size: 26),
            ],
          ),
        ),
      );
}

/// Kartu ringkasan satu angka penting, misalnya total piutang.
class KartuJumlah extends StatelessWidget {
  final IconData ikon;
  final Rona rona;
  final String label;
  final String nilai;
  final Color? warnaNilai;
  const KartuJumlah({
    super.key,
    required this.ikon,
    required this.rona,
    required this.label,
    required this.nilai,
    this.warnaNilai,
  });

  @override
  Widget build(BuildContext context) => Kartu(
        sudut: 22,
        child: Stack(
          children: [
            Positioned(
              right: -46,
              top: -54,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: rona.muda, shape: BoxShape.circle),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Lencana(ikon, rona, ukuran: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700, color: Warna.teksLembut)),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(nilai,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: warnaNilai ?? Warna.teks,
                                fontFeatures: angkaRata,
                              )),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Tombol hapus merah muda di bilah atas.
class TombolHapus extends StatelessWidget {
  final VoidCallback onPressed;
  const TombolHapus({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: IconButton(
          tooltip: 'Hapus',
          style: IconButton.styleFrom(backgroundColor: Rona.merah.muda),
          icon: const Icon(Icons.delete_outline_rounded, color: Warna.rugi),
          onPressed: onPressed,
        ),
      );
}

/// Kumpulan baris menu dalam satu kartu, dipisah garis tipis.
class GrupMenu extends StatelessWidget {
  final List<Widget> children;
  const GrupMenu(this.children, {super.key});

  @override
  Widget build(BuildContext context) => Kartu(
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 72, endIndent: 16),
              children[i],
            ],
          ],
        ),
      );
}
