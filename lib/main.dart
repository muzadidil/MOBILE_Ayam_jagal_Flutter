import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/beranda.dart';
import 'widgets/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  // Bilah status dan bilah navigasi HP ikut terang.
  SystemChrome.setSystemUIOverlayStyle(gayaBilahSistem);
  // Lisensi huruf Plus Jakarta Sans (SIL Open Font License).
  LicenseRegistry.addLicense(() async* {
    final teks = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Plus Jakarta Sans'], teks);
  });
  runApp(const AplikasiAyam());
}

class AplikasiAyam extends StatelessWidget {
  const AplikasiAyam({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Ayam',
      debugShowCheckedModeBanner: false,
      // Selalu terang, juga saat HP memakai mode gelap.
      theme: buatTema(),
      themeMode: ThemeMode.light,
      home: const Beranda(),
    );
  }
}
