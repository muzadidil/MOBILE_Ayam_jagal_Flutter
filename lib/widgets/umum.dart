import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'format.dart';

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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: b == null
                ? null
                : () => onBerubah(Periode(DateTime(b.year, b.month - 1))),
          ),
          Expanded(
            child: Text(periode.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: b == null
                ? null
                : () => onBerubah(Periode(DateTime(b.year, b.month + 1))),
          ),
          TextButton(
            onPressed: () => onBerubah(b == null
                ? Periode(DateTime(DateTime.now().year, DateTime.now().month))
                : const Periode(null)),
            child: Text(b == null ? 'Per bulan' : 'Semua'),
          ),
        ],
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
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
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
              labelText: 'Tanggal', border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_today)),
          child: Text(tglTampil(tglSimpan(tanggal))),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: ada ? nilai : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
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
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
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
      fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
      color: nilai < 0 ? Colors.red.shade700 : null,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(16.0 + indent * 16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(fontWeight: tebal ? FontWeight.bold : null))),
              Text(rp(nilai), style: gaya),
            ],
          ),
          if (keterangan != null)
            Text(keterangan!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class JudulBagian extends StatelessWidget {
  final String teks;
  const JudulBagian(this.teks, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(teks, style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}

class KosongInfo extends StatelessWidget {
  final String teks;
  const KosongInfo(this.teks, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(teks, textAlign: TextAlign.center),
        ),
      );
}
