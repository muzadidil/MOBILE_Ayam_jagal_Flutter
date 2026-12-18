import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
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
        icon: const Icon(Icons.add),
        label: const Text('Rekening baru'),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const FormAkunKas()));
          _segarkan();
        },
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: _data.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final a = _data[i];
          final rek = [a['bank'], a['no_rekening'], a['atas_nama']]
              .where((e) => e != null && e.toString().isNotEmpty)
              .join(' · ');
          return ListTile(
            minVerticalPadding: 16,
            leading: Icon(a['jenis'] == 'Tunai' ? Icons.payments : Icons.account_balance),
            title: Text(a['nama'], style: const TextStyle(fontSize: 18)),
            subtitle: rek.isEmpty ? null : Text(rek),
            trailing: Text(rp(a['saldo']), style: const TextStyle(fontWeight: FontWeight.bold)),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => MutasiAkun(akun: a)));
              _segarkan();
            },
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
    return Scaffold(
      appBar: AppBar(
        title: Text(a['nama']),
        actions: [
          IconButton(
            tooltip: 'Ubah rekening',
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => FormAkunKas(data: a)));
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if ((a['no_rekening'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${a['bank'] ?? ''} ${a['no_rekening']} ${a['atas_nama'] ?? ''}'),
            ),
          PemilihPeriode(
            periode: _periode,
            onBerubah: (p) {
              _periode = p;
              _segarkan();
            },
          ),
          BarisLaporan('Saldo awal', _saldoAwal),
          const Divider(height: 1),
          Expanded(
            child: _baris.isEmpty
                ? const KosongInfo('Tidak ada uang masuk/keluar di periode ini.')
                : ListView.separated(
                    itemCount: _baris.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final b = _baris[i];
                      final masuk = (b['masuk'] as num) > 0;
                      return ListTile(
                        dense: true,
                        title: Text(b['keterangan']),
                        subtitle: Text([
                          tglTampil(b['tanggal']),
                          if ((b['catatan'] ?? '').toString().isNotEmpty) b['catatan'],
                        ].join(' · ')),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(masuk ? '+${rp(b['masuk'])}' : '-${rp(b['keluar'])}',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: masuk ? Colors.green.shade700 : Colors.red.shade700)),
                            Text(rp(b['saldo']), style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          BarisLaporan('Saldo akhir', saldoAkhir, tebal: true),
          const SizedBox(height: 8),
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
            IconButton(
              icon: const Icon(Icons.delete_outline),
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
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Bank', label: Text('Rekening bank'), icon: Icon(Icons.account_balance)),
                ButtonSegment(value: 'Tunai', label: Text('Uang tunai'), icon: Icon(Icons.payments)),
              ],
              selected: {_jenis},
              onSelectionChanged: (s) => setState(() => _jenis = s.first),
            ),
            const SizedBox(height: 16),
            KolomTeks(controller: _nama, label: 'Nama tampil (misal: BCA Usaha)', wajib: true),
            if (_jenis == 'Bank') ...[
              KolomTeks(controller: _bank, label: 'Nama bank (BCA, Mandiri, BRI, ...)'),
              KolomTeks(controller: _rek, label: 'Nomor rekening', keyboard: TextInputType.number),
              KolomTeks(controller: _an, label: 'Atas nama'),
            ],
            KolomAngka(controller: _saldo, label: 'Saldo awal saat mulai pakai aplikasi (Rp)'),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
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
              child: const Text('SIMPAN', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
