import 'package:flutter_test/flutter_test.dart';
import 'package:ayam_jagal/widgets/format.dart';

void main() {
  test('baca angka rupiah', () {
    expect(bacaRupiah('Rp 1.250.000'), 1250000);
    expect(bacaRupiah('500'), 500);
  });

  test('baca kg dengan koma', () {
    expect(bacaKg('12,5'), 12.5);
  });
}
