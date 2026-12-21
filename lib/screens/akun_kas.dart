import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/tema.dart';
import '../widgets/umum.dart';

final _db = AppDatabase.instance;

/// Master rekening: Kas Tunai, BCA, Mandiri, dll. beserta nomor rekening.
class DaftarAkunKas extends StatefulWidget {
  const DaftarAkunKas({super.key});
  @override
  State<DaftarAkunKas> createState() => _DaftarAkunKasState();
}

class _DaftarAkunKasState extends State<DaftarAkunKas> {
  List<Map<String, dynamic>> _data = [];

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final d = await saldoAkun();
    setState(() => _data = d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Uang Tunai & Rekening Bank')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('Rekening baru'),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const FormAkunKas()));
          _segarkan();
        },
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
        itemCount: _data.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final a = _data[i];
          final rek = [a['bank'], a['no_rekening'], a['atas_nama']]
              .where((e) => e != null && e.toString().isNotEmpty)
              .join(' · ');
          final tunai = a['jenis'] == 'Tunai';
          return Kartu(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => MutasiAkun(akun: a)));
              _segarkan();
            },
            child: Row(
              children: [
                Lencana(tunai ? Icons.payments_rounded : Icons.account_balance_rounded,
                    tunai ? Rona.hijau : Rona.langit,
                    ukuran: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a['nama'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      if (rek.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(rek, style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(rp(a['saldo']),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontFeatures: angkaRata)),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Seperti rekening koran: semua uang masuk/keluar di satu akun.
/// Dipakai untuk mencocokkan dengan mutasi dari bank.
class MutasiAkun extends StatefulWidget {
  final Map<String, dynamic> akun;
  const MutasiAkun({super.key, required this.akun});
  @override
  State<MutasiAkun> createState() => _MutasiAkunState();
}

class _MutasiAkunState extends State<MutasiAkun> {
  Periode _periode = Periode(DateTime(DateTime.now().year, DateTime.now().month));
  List<Map<String, dynamic>> _baris = [];
  int _saldoAwal = 0;

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final id = widget.akun['id'] as int;
    var awal = (widget.akun['saldo_awal'] as num).round();
    if (_periode.dari != null) {
      final sebelum = DateTime.parse(_periode.dari!).subtract(const Duration(days: 1));
      final s = await saldoAkun(sampai: tglSimpan(sebelum));
      awal = s.firstWhere((e) => e['id'] == id)['saldo'] as int;
    }
    final m = await mutasiAkun(id, dari: _periode.dari, sampai: _periode.sampai);
    var saldo = awal;
    for (final b in m) {
      saldo += (b['masuk'] as num).round() - (b['keluar'] as num).round();
      b['saldo'] = saldo;
    }
    setState(() {
      _saldoAwal = awal;
      _baris = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.akun;
    final saldoAkhir = _baris.isEmpty ? _saldoAwal : _baris.last['saldo'] as int;
    final tunai = a['jenis'] == 'Tunai';
    return Scaffold(
      appBar: AppBar(
        title: Text(a['nama']),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Ubah rekening',
              style: IconButton.styleFrom(backgroundColor: Warna.utamaMuda),
              icon: const Icon(Icons.edit_rounded, color: Warna.utamaTeks),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => FormAkunKas(data: a)));
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if ((a['no_rekening'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: KotakInfo(
                '${a['bank'] ?? ''} ${a['no_rekening']} ${a['atas_nama'] ?? ''}',
                ikon: tunai ? Icons.payments_rounded : Icons.account_balance_rounded,
                rona: tunai ? Rona.hijau : Rona.langit,
              ),
            ),
          PemilihPeriode(
            periode: _periode,
            onBerubah: (p) {
              _periode = p;
              _segarkan();
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Kartu(bayangan: false, sudut: 16, child: BarisLaporan('Saldo awal', _saldoAwal)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _baris.isEmpty
                ? const KosongInfo('Tidak ada uang masuk/keluar di periode ini.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: _baris.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final b = _baris[i];
                      final masuk = (b['masuk'] as num) > 0;
                      final rona = masuk ? Rona.hijau : Rona.merah;
                      return Kartu(
                        bayangan: false,
                        sudut: 18,
                        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                        child: Row(
                          children: [
                            Lencana(masuk ? Icons.south_west_rounded : Icons.north_east_rounded, rona,
                                ukuran: 40, lembut: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b['keterangan'],
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      tglTampil(b['tanggal']),
                                      if ((b['catatan'] ?? '').toString().isNotEmpty) b['catatan'],
                                    ].join(' · '),
                                    style: const TextStyle(fontSize: 13, color: Warna.teksLembut),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(masuk ? '+${rp(b['masuk'])}' : '-${rp(b['keluar'])}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: masuk ? Warna.untung : Warna.rugi,
                                      fontFeatures: angkaRata,
                                    )),
                                Text(rp(b['saldo']),
                                    style: const TextStyle(
                                        fontSize: 12.5, color: Warna.teksLembut, fontFeatures: angkaRata)),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Warna.kartu,
              border: Border(top: BorderSide(color: Warna.garis)),
              boxShadow: [BoxShadow(color: Color(0x12B4702A), blurRadius: 16, offset: Offset(0, -4))],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: BarisLaporan('Saldo akhir', saldoAkhir, tebal: true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FormAkunKas extends StatefulWidget {
  final Map<String, dynamic>? data;
  const FormAkunKas({super.key, this.data});
  @override
  State<FormAkunKas> createState() => _FormAkunKasState();
}

class _FormAkunKasState extends State<FormAkunKas> {
  final _key = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _bank = TextEditingController();
  final _rek = TextEditingController();
  final _an = TextEditingController();
  final _saldo = TextEditingController(text: '0');
  String _jenis = 'Bank';

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    if (d != null) {
      _nama.text = d['nama'] ?? '';
      _bank.text = d['bank'] ?? '';
      _rek.text = d['no_rekening'] ?? '';
      _an.text = d['atas_nama'] ?? '';
      _saldo.text = '${d['saldo_awal']}';
      _jenis = d['jenis'] ?? 'Bank';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.data == null ? 'Rekening Baru' : 'Ubah Rekening'),
        actions: [
          if (widget.data != null)
            TombolHapus(
              onPressed: () async {
                final id = widget.data!['id'] as int;
                final dipakai = await _db.jumlahPemakaian('pembayaran', 'akun_kas_id', id) +
                    await _db.jumlahPemakaian('biaya', 'akun_kas_id', id);
                if (!context.mounted) return;
                if (dipakai > 0) {
                  pesan(context, 'Tidak bisa dihapus: sudah dipakai di $dipakai catatan.');
                  return;
                }
                if (await tanyaYakin(context, 'Hapus rekening ini?', widget.data!['nama'])) {
                  await _db.hapus('akun_kas', id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _key,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'Bank', label: Text('Rekening bank'), icon: Icon(Icons.account_balance_rounded)),
                ButtonSegment(value: 'Tunai', label: Text('Uang tunai'), icon: Icon(Icons.payments_rounded)),
              ],
              selected: {_jenis},
              onSelectionChanged: (s) => setState(() => _jenis = s.first),
            ),
            const SizedBox(height: 20),
            KolomTeks(controller: _nama, label: 'Nama tampil (misal: BCA Usaha)', wajib: true),
            if (_jenis == 'Bank') ...[
              KolomTeks(controller: _bank, label: 'Nama bank (BCA, Mandiri, BRI, ...)'),
              KolomTeks(controller: _rek, label: 'Nomor rekening', keyboard: TextInputType.number),
              KolomTeks(controller: _an, label: 'Atas nama'),
            ],
            KolomAngka(controller: _saldo, label: 'Saldo awal saat mulai pakai aplikasi (Rp)'),
            const SizedBox(height: 6),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
              icon: const Icon(Icons.check_circle_rounded, size: 24),
              label: const Text('SIMPAN', style: TextStyle(fontSize: 18)),
              onPressed: () async {
                if (!_key.currentState!.validate()) return;
                await _db.simpan('akun_kas', {
                  'id': widget.data?['id'],
                  'nama': _nama.text.trim(),
                  'jenis': _jenis,
                  'bank': _jenis == 'Bank' ? _bank.text.trim() : null,
                  'no_rekening': _jenis == 'Bank' ? _rek.text.trim() : null,
                  'atas_nama': _jenis == 'Bank' ? _an.text.trim() : null,
                  'saldo_awal': bacaRupiah(_saldo.text) ?? 0,
                });
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
