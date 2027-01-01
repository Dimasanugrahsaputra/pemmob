import 'dart:async';

import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../models/pengguna.dart';
import '../state/pengaturan.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/kegiatan_tile.dart';
import '../widgets/ringkasan_card.dart';
import 'form_kegiatan_page.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.pengaturan});

  final Pengaturan pengaturan;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _DataHari {
  const _DataHari(this.kegiatan, this.ringkasan);

  final List<Kegiatan> kegiatan;
  final Ringkasan ringkasan;
}

class _BerandaPageState extends State<BerandaPage> {
  final TextEditingController _pencarian = TextEditingController();

  final Set<int> _idSedangDiproses = <int>{};

  Timer? _debounce;
  Tipe? _filter;
  _DataHari? _data;
  Object? _galat;

  bool _sedangMemuat = true;

  int _nomorPermintaan = 0;

  @override
  void initState() {
    super.initState();

    versiData.addListener(_muat);

    unawaited(_muatData(++_nomorPermintaan));
  }

  // Latihan Mandiri 4 - Inisial nama pengguna.
  String _inisialNama(String nama) {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((kata) => kata.isNotEmpty)
        .toList();

    if (bagian.isEmpty) {
      return '?';
    }

    return bagian
        .take(2)
        .map((kata) => String.fromCharCode(kata.runes.first))
        .join()
        .toUpperCase();
  }

  Future<_DataHari> _ambil() async {
    final tanggal = formatTanggalDatabase(DateTime.now());

    final hasil = await Future.wait<Object>([
      repo.pada(tanggal, q: _pencarian.text, tipe: _filter),
      repo.ringkasan(tanggal),
    ]);

    return _DataHari(hasil[0] as List<Kegiatan>, hasil[1] as Ringkasan);
  }

  Future<void> _muatData(int nomorPermintaan) async {
    try {
      final hasil = await _ambil();

      if (!mounted || nomorPermintaan != _nomorPermintaan) {
        return;
      }

      setState(() {
        _data = hasil;
        _galat = null;
        _sedangMemuat = false;
      });
    } catch (error) {
      if (!mounted || nomorPermintaan != _nomorPermintaan) {
        return;
      }

      setState(() {
        _galat = error;
        _sedangMemuat = false;
      });
    }
  }

  void _muat() {
    unawaited(_tarikSegarkan());
  }

  Future<void> _tarikSegarkan() async {
    if (!mounted || _idSedangDiproses.isNotEmpty) return;

    final nomorPermintaan = ++_nomorPermintaan;

    setState(() {
      _sedangMemuat = true;
      _galat = null;
    });

    await _muatData(nomorPermintaan);
  }

  void _cari(String _) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 350), _muat);
  }

  // Latihan Mandiri 2: perubahan tampilan segera dan rollback
  // apabila PATCH gagal. Hanya item yang bersangkutan diubah.
  void _tampilkanStatus(int id, bool selesai) {
    final data = _data;
    if (data == null) return;

    final indeks = data.kegiatan.indexWhere((k) => k.id == id);
    if (indeks < 0 || data.kegiatan[indeks].selesai == selesai) return;

    final daftar = List<Kegiatan>.of(data.kegiatan);
    daftar[indeks] = daftar[indeks].copyWith(selesai: selesai);

    final r = data.ringkasan;
    final jumlah = (r.selesai + (selesai ? 1 : -1))
        .clamp(0, r.jumlahKegiatan)
        .toInt();

    _data = _DataHari(
      daftar,
      Ringkasan(
        jumlahKegiatan: r.jumlahKegiatan,
        selesai: jumlah,
        pemasukan: r.pemasukan,
        pengeluaran: r.pengeluaran,
      ),
    );
  }

  Future<void> _ubahSelesai(Kegiatan kegiatan, bool selesai) async {
    final id = kegiatan.id;
    if (id == null ||
        _data == null ||
        kegiatan.selesai == selesai ||
        _idSedangDiproses.contains(id)) {
      return;
    }

    // Abaikan hasil pemuatan lama selama perubahan belum selesai.
    _nomorPermintaan++;
    final statusLama = kegiatan.selesai;

    setState(() {
      _idSedangDiproses.add(id);
      _sedangMemuat = false;
      _galat = null;
      _tampilkanStatus(id, selesai);
    });

    try {
      await repo.setSelesai(kegiatan, selesai);
    } catch (error) {
      if (!mounted) return;

      // Rollback langsung, bahkan jika server masih offline.
      setState(() => _tampilkanStatus(id, statusLama));
      tampilkanGalat(context, error);
    } finally {
      if (mounted) {
        setState(() => _idSedangDiproses.remove(id));

        // Sinkronkan kembali setelah semua PATCH selesai.
        if (_idSedangDiproses.isEmpty) _muat();
      }
    }
  }

  Future<void> _form([Kegiatan? kegiatan]) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FormKegiatanPage(kegiatan: kegiatan)),
    );
  }

  Future<void> _hapus(Kegiatan kegiatan) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kegiatan?'),

        content: Text('"${kegiatan.judul}" akan dihapus.'),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (setuju == true && kegiatan.id != null) {
      try {
        await repo.hapus(kegiatan.id!);
      } catch (error) {
        if (!mounted) return;

        tampilkanGalat(context, error);
      }
    }
  }

  @override
  void dispose() {
    versiData.removeListener(_muat);

    _debounce?.cancel();
    _pencarian.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TabungKu \u2014 Hari Ini'),

        actions: [
          IconButton(
            onPressed: _muat,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),

          // Latihan Mandiri 4
          // Menampilkan inisial pengguna.
          ValueListenableBuilder<Pengguna?>(
            valueListenable: pengguna,

            builder: (context, akun, _) {
              if (akun == null) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: const EdgeInsets.only(right: 16),

                child: Tooltip(
                  message: akun.nama,

                  child: CircleAvatar(child: Text(_inisialNama(akun.nama))),
                ),
              );
            },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add),
        label: const Text('Kegiatan'),
      ),

      body: RefreshIndicator(
        onRefresh: _tarikSegarkan,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),

          children: [
            Text(formatTanggalPanjang(DateTime.now())),

            const SizedBox(height: 14),

            TextField(
              controller: _pencarian,
              onChanged: _cari,

              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: 'Cari judul kegiatan',

                border: const OutlineInputBorder(),

                suffixIcon: IconButton(
                  tooltip: 'Hapus pencarian',

                  onPressed: () {
                    _debounce?.cancel();
                    _pencarian.clear();
                    _muat();
                  },

                  icon: const Icon(Icons.close),
                ),
              ),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<Tipe?>(
              initialValue: _filter,

              decoration: const InputDecoration(
                labelText: 'Filter jenis',
                border: OutlineInputBorder(),
              ),

              items: const [
                DropdownMenuItem<Tipe?>(
                  value: null,
                  child: Text('Semua jenis'),
                ),

                DropdownMenuItem<Tipe?>(
                  value: Tipe.tanpa,
                  child: Text('Tanpa uang'),
                ),

                DropdownMenuItem<Tipe?>(
                  value: Tipe.pemasukan,
                  child: Text('Pemasukan'),
                ),

                DropdownMenuItem<Tipe?>(
                  value: Tipe.pengeluaran,
                  child: Text('Pengeluaran'),
                ),
              ],

              onChanged: (tipe) {
                setState(() => _filter = tipe);
                _muat();
              },
            ),

            const SizedBox(height: 12),

            if (_sedangMemuat && data != null)
              const LinearProgressIndicator(minHeight: 3),

            if (data == null && _sedangMemuat)
              const Center(child: CircularProgressIndicator()),

            if (data == null && _galat != null)
              GalatView(galat: _galat!, onCobaLagi: _muat),

            if (data != null) ...[
              if (_galat != null) GalatView(galat: _galat!, onCobaLagi: _muat),

              RingkasanCard(
                ringkasan: data.ringkasan,
                target: widget.pengaturan.target,
              ),

              const SizedBox(height: 16),

              Text(
                'Daftar Kegiatan (${data.kegiatan.length})',

                style: Theme.of(context).textTheme.titleLarge,
              ),

              if (data.kegiatan.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),

                  child: Center(child: Text('Belum ada kegiatan yang cocok.')),
                ),

              for (final kegiatan in data.kegiatan)
                KegiatanTile(
                  key: ValueKey(kegiatan.id),
                  kegiatan: kegiatan,

                  onSelesai: (selesai) => _ubahSelesai(kegiatan, selesai),

                  onUbah: () => _form(kegiatan),

                  onHapus: () => _hapus(kegiatan),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
