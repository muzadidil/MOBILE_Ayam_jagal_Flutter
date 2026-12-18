import 'package:intl/intl.dart';

/// Alat bantu tampilan angka dan tanggal dalam gaya Indonesia.
final _rupiah = NumberFormat.decimalPattern('id_ID');
final _kg = NumberFormat('#,##0.##', 'id_ID');

String rp(num? n) {
  final v = (n ?? 0).round();
  return v < 0 ? '-Rp${_rupiah.format(-v)}' : 'Rp${_rupiah.format(v)}';
}

String angka(num? n) => _rupiah.format((n ?? 0).round());
String kg(num? n) => '${_kg.format(n ?? 0)} kg';

String tglSimpan(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String tglTampil(String? s) {
  if (s == null || s.isEmpty) return '-';
  return DateFormat('d MMM yyyy', 'id_ID').format(DateTime.parse(s));
}

String namaBulan(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

/// Ubah teks "12.500" atau "12500" menjadi angka 12500.
int? bacaRupiah(String s) =>
    int.tryParse(s.replaceAll('.', '').replaceAll(',', '').replaceAll('Rp', '').trim());

/// Ubah teks "1.250,5" atau "1250.5" menjadi 1250.5.
double? bacaKg(String s) {
  var t = s.trim();
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return double.tryParse(t);
}
