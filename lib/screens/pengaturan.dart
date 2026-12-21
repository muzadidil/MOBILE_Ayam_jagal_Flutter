import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/ekspor.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/logo_ayam.dart';
import '../widgets/tema.dart';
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Kartu(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const LogoAyam(ukuran: 54),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Catatan Ayam', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('Semua data tersimpan di HP ini. Rajin cadangkan ke Google Drive.',
                          style: TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _Judul('DATA MASTER'),
          GrupMenu([
            _menu(Icons.account_balance_rounded, Rona.langit, 'Uang tunai & rekening bank',
                'BCA, Mandiri, nomor rekening, saldo awal', () => buka(const DaftarAkunKas())),
            _menu(Icons.groups_rounded, Rona.nila, 'Daftar penjagal', 'Tambah, ubah nama, nomor HP',
                () => buka(const DaftarKontak(jenis: 'penjagal', modeMaster: true))),
            _menu(Icons.store_rounded, Rona.kuning, 'Daftar broker', 'Tambah, ubah nama, nomor HP',
                () => buka(const DaftarKontak(jenis: 'broker', modeMaster: true))),
            _menu(Icons.playlist_add_rounded, Rona.ungu, 'Tempel banyak nama sekaligus',
                'Isi daftar penjagal/broker dari catatan', () => buka(const LayarImporNama())),
            _menu(Icons.directions_car_rounded, Rona.biru, 'Aset & pinjaman',
                'Mobil, peralatan, pinjaman bank (untuk Neraca)', () => buka(const DaftarPosNeraca())),
            _menu(Icons.tune_rounded, Rona.pink, 'Harga & pajak', 'Selisih harga jual default, persen PPh Final',
                () => buka(const LayarHargaPajak())),
          ]),
          const _Judul('LAPORAN'),
          GrupMenu([
            _menu(Icons.table_chart_rounded, Rona.hijau, 'Ekspor ke Excel', 'Kirim lewat WhatsApp, Drive, email',
                () => _ekspor(context)),
            _menu(Icons.balance_rounded, Rona.tosca, 'Neraca', 'Aset, kewajiban, modal',
                () => buka(const LayarNeraca())),
          ]),
          const _Judul('CADANGAN DATA'),
          GrupMenu([
            _menu(Icons.cloud_upload_rounded, Rona.langit, 'Cadangkan ke Google Drive',
                'Pilih "Drive" saat menu bagikan muncul', () async {
              try {
                await cadangkanData();
              } catch (e) {
                if (context.mounted) pesan(context, 'Gagal mencadangkan: $e');
              }
            }),
            _menu(Icons.restore_rounded, Rona.oranye, 'Pulihkan dari cadangan', 'Ganti semua data dengan file cadangan',
                () async {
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
          ]),
        ],
      ),
    );
  }

  Widget _menu(IconData i, Rona rona, String judul, String ket, VoidCallback tap) =>
      BarisMenu(ikon: i, rona: rona, judul: judul, ket: ket, onTap: tap);

  Future<void> _ekspor(BuildContext context) async {
    final sekarang = DateTime.now();
    Widget opsi(BuildContext c, IconData ikon, String teks, Periode p) => SimpleDialogOption(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          onPressed: () => Navigator.pop(c, p),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Rona.hijau.muda,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(ikon, color: Rona.hijau.warna),
                const SizedBox(width: 12),
                Expanded(child: Text(teks, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              ],
            ),
          ),
        );
    final pilihan = await showDialog<Periode>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Ekspor periode'),
        contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 20),
        children: [
          opsi(c, Icons.calendar_today_rounded, 'Bulan ini (${namaBulan(sekarang)})',
              Periode(DateTime(sekarang.year, sekarang.month))),
          opsi(c, Icons.history_rounded, 'Bulan lalu (${namaBulan(DateTime(sekarang.year, sekarang.month - 1))})',
              Periode(DateTime(sekarang.year, sekarang.month - 1))),
          opsi(c, Icons.all_inclusive_rounded, 'Semua data', const Periode(null)),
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

/// Judul kelompok menu di Pengaturan.
class _Judul extends StatelessWidget {
  final String teks;
  const _Judul(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 22, 6, 10),
        child: Text(
          teks,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: Warna.utamaTeks),
        ),
      );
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'penjagal', label: Text('Penjagal'), icon: Icon(Icons.groups_rounded)),
              ButtonSegment(value: 'broker', label: Text('Broker'), icon: Icon(Icons.store_rounded)),
            ],
            selected: {_jenis},
            onSelectionChanged: (s) => setState(() => _jenis = s.first),
          ),
          const SizedBox(height: 16),
          const KotakInfo(
            'Tulis atau tempel nama, satu nama per baris. Nama yang sudah ada dilewati.',
            ikon: Icons.content_paste_rounded,
            rona: Rona.ungu,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _teks,
            minLines: 8,
            maxLines: 20,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, height: 1.5),
            decoration: const InputDecoration(hintText: 'Contoh:\nPak Budi\nBu Siti\nMas Joko'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
            icon: const Icon(Icons.playlist_add_check_rounded, size: 26),
            label: const Text('TAMBAHKAN', style: TextStyle(fontSize: 18)),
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
                style: TextButton.styleFrom(foregroundColor: Warna.rugi),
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
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: _data.isEmpty
          ? const KosongInfo('Belum ada.\nContoh: Mobil pick up (aset), Pinjaman BRI (pinjaman).')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
              children: [
                for (final p in _data)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Kartu(
                      onTap: () => _form(p),
                      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                      child: Row(
                        children: [
                          Lencana(
                            p['jenis'] == 'aset' ? Icons.directions_car_rounded : Icons.credit_card_rounded,
                            p['jenis'] == 'aset' ? Rona.biru : Rona.merah,
                            ukuran: 44,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p['nama'], style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                                Text(p['jenis'] == 'aset' ? 'Aset' : 'Pinjaman / utang lain',
                                    style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(rp(p['nilai']),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800, fontFeatures: angkaRata)),
                        ],
                      ),
                    ),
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
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            KolomAngka(controller: _selisih, label: 'Selisih harga jual default per kg (Rp)'),
            const KotakInfo(
              'Saat jual ayam, harga jual otomatis diisi: harga beli terakhir + selisih ini.',
              ikon: Icons.sell_rounded,
              rona: Rona.hijau,
            ),
            const SizedBox(height: 24),
            KolomAngka(controller: _pph, label: 'PPh Final (%) dari penjualan', desimal: true),
            const KotakInfo(
              'Isi 0 kalau tidak mau dihitung. Ini hanya perkiraan, angka pasti dari kantor pajak.',
              ikon: Icons.receipt_long_rounded,
              rona: Rona.pink,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
              icon: const Icon(Icons.check_circle_rounded, size: 24),
              label: const Text('SIMPAN', style: TextStyle(fontSize: 18)),
              onPressed: () async {
                if (!_key.currentState!.validate()) return;
                await _db.simpanPengaturan('selisih_harga', '${bacaRupiah(_selisih.text)}');
                await _db.simpanPengaturan('pph_persen', '${bacaKg(_pph.text)}');
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
