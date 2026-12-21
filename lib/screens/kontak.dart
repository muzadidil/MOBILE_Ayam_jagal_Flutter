import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/tema.dart';
import '../widgets/umum.dart';
import 'form_transaksi.dart';

final _db = AppDatabase.instance;

/// Daftar penjagal (dengan piutangnya) atau broker (dengan utang kita).
class DaftarKontak extends StatefulWidget {
  final String jenis; // 'penjagal' atau 'broker'
  final bool modeMaster; // true = dari Pengaturan (ubah nama/hp)
  const DaftarKontak({super.key, required this.jenis, this.modeMaster = false});
  @override
  State<DaftarKontak> createState() => _DaftarKontakState();
}

class _DaftarKontakState extends State<DaftarKontak> {
  List<Map<String, dynamic>> _data = [];
  bool _muat = true;

  bool get _penjagal => widget.jenis == 'penjagal';

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final d = await saldoKontak(widget.jenis);
    setState(() {
      _data = d;
      _muat = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _data.fold<int>(0, (s, e) => s + (e['saldo'] as int));
    final judul = widget.modeMaster
        ? (_penjagal ? 'Daftar Penjagal' : 'Daftar Broker')
        : (_penjagal ? 'Piutang Penjagal' : 'Utang ke Broker');
    final rona = _penjagal ? Rona.nila : Rona.kuning;
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(_penjagal ? 'Penjagal baru' : 'Broker baru'),
        onPressed: () async {
          await Navigator.push(context,
              MaterialPageRoute(builder: (_) => FormKontak(jenis: widget.jenis)));
          _segarkan();
        },
      ),
      body: _muat
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (!widget.modeMaster)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: KartuJumlah(
                      ikon: _penjagal ? Icons.groups_rounded : Icons.store_rounded,
                      rona: rona,
                      label: _penjagal ? 'Total piutang semua penjagal' : 'Total utang ke broker',
                      nilai: rp(total),
                    ),
                  ),
                Expanded(
                  child: _data.isEmpty
                      ? KosongInfo(_penjagal
                          ? 'Belum ada penjagal.\nTekan "Penjagal baru" di bawah.'
                          : 'Belum ada broker.\nTekan "Broker baru" di bawah.')
                      : RefreshIndicator(
                          onRefresh: _segarkan,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 104),
                            itemCount: _data.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final k = _data[i];
                              final saldo = k['saldo'] as int;
                              final hp = (k['hp'] ?? '').toString();
                              return Kartu(
                                padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => widget.modeMaster
                                          ? FormKontak(jenis: widget.jenis, data: k)
                                          : DetailKontak(kontak: k),
                                    ),
                                  );
                                  _segarkan();
                                },
                                child: Row(
                                  children: [
                                    AvatarNama(k['nama'], rona),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.baseline,
                                            textBaseline: TextBaseline.alphabetic,
                                            children: [
                                              Expanded(
                                                child: Text(k['nama'],
                                                    style: const TextStyle(
                                                        fontSize: 17, fontWeight: FontWeight.w700)),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(rp(saldo),
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w800,
                                                    color: saldo > 0 ? Warna.rugi : Warna.teks,
                                                    fontFeatures: angkaRata,
                                                  )),
                                            ],
                                          ),
                                          if (hp.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 2),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.phone_rounded, size: 15, color: Warna.teksLembut),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(hp,
                                                        style: const TextStyle(
                                                            fontSize: 14, color: Warna.teksLembut)),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

/// Riwayat satu penjagal/broker: jual/beli dan pembayaran, dengan sisa berjalan.
class DetailKontak extends StatefulWidget {
  final Map<String, dynamic> kontak;
  const DetailKontak({super.key, required this.kontak});
  @override
  State<DetailKontak> createState() => _DetailKontakState();
}

class _DetailKontakState extends State<DetailKontak> {
  List<Map<String, dynamic>> _baris = [];
  int _sisa = 0;

  bool get _penjagal => widget.kontak['jenis'] == 'penjagal';

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final id = widget.kontak['id'];
    final tx = _penjagal
        ? await _db.semua('penjualan', where: 'penjagal_id = ?', args: [id])
        : await _db.semua('pembelian', where: 'broker_id = ?', args: [id]);
    final bayar = await _db.semua('pembayaran',
        where: 'kontak_id = ? AND arah = ?', args: [id, _penjagal ? 'masuk' : 'keluar']);
    final baris = <Map<String, dynamic>>[
      for (final t in tx)
        {
          'jenisBaris': _penjagal ? 'jual' : 'beli',
          'data': t,
          'tanggal': t['tanggal'],
          'tambah': ((t['kg'] as num) * (t['harga_kg'] as num)).round(),
          'kurang': 0,
        },
      for (final b in bayar)
        {'jenisBaris': 'bayar', 'data': b, 'tanggal': b['tanggal'], 'tambah': 0, 'kurang': b['jumlah']},
    ];
    baris.sort((a, b) => (a['tanggal'] as String).compareTo(b['tanggal'] as String));
    var s = 0;
    for (final b in baris) {
      s += (b['tambah'] as int) - (b['kurang'] as int);
      b['sisa'] = s;
    }
    setState(() {
      _baris = baris.reversed.toList();
      _sisa = s;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.kontak['nama'])),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: KartuJumlah(
              ikon: _penjagal ? Icons.groups_rounded : Icons.store_rounded,
              rona: _penjagal ? Rona.nila : Rona.kuning,
              label: _penjagal ? 'Sisa piutang' : 'Sisa utang kita',
              nilai: rp(_sisa),
              warnaNilai: _sisa > 0 ? Warna.rugi : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              icon: Icon(_penjagal ? Icons.payments_rounded : Icons.send_rounded),
              label: Text(_penjagal ? 'TERIMA BAYAR' : 'BAYAR KE BROKER', style: const TextStyle(fontSize: 18)),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FormBayar(
                      arah: _penjagal ? 'masuk' : 'keluar',
                      kontakId: widget.kontak['id'],
                    ),
                  ),
                );
                _segarkan();
              },
            ),
          ),
          if (_baris.isNotEmpty) const Align(alignment: Alignment.centerLeft, child: JudulBagian('RIWAYAT')),
          Expanded(
            child: _baris.isEmpty
                ? const KosongInfo('Belum ada catatan.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: _baris.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final b = _baris[i];
                      final d = b['data'] as Map<String, dynamic>;
                      final bayar = b['jenisBaris'] == 'bayar';
                      final rona = bayar
                          ? (_penjagal ? Rona.tosca : Rona.oranye)
                          : (_penjagal ? Rona.hijau : Rona.biru);
                      final ikon = bayar
                          ? (_penjagal ? Icons.payments_rounded : Icons.send_rounded)
                          : (_penjagal ? Icons.local_shipping_rounded : Icons.shopping_cart_rounded);
                      return Kartu(
                        bayangan: false,
                        sudut: 18,
                        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                        onTap: () async {
                          final Widget form = bayar
                              ? FormBayar(arah: d['arah'], data: d)
                              : (_penjagal ? FormJual(data: d) : FormBeli(data: d));
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => form));
                          _segarkan();
                        },
                        child: Row(
                          children: [
                            Lencana(ikon, rona, ukuran: 42, lembut: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bayar
                                        ? 'Bayar ${rp(b['kurang'])}'
                                        : '${kg(d['kg'])} x ${rp(d['harga_kg'])} = ${rp(b['tambah'])}',
                                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('${tglTampil(b['tanggal'])} · sisa ${rp(b['sisa'])}',
                                      style: const TextStyle(fontSize: 13.5, color: Warna.teksLembut)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: Warna.teksSamar),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Tambah/ubah nama penjagal atau broker.
class FormKontak extends StatefulWidget {
  final String jenis;
  final Map<String, dynamic>? data;
  const FormKontak({super.key, required this.jenis, this.data});
  @override
  State<FormKontak> createState() => _FormKontakState();
}

class _FormKontakState extends State<FormKontak> {
  final _key = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _catatan = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nama.text = widget.data?['nama'] ?? '';
    _hp.text = widget.data?['hp'] ?? '';
    _catatan.text = widget.data?['catatan'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final penjagal = widget.jenis == 'penjagal';
    return Scaffold(
      appBar: AppBar(
        title: Text(penjagal ? 'Data Penjagal' : 'Data Broker'),
        actions: [
          if (widget.data != null)
            TombolHapus(
              onPressed: () async {
                final id = widget.data!['id'] as int;
                final dipakai = await _db.jumlahPemakaian(
                        penjagal ? 'penjualan' : 'pembelian', penjagal ? 'penjagal_id' : 'broker_id', id) +
                    await _db.jumlahPemakaian('pembayaran', 'kontak_id', id);
                if (!context.mounted) return;
                if (dipakai > 0) {
                  pesan(context, 'Tidak bisa dihapus: masih ada $dipakai catatan atas nama ini.');
                  return;
                }
                if (await tanyaYakin(context, 'Hapus ${widget.data!['nama']}?', 'Nama ini akan dihapus.')) {
                  await _db.hapus('kontak', id);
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
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: KotakInfo(
                penjagal ? 'Penjagal adalah pembeli ayam dari saya.' : 'Broker adalah tempat saya membeli ayam.',
                ikon: penjagal ? Icons.groups_rounded : Icons.store_rounded,
                rona: penjagal ? Rona.nila : Rona.kuning,
              ),
            ),
            KolomTeks(controller: _nama, label: 'Nama', wajib: true),
            KolomTeks(controller: _hp, label: 'No. HP (boleh kosong)', keyboard: TextInputType.phone),
            KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
            const SizedBox(height: 6),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
              icon: const Icon(Icons.check_circle_rounded, size: 24),
              label: const Text('SIMPAN', style: TextStyle(fontSize: 18)),
              onPressed: () async {
                if (!_key.currentState!.validate()) return;
                await _db.simpan('kontak', {
                  'id': widget.data?['id'],
                  'nama': _nama.text.trim(),
                  'jenis': widget.jenis,
                  'hp': _hp.text.trim(),
                  'catatan': _catatan.text.trim(),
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
