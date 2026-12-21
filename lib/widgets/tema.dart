import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Warna dan gaya tampilan aplikasi. Semua layar mengambil dari sini
/// supaya seragam.
///
/// Sengaja terang semua: tidak ada latar hitam atau gelap, juga saat HP
/// memakai mode gelap. Tulisan memakai biru keabuan tua, bukan hitam.
class Warna {
  Warna._();

  /// Oranye ayam: tombol utama.
  static const utama = Color(0xFFEA580C);

  /// Oranye untuk tulisan dan tautan di atas latar terang.
  static const utamaTeks = Color(0xFFC2410C);
  static const utamaMuda = Color(0xFFFFEDD5);
  static const utamaLembut = Color(0xFFFFF7ED);

  /// Krem terang: latar semua layar.
  static const latar = Color(0xFFFFF8F1);
  static const kartu = Color(0xFFFFFFFF);
  static const garis = Color(0xFFF2E6D8);
  static const garisInput = Color(0xFFE6D6C4);

  static const teks = Color(0xFF2E3A4B);
  static const teksLembut = Color(0xFF667085);
  static const teksSamar = Color(0xFF98A2B3);

  /// Angka untung (hijau) dan rugi / belum lunas (merah).
  static const untung = Color(0xFF15803D);
  static const rugi = Color(0xFFDC2626);

  /// Gradasi kartu "Untung bulan ini" di beranda.
  static const matahari = [Color(0xFFFFD56B), Color(0xFFFFA04A)];
}

/// Satu keluarga warna untuk satu jenis catatan, misalnya Beli = biru.
/// Warna yang sama dipakai di beranda, formulir, riwayat, dan laporan,
/// jadi pengguna cepat mengenali jenis catatan dari warnanya.
class Rona {
  /// Awal gradasi lencana (lebih terang).
  final Color terang;

  /// Warna utama: akhir gradasi, ikon, dan angka berwarna.
  final Color warna;

  /// Latar pucat untuk kotak dan hiasan.
  final Color muda;

  const Rona(this.terang, this.warna, this.muda);

  static const biru = Rona(Color(0xFF60A5FA), Color(0xFF2563EB), Color(0xFFEAF2FF));
  static const hijau = Rona(Color(0xFF4ADE80), Color(0xFF16A34A), Color(0xFFE7F8EE));
  static const tosca = Rona(Color(0xFF2DD4BF), Color(0xFF0D9488), Color(0xFFE2F7F4));
  static const oranye = Rona(Color(0xFFFB923C), Color(0xFFEA580C), Color(0xFFFFF0E2));
  static const merah = Rona(Color(0xFFF87171), Color(0xFFDC2626), Color(0xFFFDECEC));
  static const ungu = Rona(Color(0xFFA78BFA), Color(0xFF7C3AED), Color(0xFFF2EDFE));
  static const nila = Rona(Color(0xFF818CF8), Color(0xFF4F46E5), Color(0xFFECEEFE));
  static const kuning = Rona(Color(0xFFFBBF24), Color(0xFFD97706), Color(0xFFFEF5DC));
  static const pink = Rona(Color(0xFFF472B6), Color(0xFFDB2777), Color(0xFFFDEBF4));
  static const langit = Rona(Color(0xFF38BDF8), Color(0xFF0284C7), Color(0xFFE3F4FD));

  LinearGradient get gradasi => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [terang, warna],
      );
}

/// Bayangan lembut berwarna hangat untuk kartu (bukan bayangan hitam).
const bayanganLembut = [
  BoxShadow(color: Color(0x12B4702A), blurRadius: 18, offset: Offset(0, 6)),
];

const huruf = 'PlusJakartaSans';

/// Angka rupiah dengan lebar digit sama, supaya rapi saat berbaris.
const angkaRata = [FontFeature.tabularFigures()];

/// Bilah status dan bilah navigasi HP: terang dengan ikon tua.
const gayaBilahSistem = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Warna.latar,
  systemNavigationBarDividerColor: Warna.latar,
  systemNavigationBarIconBrightness: Brightness.dark,
);

TextTheme _teksTema() {
  TextStyle g(double ukuran, FontWeight tebal,
          {Color warna = Warna.teks, double tinggi = 1.3, double jarak = 0}) =>
      TextStyle(
        fontFamily: huruf,
        fontSize: ukuran,
        fontWeight: tebal,
        color: warna,
        height: tinggi,
        letterSpacing: jarak,
      );
  return TextTheme(
    displayLarge: g(48, FontWeight.w800, tinggi: 1.1, jarak: -1),
    displayMedium: g(40, FontWeight.w800, tinggi: 1.1, jarak: -0.8),
    displaySmall: g(32, FontWeight.w800, tinggi: 1.15, jarak: -0.6),
    headlineLarge: g(28, FontWeight.w800, tinggi: 1.2, jarak: -0.4),
    headlineMedium: g(25, FontWeight.w800, tinggi: 1.2, jarak: -0.3),
    headlineSmall: g(22, FontWeight.w800, tinggi: 1.25, jarak: -0.2),
    titleLarge: g(20, FontWeight.w800, tinggi: 1.25, jarak: -0.2),
    titleMedium: g(17, FontWeight.w700),
    titleSmall: g(15, FontWeight.w700),
    bodyLarge: g(17, FontWeight.w500, tinggi: 1.4),
    bodyMedium: g(15.5, FontWeight.w500, tinggi: 1.4),
    bodySmall: g(13.5, FontWeight.w500, warna: Warna.teksLembut, tinggi: 1.35),
    labelLarge: g(16, FontWeight.w700, tinggi: 1.2),
    labelMedium: g(14, FontWeight.w700, tinggi: 1.2),
    labelSmall: g(12.5, FontWeight.w700, tinggi: 1.2, jarak: 0.2),
  );
}

ThemeData buatTema() {
  final tt = _teksTema();
  final skema = ColorScheme.fromSeed(seedColor: Warna.utama).copyWith(
    primary: Warna.utama,
    onPrimary: Colors.white,
    primaryContainer: Warna.utamaMuda,
    onPrimaryContainer: Warna.utamaTeks,
    secondary: Warna.utamaTeks,
    onSecondary: Colors.white,
    secondaryContainer: Warna.utamaMuda,
    onSecondaryContainer: Warna.utamaTeks,
    tertiary: Rona.tosca.warna,
    onTertiary: Colors.white,
    tertiaryContainer: Rona.tosca.muda,
    onTertiaryContainer: Rona.tosca.warna,
    surface: Warna.kartu,
    onSurface: Warna.teks,
    onSurfaceVariant: Warna.teksLembut,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFFFFCF8),
    surfaceContainer: const Color(0xFFFFF9F3),
    surfaceContainerHigh: const Color(0xFFFFF5EB),
    surfaceContainerHighest: const Color(0xFFFCEFE2),
    outline: Warna.garisInput,
    outlineVariant: Warna.garis,
    error: Warna.rugi,
    onError: Colors.white,
    errorContainer: const Color(0xFFFDECEC),
    onErrorContainer: const Color(0xFFB91C1C),
    // Dipakai bawaan snackbar/tooltip: dibuat terang, bukan abu-abu tua.
    inverseSurface: const Color(0xFFFFF1E3),
    onInverseSurface: Warna.teks,
    inversePrimary: Warna.utama,
    shadow: const Color(0xFFB4702A),
    scrim: const Color(0xFFFFF1E3),
    surfaceTint: Colors.transparent,
  );

  final sudut14 = BorderRadius.circular(14);
  OutlineInputBorder bingkai(Color warna, [double tebal = 1.2]) => OutlineInputBorder(
        borderRadius: sudut14,
        borderSide: BorderSide(color: warna, width: tebal),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: skema,
    fontFamily: huruf,
    textTheme: tt,
    scaffoldBackgroundColor: Warna.latar,
    canvasColor: Warna.kartu,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Warna.latar,
      foregroundColor: Warna.teks,
      elevation: 0,
      scrolledUnderElevation: 2,
      shadowColor: const Color(0x33C9925A),
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 4,
      titleTextStyle: tt.titleLarge!.copyWith(fontSize: 21),
      iconTheme: const IconThemeData(color: Warna.teks, size: 26),
      actionsIconTheme: const IconThemeData(color: Warna.teks, size: 26),
      systemOverlayStyle: gayaBilahSistem,
    ),
    cardTheme: CardThemeData(
      color: Warna.kartu,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Warna.garis),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: bingkai(Warna.garisInput),
      enabledBorder: bingkai(Warna.garisInput),
      disabledBorder: bingkai(Warna.garis),
      focusedBorder: bingkai(Warna.utama, 2),
      errorBorder: bingkai(Warna.rugi),
      focusedErrorBorder: bingkai(Warna.rugi, 2),
      labelStyle: tt.bodyLarge!.copyWith(color: Warna.teksLembut, fontSize: 16),
      floatingLabelStyle: tt.bodyLarge!.copyWith(color: Warna.utamaTeks, fontWeight: FontWeight.w700),
      hintStyle: tt.bodyLarge!.copyWith(color: Warna.teksSamar),
      helperStyle: tt.bodySmall,
      errorStyle: tt.bodySmall!.copyWith(color: Warna.rugi, fontWeight: FontWeight.w700),
      prefixIconColor: Warna.utama,
      suffixIconColor: Warna.teksLembut,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: tt.labelLarge!.copyWith(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 0.3),
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Warna.utamaTeks,
        textStyle: tt.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Warna.utamaTeks,
        side: const BorderSide(color: Warna.garisInput),
        textStyle: tt.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Warna.utama,
      foregroundColor: Colors.white,
      elevation: 3,
      focusElevation: 4,
      hoverElevation: 4,
      highlightElevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: tt.labelLarge!.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 58),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Warna.utamaMuda,
      checkmarkColor: Warna.utamaTeks,
      labelStyle: tt.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
      secondaryLabelStyle: tt.bodyLarge!.copyWith(fontWeight: FontWeight.w700, color: Warna.utamaTeks),
      side: WidgetStateBorderSide.resolveWith((s) => s.contains(WidgetState.selected)
          ? const BorderSide(color: Warna.utama, width: 1.6)
          : const BorderSide(color: Warna.garisInput)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Warna.utamaMuda : Colors.white),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Warna.utamaTeks : Warna.teksLembut),
        iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Warna.utamaTeks : Warna.teksLembut),
        side: const WidgetStatePropertyAll(BorderSide(color: Warna.garisInput)),
        textStyle: WidgetStatePropertyAll(tt.labelLarge!.copyWith(fontSize: 15)),
        minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: const Color(0x55C9925A),
      // Lapisan di belakang dialog: krem tembus pandang, bukan hitam.
      barrierColor: const Color(0xB3FFF3E6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: Warna.garis),
      ),
      titleTextStyle: tt.titleLarge,
      contentTextStyle: tt.bodyLarge!.copyWith(color: Warna.teksLembut),
      iconColor: Warna.utama,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: Warna.utamaLembut,
      headerForegroundColor: Warna.teks,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      todayBorder: const BorderSide(color: Warna.utama, width: 1.5),
      dividerColor: Warna.garis,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFFFFF1E3),
      elevation: 4,
      contentTextStyle: tt.bodyLarge!.copyWith(fontSize: 15.5, fontWeight: FontWeight.w600),
      actionTextColor: Warna.utamaTeks,
      insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFFAD3B0)),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFAD3B0)),
      ),
      textStyle: tt.labelMedium,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: Warna.teksLembut,
      textColor: Warna.teks,
      titleTextStyle: tt.titleMedium,
      subtitleTextStyle: tt.bodyMedium!.copyWith(color: Warna.teksLembut, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    dividerTheme: const DividerThemeData(color: Warna.garis, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Warna.utama),
    iconTheme: const IconThemeData(color: Warna.teks),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: tt.bodyLarge,
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      ),
    ),
  );
}
