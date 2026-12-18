import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/beranda.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(const AplikasiAyam());
}

class AplikasiAyam extends StatelessWidget {
  const AplikasiAyam({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Ayam',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        // Huruf sedikit lebih besar supaya mudah dibaca.
        textTheme: Typography.material2021().black.apply(fontSizeFactor: 1.1),
        visualDensity: VisualDensity.comfortable,
      ),
      home: const Beranda(),
    );
  }
}
