import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'format.dart';
import 'logo_ayam.dart';
import 'tema.dart';

/// Widget kecil yang dipakai berulang di banyak layar.

class Periode {
  /// null = semua waktu. Selain itu = satu bulan.
  final DateTime? bulan;
  const Periode(this.bulan);

  String get label => bulan == null ? 'Semua waktu' : namaBulan(bulan!);
  String? get dari => bulan == null ? null : tglSimpan(DateTime(bulan!.year, bulan!.month, 1));
  String? get sampai =>
      bulan == null ? null : tglSimpan(DateTime(bulan!.year, bulan!.month + 1, 0));
}

/// Baris pemilih bulan: < Desember 2026 >  dan tombol "Semua".
class PemilihPeriode extends StatelessWidget {
  final Periode periode;
  final ValueChanged<Periode> onBerubah;
  const PemilihPeriode({super.key, required this.periode, required this.onBerubah});

  @override
  Widget build(BuildContext context) {
    final b = periode.bulan;
    Widget panah(IconData ikon, VoidCallback? tekan) => IconButton(
          icon: Icon(ikon, size: 28),
          visualDensity: VisualDensity.compact,
          color: Warna.utamaTeks,
          disabledColor: Warna.garisInput,
          onPressed: tekan,
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: Warna.kartu,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Warna.garis),
          boxShadow: bayanganLembut,
        ),
        child: Row(
          children: [
            panah(Icons.chevron_left_rounded,
                b == null ? null : () => onBerubah(Periode(DateTime(b.year, b.month - 1)))),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(periode.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
            panah(Icons.chevron_right_rounded,
                b == null ? null : () => onBerubah(Periode(DateTime(b.year, b.month + 1)))),
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 2),
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Warna.utamaLembut,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  textStyle: const TextStyle(fontFamily: huruf, fontSize: 14, fontWeight: FontWeight.w800),
                ),
                onPressed: () => onBerubah(b == null
                    ? Periode(DateTime(DateTime.now().year, DateTime.now().month))
                    : const Periode(null)),
                child: Text(b == null ? 'Per bulan' : 'Semua'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KolomAngka extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool desimal;
  final bool wajib;
  final ValueChanged<String>? onChanged;
  const KolomAngka({
    super.key,
    required this.controller,
    required this.label,
    this.desimal = false,
    this.wajib = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, fontFeatures: angkaRata),
        decoration: InputDecoration(labelText: label),
        keyboardType: TextInputType.numberWithOptions(decimal: desimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(desimal ? r'[0-9.,]' : r'[0-9.]')),
        ],
        onChanged: onChanged,
        validator: (v) {
          if (!wajib && (v == null || v.trim().isEmpty)) return null;
          final n = desimal ? bacaKg(v ?? '') : bacaRupiah(v ?? '');
          if (n == null) return 'Isi angka yang benar';
          if (n < 0) return 'Tidak boleh minus';
          return null;
        },
      ),
    );
  }
}

class KolomTeks extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool wajib;
  final TextInputType? keyboard;
  const KolomTeks(
      {super.key, required this.controller, required this.label, this.wajib = false, this.keyboard});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        decoration: InputDecoration(labelText: label),
        validator: (v) => wajib && (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
      ),
    );
  }
}

class KolomTanggal extends StatelessWidget {
  final DateTime tanggal;
  final ValueChanged<DateTime> onBerubah;
  const KolomTanggal({super.key, required this.tanggal, required this.onBerubah});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final d = await showDatePicker(
            context: context,
            initialDate: tanggal,
            firstDate: DateTime(2015),
            lastDate: DateTime(2100),
          );
          if (d != null) onBerubah(d);
        },
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Tanggal',
            prefixIcon: Icon(Icons.event_rounded),
            suffixIcon: Icon(Icons.edit_calendar_rounded),
          ),
          child: Text(tglTampil(tglSimpan(tanggal)),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Dropdown untuk memilih satu baris master (kontak / akun kas).
class PilihMaster extends StatelessWidget {
  final String label;
  final List<Map<String, dynamic>> pilihan;
  final int? nilai;
  final ValueChanged<int?> onBerubah;
  final String Function(Map<String, dynamic>) teks;
  const PilihMaster({
    super.key,
    required this.label,
    required this.pilihan,
    required this.nilai,
    required this.onBerubah,
    required this.teks,
  });

  @override
  Widget build(BuildContext context) {
    final ada = pilihan.any((e) => e['id'] == nilai);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<int>(
        initialValue: ada ? nilai : null,
        isExpanded: true,
        borderRadius: BorderRadius.circular(16),
        dropdownColor: Warna.kartu,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: Warna.utamaTeks),
        // Gaya lengkap (dengan huruf aplikasi): dropdown mengganti, bukan menggabung, gaya teks.
        style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
        decoration: InputDecoration(labelText: label),
        items: [
          for (final e in pilihan)
            DropdownMenuItem(value: e['id'] as int, child: Text(teks(e), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: onBerubah,
        validator: (v) => v == null ? 'Pilih dulu' : null,
      ),
    );
  }
}

String teksAkun(Map<String, dynamic> a) {
  final rek = (a['no_rekening'] ?? '').toString();
  return rek.isEmpty ? a['nama'] as String : '${a['nama']} - $rek';
}

Future<bool> tanyaYakin(BuildContext context, String judul, String isi) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Container(
        width: 60,
        height: 60,
        decoration: const BoxDecoration(color: Warna.utamaMuda, shape: BoxShape.circle),
        child: const Icon(Icons.help_rounded, size: 34, color: Warna.utama),
      ),
      title: Text(judul, textAlign: TextAlign.center),
      content: Text(isi, textAlign: TextAlign.center),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Ya'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return r ?? false;
}

void pesan(BuildContext context, String teks) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
}

/// Baris laporan: "Penjualan ........ Rp1.000.000"
class BarisLaporan extends StatelessWidget {
  final String label;
  final num nilai;
  final bool tebal;
  final int indent;
  final String? keterangan;
  const BarisLaporan(this.label, this.nilai,
      {super.key, this.tebal = false, this.indent = 0, this.keterangan});

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontSize: tebal ? 16.5 : 15.5,
      fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
      color: nilai < 0 ? Warna.rugi : Warna.teks,
      fontFeatures: angkaRata,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(16.0 + indent * 16, 11, 16, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                      fontSize: tebal ? 16.5 : 15.5,
                      fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
                      color: tebal ? Warna.teks : const Color(0xFF475467),
                    )),
              ),
              const SizedBox(width: 12),
              Text(rp(nilai), style: gaya),
            ],
          ),
          if (keterangan != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(keterangan!, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}

class JudulBagian extends StatelessWidget {
  final String teks;
  const JudulBagian(this.teks, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
        child: Text(
          teks,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: Warna.utamaTeks,
          ),
        ),
      );
}

class KosongInfo extends StatelessWidget {
  final String teks;
  const KosongInfo(this.teks, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 112,
                height: 112,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Warna.utamaMuda, shape: BoxShape.circle),
                child: const LogoAyam(ukuran: 74, latar: false, warna: Warna.utama),
              ),
              const SizedBox(height: 18),
              Text(
                teks,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Warna.teksLembut),
              ),
            ],
          ),
        ),
      );
}
