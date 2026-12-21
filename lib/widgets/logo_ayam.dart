import 'package:material_ui/material_ui.dart';

/// Logo "Catatan Ayam": ayam, pisau jagal, dan pena (desain/logo_jagal.png).
///
/// Gambar di assets/logo dibuat ulang dengan `python desain/olah_logo.py`,
/// bersama ikon aplikasi dan logo layar pembuka.
class LogoAyam extends StatelessWidget {
  final double ukuran;

  /// true = logo lengkap (bingkai merah, isi putih), seperti ikon aplikasi.
  /// false = gambarnya saja tanpa bingkai, untuk hiasan.
  final bool latar;

  /// Warna gambar saat [latar] false. Kosong = warna asli logo.
  final Color? warna;

  const LogoAyam({super.key, this.ukuran = 44, this.latar = true, this.warna});

  @override
  Widget build(BuildContext context) => Image.asset(
        latar ? 'assets/logo/logo_jagal.png' : 'assets/logo/gambar_jagal.png',
        width: ukuran,
        height: ukuran,
        color: latar ? null : warna,
        filterQuality: FilterQuality.medium,
      );
}
