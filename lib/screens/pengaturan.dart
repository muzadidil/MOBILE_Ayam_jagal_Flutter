import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/ekspor.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/umum.dart';
import 'akun_kas.dart';
import 'kontak.dart';
import 'laporan.dart';

final _db = AppDatabase.instance;

/// Semua yang "rumit" dikumpulkan di sini supaya layar utama tetap sederhana.
class LayarPengaturan extends StatelessWidget {
  const LayarPengaturan({super.key});

  @override
  Widget build(BuildContext context) {
    void buka(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const JudulBagian('DATA MASTER'),
          _menu(Icons.account_balance, 'Uang tunai & rekening bank', 'BCA, Mandiri, nomor rekening, saldo awal',
              () => buka(const DaftarAkunKas())),
          _menu(Icons.groups, 'Daftar penjagal', 'Tambah, ubah nama, nomor HP',
              () => buka(const DaftarKontak(jenis: 'penjagal', modeMaster: true))),
          _menu(Icons.store, 'Daftar broker', 'Tambah, ubah nama, nomor HP',
              () => buka(const DaftarKontak(jenis: 'broker', modeMaster: true))),
          _menu(Icons.playlist_add, 'Tempel banyak nama sekaligus', 'Isi daftar penjagal/broker dari catatan',
              () => buka(const LayarImporNama())),
          _menu(Icons.directions_car, 'Aset & pinjaman', 'Mobil, peralatan, pinjaman bank (untuk Neraca)',
              () => buka(const DaftarPosNeraca())),
          _menu(Icons.tune, 'Harga & pajak', 'Selisih harga jual default, persen PPh Final',
              () => buka(const LayarHargaPajak())),
          const JudulBagian('LAPORAN'),
          _menu(Icons.table_chart, 'Ekspor ke Excel', 'Kirim lewat WhatsApp, Drive, email',
              () => _ekspor(context)),
          _menu(Icons.balance, 'Neraca', 'Aset, kewajiban, modal', () => buka(const LayarNeraca())),
          const JudulBagian('CADANGAN DATA'),
          _menu(Icons.cloud_upload, 'Cadangkan ke Google Drive', 'Pilih "Drive" saat menu bagikan muncul',
              () async {
            try {
              await cadangkanData();
            } catch (e) {
              if (context.mounted) pesan(context, 'Gagal mencadangkan: $e');
            }
          }),
          _menu(Icons.restore, 'Pulihkan dari cadangan', 'Ganti semua data dengan file cadangan', () async {
            try {
              final ok = await pilihFileCadangan(() => tanyaYakin(
                    context,
                    'Ganti semua data?',
                    'Semua data di HP ini akan diganti dengan isi file cadangan. Lanjutkan?',
                  ));
              if (ok && context.mounted) pesan(context, 'Data berhasil dipulihkan.');
            } catch (e) {
              if (context.mounted) pesan(context, 'Gagal: $e');
            }
          }),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _menu(IconData i, String judul, String ket, VoidCallback tap) => ListTile(
        minVerticalPadding: 14,
        leading: Icon(i, size: 30),
        title: Text(judul, style: const TextStyle(fontSize: 17)),
        subtitle: Text(ket),
        trailing: const Icon(Icons.chevron_right),
        onTap: tap,
      );

  Future<void> _ekspor(BuildContext context) async {
    final sekarang = DateTime.now();
    final pilihan = await showDialog<Periode>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Ekspor periode'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, Periode(DateTime(sekarang.year, sekarang.month))),
            child: Text('Bulan ini (${namaBulan(sekarang)})'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, Periode(DateTime(sekarang.year, sekarang.month - 1))),
            child: Text('Bulan lalu (${namaBulan(DateTime(sekarang.year, sekarang.month - 1))})'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, const Periode(null)),
            child: const Text('Semua data'),
          ),
        ],
      ),
    );
    if (pilihan == null) return;
    try {
      await eksporExcel(dari: pilihan.dari, sampai: pilihan.sampai, labelPeriode: pilihan.label);
    } catch (e) {
      if (context.mounted) pesan(context, 'Gagal ekspor: $e');
    }
  }
}

/// Tempel daftar nama (satu nama per baris) untuk mengisi master sekaligus.
class LayarImporNama extends StatefulWidget {
  const LayarImporNama({super.key});
  @override
  State<LayarImporNama> createState() => _LayarImporNamaState();
}

class _LayarImporNamaState extends State<LayarImporNama> {
  final _teks = TextEditingController();
  String _jenis = 'penjagal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tempel Banyak Nama')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'penjagal', label: Text('Penjagal')),
              ButtonSegment(value: 'broker', label: Text('Broker')),
            ],
            selected: {_jenis},
            onSelectionChanged: (s) => setState(() => _jenis = s.first),
          ),
          const SizedBox(height: 16),
          const Text('Tulis atau tempel nama, satu nama per baris. Nama yang sudah ada dilewati.'),
          const SizedBox(height: 8),
          TextField(
            controller: _teks,
            minLines: 8,
            maxLines: 20,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () async {
              final ada = (await _db.semua('kontak', where: 'jenis = ?', args: [_jenis]))
                  .map((e) => (e['nama'] as String).toLowerCase())
                  .toSet();
              var n = 0;
              for (final baris in _teks.text.split('\n')) {
                final nama = baris.trim();
                if (nama.isEmpty || ada.contains(nama.toLowerCase())) continue;
                await _db.simpan('kontak', {'nama': nama, 'jenis': _jenis});
                ada.add(nama.toLowerCase());
                n++;
              }
              if (!context.mounted) return;
              pesan(context, '$n nama ditambahkan.');
              Navigator.pop(context);
            },
            child: const Text('TAMBAHKAN', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}

/// Aset dan kewajiban yang diisi manual untuk Neraca.
class DaftarPosNeraca extends StatefulWidget {
  const DaftarPosNeraca({super.key});
  @override
  State<DaftarPosNeraca> createState() => _DaftarPosNeracaState();
}

class _DaftarPosNeracaState extends State<DaftarPosNeraca> {
  List<Map<String, dynamic>> _data = [];

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final d = await _db.semua('pos_neraca', orderBy: 'jenis, id');
    setState(() => _data = d);
  }

  Future<void> _form([Map<String, dynamic>? d]) async {
    final nama = TextEditingController(text: d?['nama'] ?? '');
    final nilai = TextEditingController(text: d == null ? '' : '${d['nilai']}');
    final catatan = TextEditingController(text: d?['catatan'] ?? '');
    var jenis = (d?['jenis'] ?? 'aset') as String;
    final key = GlobalKey<FormState>();
    final simpan = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(d == null ? 'Tambah' : 'Ubah'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'aset', label: Text('Aset')),
                      ButtonSegment(value: 'kewajiban', label: Text('Pinjaman')),
                    ],
                    selected: {jenis},
                    onSelectionChanged: (s) => set(() => jenis = s.first),
                  ),
                  const SizedBox(height: 12),
                  KolomTeks(controller: nama, label: 'Nama (misal: Mobil pick up)', wajib: true),
                  KolomAngka(controller: nilai, label: 'Nilai (Rp)'),
                  KolomTeks(controller: catatan, label: 'Catatan'),
                ],
              ),
            ),
          ),
          actions: [
            if (d != null)
              TextButton(
                onPressed: () async {
                  await _db.hapus('pos_neraca', d['id']);
                  if (c.mounted) Navigator.pop(c, false);
                },
                child: const Text('Hapus'),
              ),
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(c, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (simpan == true) {
      await _db.simpan('pos_neraca', {
        'id': d?['id'],
        'jenis': jenis,
        'nama': nama.text.trim(),
        'nilai': bacaRupiah(nilai.text) ?? 0,
        'catatan': catatan.text.trim(),
      });
    }
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aset & Pinjaman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: _data.isEmpty
          ? const KosongInfo('Belum ada.\nContoh: Mobil pick up (aset), Pinjaman BRI (pinjaman).')
          : ListView(
              children: [
                for (final p in _data)
                  ListTile(
                    leading: Icon(p['jenis'] == 'aset' ? Icons.directions_car : Icons.credit_card),
                    title: Text(p['nama']),
                    subtitle: Text(p['jenis'] == 'aset' ? 'Aset' : 'Pinjaman / utang lain'),
                    trailing: Text(rp(p['nilai'])),
                    onTap: () => _form(p),
                  ),
              ],
            ),
    );
  }
}

class LayarHargaPajak extends StatefulWidget {
  const LayarHargaPajak({super.key});
  @override
  State<LayarHargaPajak> createState() => _LayarHargaPajakState();
}

class _LayarHargaPajakState extends State<LayarHargaPajak> {
  final _selisih = TextEditingController();
  final _pph = TextEditingController();
  final _key = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    selisihHargaDefault().then((v) => _selisih.text = '$v');
    persenPph().then((v) => _pph.text = v.toString().replaceAll('.', ','));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Harga & Pajak')),
      body: Form(
        key: _key,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            KolomAngka(controller: _selisih, label: 'Selisih harga jual default per kg (Rp)'),
            const Text('Saat jual ayam, harga jual otomatis diisi: harga beli terakhir + selisih ini.'),
            const SizedBox(height: 24),
            KolomAngka(controller: _pph, label: 'PPh Final (%) dari penjualan', desimal: true),
            const Text('Isi 0 kalau tidak mau dihitung. Ini hanya perkiraan, angka pasti dari kantor pajak.'),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: () async {
                if (!_key.currentState!.validate()) return;
                await _db.simpanPengaturan('selisih_harga', '${bacaRupiah(_selisih.text)}');
                await _db.simpanPengaturan('pph_persen', '${bacaKg(_pph.text)}');
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('SIMPAN', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
