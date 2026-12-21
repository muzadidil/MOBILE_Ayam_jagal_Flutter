import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../services/hitung.dart';
import '../widgets/format.dart';
import '../widgets/hiasan.dart';
import '../widgets/tema.dart';
import '../widgets/umum.dart';

/// Formulir isian: beli, jual, pembayaran, biaya, susut/mati.
/// Semua formulir memakai pola yang sama:
/// isi kolom -> tekan SIMPAN besar di bawah -> kembali ke layar sebelumnya.

final _db = AppDatabase.instance;

/// Kerangka formulir: judul, isi, tombol SIMPAN dan (kalau ubah) tombol HAPUS.
class _Kerangka extends StatelessWidget {
  final String judul;
  final IconData ikon;
  final Rona rona;
  final String keterangan;
  final GlobalKey<FormState> formKey;
  final List<Widget> isi;
  final Future<void> Function() onSimpan;
  final Future<void> Function()? onHapus;
  const _Kerangka({
    required this.judul,
    required this.ikon,
    required this.rona,
    required this.keterangan,
    required this.formKey,
    required this.isi,
    required this.onSimpan,
    this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(judul),
        actions: [
          if (onHapus != null)
            TombolHapus(
              onPressed: () async {
                if (await tanyaYakin(context, 'Hapus catatan ini?', 'Data yang dihapus tidak bisa kembali.')) {
                  await onHapus!();
                  if (context.mounted) Navigator.pop(context, true);
                }
              },
            ),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: rona.muda, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Lencana(ikon, rona, ukuran: 50),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(keterangan,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Warna.teks)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...isi,
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Warna.kartu,
          border: Border(top: BorderSide(color: Warna.garis)),
          boxShadow: [BoxShadow(color: Color(0x12B4702A), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
              icon: const Icon(Icons.check_circle_rounded, size: 26),
              label: const Text('SIMPAN', style: TextStyle(fontSize: 20)),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await onSimpan();
                if (context.mounted) Navigator.pop(context, true);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak berwarna berisi total yang dihitung otomatis.
class _KotakTotal extends StatelessWidget {
  final String label;
  final String nilai;
  final String ket;
  final Rona rona;
  const _KotakTotal({required this.label, required this.nilai, required this.ket, required this.rona});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: rona.muda,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: rona.terang.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Warna.teksLembut)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(nilai,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: rona.warna,
                    fontFeatures: angkaRata,
                  )),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 17, color: rona.warna),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(ket,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Warna.teksLembut)),
                ),
              ],
            ),
          ],
        ),
      );
}

/// Tambah broker/penjagal baru langsung dari formulir.
Future<int?> tambahKontakCepat(BuildContext context, String jenis) async {
  final c = TextEditingController();
  final nama = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(jenis == 'penjagal' ? 'Penjagal baru' : 'Broker baru'),
      content: TextField(
        controller: c,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        decoration: const InputDecoration(labelText: 'Nama', prefixIcon: Icon(Icons.person_rounded)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Tambah')),
      ],
    ),
  );
  if (nama == null || nama.isEmpty) return null;
  return _db.simpan('kontak', {'nama': nama, 'jenis': jenis});
}

/// Dropdown kontak + tombol "+" untuk tambah baru.
class _PilihKontak extends StatelessWidget {
  final String jenis;
  final List<Map<String, dynamic>> daftar;
  final int? nilai;
  final ValueChanged<int?> onBerubah;
  final VoidCallback onTambah;
  const _PilihKontak(
      {required this.jenis,
      required this.daftar,
      required this.nilai,
      required this.onBerubah,
      required this.onTambah});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: PilihMaster(
              label: jenis == 'penjagal' ? 'Penjagal' : 'Broker',
              pilihan: daftar,
              nilai: nilai,
              onBerubah: onBerubah,
              teks: (e) => e['nama'] as String,
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(
            iconSize: 28,
            tooltip: 'Tambah baru',
            style: IconButton.styleFrom(
              backgroundColor: Warna.utamaMuda,
              foregroundColor: Warna.utamaTeks,
              minimumSize: const Size(60, 60),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: onTambah,
          ),
        ],
      );
}

// ===================== BELI DARI BROKER =====================

class FormBeli extends StatefulWidget {
  final Map<String, dynamic>? data;
  const FormBeli({super.key, this.data});
  @override
  State<FormBeli> createState() => _FormBeliState();
}

class _FormBeliState extends State<FormBeli> {
  final _key = GlobalKey<FormState>();
  late DateTime _tgl;
  int? _broker;
  final _ekor = TextEditingController();
  final _kg = TextEditingController();
  final _harga = TextEditingController();
  final _catatan = TextEditingController();
  List<Map<String, dynamic>> _brokers = [];

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _tgl = d == null ? DateTime.now() : DateTime.parse(d['tanggal']);
    _broker = d?['broker_id'];
    if (d != null) {
      _ekor.text = '${d['ekor']}';
      _kg.text = '${d['kg']}';
      _harga.text = '${d['harga_kg']}';
      _catatan.text = d['catatan'] ?? '';
    }
    _muat();
  }

  Future<void> _muat() async {
    final b = await _db.semua('kontak', where: "jenis = 'broker'", orderBy: 'nama');
    setState(() {
      _brokers = b;
      if (_broker == null && b.length == 1) _broker = b.first['id'];
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = (bacaKg(_kg.text) ?? 0) * (bacaRupiah(_harga.text) ?? 0);
    return _Kerangka(
      judul: widget.data == null ? 'Beli Ayam' : 'Ubah Pembelian',
      ikon: Icons.shopping_cart_rounded,
      rona: Rona.biru,
      keterangan: 'Catat ayam yang dibeli dari broker.',
      formKey: _key,
      onHapus: widget.data == null ? null : () => _db.hapus('pembelian', widget.data!['id']),
      onSimpan: () => _db.simpan('pembelian', {
        'id': widget.data?['id'],
        'tanggal': tglSimpan(_tgl),
        'broker_id': _broker,
        'ekor': bacaRupiah(_ekor.text) ?? 0,
        'kg': bacaKg(_kg.text),
        'harga_kg': bacaRupiah(_harga.text),
        'catatan': _catatan.text.trim(),
      }),
      isi: [
        KolomTanggal(tanggal: _tgl, onBerubah: (d) => setState(() => _tgl = d)),
        _PilihKontak(
          jenis: 'broker',
          daftar: _brokers,
          nilai: _broker,
          onBerubah: (v) => setState(() => _broker = v),
          onTambah: () async {
            final id = await tambahKontakCepat(context, 'broker');
            if (id != null) {
              _broker = id;
              await _muat();
            }
          },
        ),
        KolomAngka(controller: _kg, label: 'Berat (kg)', desimal: true, onChanged: (_) => setState(() {})),
        KolomAngka(controller: _harga, label: 'Harga beli per kg (Rp)', onChanged: (_) => setState(() {})),
        KolomAngka(controller: _ekor, label: 'Jumlah ekor (boleh kosong)', wajib: false),
        KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
        _KotakTotal(label: 'Total beli', nilai: rp(total), ket: 'Masuk utang ke broker', rona: Rona.biru),
      ],
    );
  }
}

// ===================== JUAL KE PENJAGAL =====================

class FormJual extends StatefulWidget {
  final Map<String, dynamic>? data;
  const FormJual({super.key, this.data});
  @override
  State<FormJual> createState() => _FormJualState();
}

class _FormJualState extends State<FormJual> {
  final _key = GlobalKey<FormState>();
  late DateTime _tgl;
  int? _penjagal;
  final _ekor = TextEditingController();
  final _kg = TextEditingController();
  final _harga = TextEditingController();
  final _catatan = TextEditingController();
  List<Map<String, dynamic>> _daftar = [];
  int? _hargaBeliTerakhir;

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _tgl = d == null ? DateTime.now() : DateTime.parse(d['tanggal']);
    _penjagal = d?['penjagal_id'];
    if (d != null) {
      _ekor.text = '${d['ekor']}';
      _kg.text = '${d['kg']}';
      _harga.text = '${d['harga_kg']}';
      _catatan.text = d['catatan'] ?? '';
    }
    _muat();
  }

  Future<void> _muat() async {
    final p = await _db.semua('kontak', where: "jenis = 'penjagal'", orderBy: 'nama');
    final beli = await _db.semua('pembelian', orderBy: 'tanggal DESC, id DESC');
    final selisih = await selisihHargaDefault();
    setState(() {
      _daftar = p;
      if (beli.isNotEmpty) {
        _hargaBeliTerakhir = (beli.first['harga_kg'] as num).round();
        if (widget.data == null && _harga.text.isEmpty) {
          _harga.text = '${_hargaBeliTerakhir! + selisih}';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final kgJual = bacaKg(_kg.text) ?? 0;
    final harga = bacaRupiah(_harga.text) ?? 0;
    return _Kerangka(
      judul: widget.data == null ? 'Jual Ayam' : 'Ubah Penjualan',
      ikon: Icons.local_shipping_rounded,
      rona: Rona.hijau,
      keterangan: 'Catat ayam yang dijual ke penjagal.',
      formKey: _key,
      onHapus: widget.data == null ? null : () => _db.hapus('penjualan', widget.data!['id']),
      onSimpan: () => _db.simpan('penjualan', {
        'id': widget.data?['id'],
        'tanggal': tglSimpan(_tgl),
        'penjagal_id': _penjagal,
        'ekor': bacaRupiah(_ekor.text) ?? 0,
        'kg': bacaKg(_kg.text),
        'harga_kg': bacaRupiah(_harga.text),
        'catatan': _catatan.text.trim(),
      }),
      isi: [
        KolomTanggal(tanggal: _tgl, onBerubah: (d) => setState(() => _tgl = d)),
        _PilihKontak(
          jenis: 'penjagal',
          daftar: _daftar,
          nilai: _penjagal,
          onBerubah: (v) => setState(() => _penjagal = v),
          onTambah: () async {
            final id = await tambahKontakCepat(context, 'penjagal');
            if (id != null) {
              _penjagal = id;
              await _muat();
            }
          },
        ),
        KolomAngka(controller: _kg, label: 'Berat (kg)', desimal: true, onChanged: (_) => setState(() {})),
        KolomAngka(controller: _harga, label: 'Harga jual per kg (Rp)', onChanged: (_) => setState(() {})),
        if (_hargaBeliTerakhir != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: KotakInfo(
              'Harga beli terakhir ${rp(_hargaBeliTerakhir)}/kg. '
              'Untung ${rp(harga - _hargaBeliTerakhir!)}/kg.',
              ikon: Icons.lightbulb_rounded,
              rona: Rona.hijau,
            ),
          ),
        KolomAngka(controller: _ekor, label: 'Jumlah ekor (boleh kosong)', wajib: false),
        KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
        _KotakTotal(label: 'Total jual', nilai: rp(kgJual * harga), ket: 'Masuk piutang penjagal', rona: Rona.hijau),
      ],
    );
  }
}

// ===================== PEMBAYARAN =====================

/// arah 'masuk' = terima bayar dari penjagal, 'keluar' = bayar ke broker.
class FormBayar extends StatefulWidget {
  final String arah;
  final int? kontakId;
  final Map<String, dynamic>? data;
  const FormBayar({super.key, required this.arah, this.kontakId, this.data});
  @override
  State<FormBayar> createState() => _FormBayarState();
}

class _FormBayarState extends State<FormBayar> {
  final _key = GlobalKey<FormState>();
  late DateTime _tgl;
  int? _kontak;
  int? _akun;
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  List<Map<String, dynamic>> _kontakList = [];
  List<Map<String, dynamic>> _akunList = [];

  String get _jenis => widget.arah == 'masuk' ? 'penjagal' : 'broker';

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _tgl = d == null ? DateTime.now() : DateTime.parse(d['tanggal']);
    _kontak = d?['kontak_id'] ?? widget.kontakId;
    _akun = d?['akun_kas_id'];
    if (d != null) {
      _jumlah.text = '${d['jumlah']}';
      _catatan.text = d['catatan'] ?? '';
    }
    _muat();
  }

  Future<void> _muat() async {
    final k = await saldoKontak(_jenis);
    final a = await _db.semua('akun_kas', orderBy: 'id');
    setState(() {
      _kontakList = k;
      _akunList = a;
      _akun ??= a.isNotEmpty ? a.first['id'] : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final masuk = widget.arah == 'masuk';
    final sisa = _kontakList.where((e) => e['id'] == _kontak).map((e) => e['saldo'] as int).firstOrNull;
    final rona = masuk ? Rona.tosca : Rona.oranye;
    return _Kerangka(
      judul: widget.data != null
          ? 'Ubah Pembayaran'
          : (masuk ? 'Terima Bayar dari Penjagal' : 'Bayar ke Broker'),
      ikon: masuk ? Icons.payments_rounded : Icons.send_rounded,
      rona: rona,
      keterangan: masuk ? 'Penjagal membayar utangnya ke saya.' : 'Saya membayar utang ke broker.',
      formKey: _key,
      onHapus: widget.data == null ? null : () => _db.hapus('pembayaran', widget.data!['id']),
      onSimpan: () => _db.simpan('pembayaran', {
        'id': widget.data?['id'],
        'tanggal': tglSimpan(_tgl),
        'kontak_id': _kontak,
        'arah': widget.arah,
        'jumlah': bacaRupiah(_jumlah.text),
        'akun_kas_id': _akun,
        'catatan': _catatan.text.trim(),
      }),
      isi: [
        KolomTanggal(tanggal: _tgl, onBerubah: (d) => setState(() => _tgl = d)),
        _PilihKontak(
          jenis: _jenis,
          daftar: _kontakList,
          nilai: _kontak,
          onBerubah: (v) => setState(() => _kontak = v),
          onTambah: () async {
            final id = await tambahKontakCepat(context, _jenis);
            if (id != null) {
              _kontak = id;
              await _muat();
            }
          },
        ),
        if (sisa != null && widget.data == null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            decoration: BoxDecoration(color: rona.muda, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(masuk ? 'Sisa piutang' : 'Sisa utang',
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700, color: Warna.teksLembut)),
                      Text(rp(sisa),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: sisa > 0 ? Warna.rugi : Warna.teks,
                            fontFeatures: angkaRata,
                          )),
                    ],
                  ),
                ),
                if (sisa > 0)
                  TextButton(
                    style: TextButton.styleFrom(backgroundColor: Warna.kartu, foregroundColor: rona.warna),
                    onPressed: () => setState(() => _jumlah.text = '$sisa'),
                    child: const Text('Lunasi semua'),
                  ),
              ],
            ),
          ),
        KolomAngka(controller: _jumlah, label: 'Jumlah uang (Rp)'),
        PilihMaster(
          label: masuk ? 'Uang masuk ke' : 'Uang keluar dari',
          pilihan: _akunList,
          nilai: _akun,
          onBerubah: (v) => setState(() => _akun = v),
          teks: teksAkun,
        ),
        KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
      ],
    );
  }
}

// ===================== BIAYA =====================

class FormBiaya extends StatefulWidget {
  final Map<String, dynamic>? data;
  const FormBiaya({super.key, this.data});
  @override
  State<FormBiaya> createState() => _FormBiayaState();
}

class _FormBiayaState extends State<FormBiaya> {
  final _key = GlobalKey<FormState>();
  late DateTime _tgl;
  String? _kategori;
  int? _akun;
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  List<Map<String, dynamic>> _akunList = [];

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _tgl = d == null ? DateTime.now() : DateTime.parse(d['tanggal']);
    _kategori = d?['kategori'];
    _akun = d?['akun_kas_id'];
    if (d != null) {
      _jumlah.text = '${d['jumlah']}';
      _catatan.text = d['catatan'] ?? '';
    }
    _db.semua('akun_kas', orderBy: 'id').then((a) => setState(() {
          _akunList = a;
          _akun ??= a.isNotEmpty ? a.first['id'] : null;
        }));
  }

  @override
  Widget build(BuildContext context) {
    final pilihan = [...kategoriBiaya];
    if (_kategori != null && !pilihan.contains(_kategori)) pilihan.add(_kategori!);
    return _Kerangka(
      judul: widget.data == null ? 'Catat Biaya' : 'Ubah Biaya',
      ikon: Icons.local_gas_station_rounded,
      rona: Rona.merah,
      keterangan: 'Uang keluar untuk keperluan usaha.',
      formKey: _key,
      onHapus: widget.data == null ? null : () => _db.hapus('biaya', widget.data!['id']),
      onSimpan: () => _db.simpan('biaya', {
        'id': widget.data?['id'],
        'tanggal': tglSimpan(_tgl),
        'kategori': _kategori,
        'jumlah': bacaRupiah(_jumlah.text),
        'akun_kas_id': _akun,
        'catatan': _catatan.text.trim(),
      }),
      isi: [
        KolomTanggal(tanggal: _tgl, onBerubah: (d) => setState(() => _tgl = d)),
        const Padding(
          padding: EdgeInsets.only(left: 2),
          child: Text('Untuk apa?', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in pilihan)
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(_ikonBiaya[k] ?? Icons.label_rounded,
                    color: _kategori == k ? Warna.utamaTeks : Rona.merah.warna),
                label: Text(k, style: const TextStyle(fontSize: 16)),
                padding: const EdgeInsets.all(8),
                selected: _kategori == k,
                onSelected: (_) => setState(() => _kategori = k),
              ),
          ],
        ),
        FormField<String>(
          validator: (_) => _kategori == null ? 'Pilih untuk apa' : null,
          builder: (s) => s.hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(s.errorText!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        KolomAngka(controller: _jumlah, label: 'Jumlah uang (Rp)'),
        PilihMaster(
          label: 'Dibayar dari',
          pilihan: _akunList,
          nilai: _akun,
          onBerubah: (v) => setState(() => _akun = v),
          teks: teksAkun,
        ),
        KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
        if (_kategori == kategoriBayarPajak || _kategori == kategoriPrive)
          const KotakInfo(
            'Catatan: ini tidak mengurangi laba usaha, hanya mengurangi saldo uang.',
            rona: Rona.kuning,
          ),
      ],
    );
  }
}

/// Ikon kecil di tiap pilihan biaya, supaya mudah dikenali.
const _ikonBiaya = <String, IconData>{
  'Sopir': Icons.person_rounded,
  'Kernet': Icons.engineering_rounded,
  'Solar': Icons.local_gas_station_rounded,
  'Uang makan': Icons.restaurant_rounded,
  'Gaji karyawan': Icons.groups_rounded,
  'Servis / perbaikan mobil': Icons.build_rounded,
  'Lain-lain': Icons.more_horiz_rounded,
  kategoriBayarPajak: Icons.receipt_long_rounded,
  kategoriPrive: Icons.account_balance_wallet_rounded,
};

// ===================== SUSUT / MATI =====================

class FormSusut extends StatefulWidget {
  final Map<String, dynamic>? data;
  const FormSusut({super.key, this.data});
  @override
  State<FormSusut> createState() => _FormSusutState();
}

class _FormSusutState extends State<FormSusut> {
  final _key = GlobalKey<FormState>();
  late DateTime _tgl;
  final _ekor = TextEditingController();
  final _kg = TextEditingController();
  final _catatan = TextEditingController();

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _tgl = d == null ? DateTime.now() : DateTime.parse(d['tanggal']);
    if (d != null) {
      _ekor.text = '${d['ekor']}';
      _kg.text = '${d['kg']}';
      _catatan.text = d['catatan'] ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Kerangka(
      judul: widget.data == null ? 'Susut / Ayam Mati' : 'Ubah Susut',
      ikon: Icons.heart_broken_rounded,
      rona: Rona.ungu,
      keterangan: 'Isi berat yang hilang di jalan: ayam mati, atau selisih timbangan beli dan jual.',
      formKey: _key,
      onHapus: widget.data == null ? null : () => _db.hapus('susut', widget.data!['id']),
      onSimpan: () => _db.simpan('susut', {
        'id': widget.data?['id'],
        'tanggal': tglSimpan(_tgl),
        'ekor': bacaRupiah(_ekor.text) ?? 0,
        'kg': bacaKg(_kg.text),
        'catatan': _catatan.text.trim(),
      }),
      isi: [
        KolomTanggal(tanggal: _tgl, onBerubah: (d) => setState(() => _tgl = d)),
        KolomAngka(controller: _kg, label: 'Berat hilang (kg)', desimal: true),
        KolomAngka(controller: _ekor, label: 'Ayam mati (ekor, boleh kosong)', wajib: false),
        KolomTeks(controller: _catatan, label: 'Catatan (boleh kosong)'),
      ],
    );
  }
}
