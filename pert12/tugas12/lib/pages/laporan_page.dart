import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../models/laporan_harian.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanData {
  const _LaporanData(this.harian, this.rentang);

  final LaporanHarian harian;
  final List<MapEntry<DateTime, Ringkasan>> rentang;
}

class _LaporanPageState extends State<LaporanPage> {
  DateTime _tanggal = DateTime.now();
  late Future<_LaporanData> _future;

  // Latihan Mandiri 3: jalankan aplikasi dua kali
  // dengan LAPORAN_PARALEL=false dan true.
  static const _paralel = bool.fromEnvironment(
    'LAPORAN_PARALEL',
    defaultValue: true,
  );

  @override
  void initState() {
    super.initState();
    _future = _ambil();
    versiData.addListener(_muat);
  }

  Future<_LaporanData> _ambil() async {
    final basis = _tanggal;
    final tanggal = formatTanggalDatabase(basis);
    final awal = DateTime(basis.year, basis.month, basis.day - 6);
    final stopwatch = Stopwatch()..start();

    try {
      final LaporanHarian harian;
      final List<MapEntry<DateTime, Ringkasan>> rentang;

      if (_paralel) {
        final hasil = await Future.wait<Object>([
          repo.laporanHarian(tanggal),
          repo.rentang(awal, basis),
        ]);
        harian = hasil[0] as LaporanHarian;
        rentang = hasil[1] as List<MapEntry<DateTime, Ringkasan>>;
      } else {
        harian = await repo.laporanHarian(tanggal);
        rentang = await repo.rentang(awal, basis);
      }

      final terbaru = List<MapEntry<DateTime, Ringkasan>>.of(rentang)
        ..sort((a, b) => b.key.compareTo(a.key));

      stopwatch.stop();
      debugPrint(
        'STOPWATCH_LAPORAN | ${_paralel ? "PARALEL" : "SEQUENTIAL"} '
        '| ${stopwatch.elapsedMilliseconds} ms',
      );

      return _LaporanData(harian, terbaru);
    } finally {
      stopwatch.stop();
    }
  }

  void _muat() {
    if (mounted) setState(() => _future = _ambil());
  }

  Future<void> _tarikSegarkan() async {
    _muat();
    try {
      await _future;
    } catch (_) {
      // FutureBuilder menampilkan galat.
    }
  }

  @override
  void dispose() {
    versiData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted || tanggal == null) return;

    setState(() {
      _tanggal = tanggal;
      _future = _ambil();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          IconButton(
            onPressed: _muat,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _tarikSegarkan,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton.icon(
              onPressed: _pilihTanggal,
              icon: const Icon(Icons.calendar_month),
              label: Text('Tanggal: ${formatTanggalPanjang(_tanggal)}'),
            ),
            const SizedBox(height: 16),
            FutureBuilder<_LaporanData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return GalatView(galat: snapshot.error!, onCobaLagi: _muat);
                }
                if (!snapshot.hasData) {
                  return const Text('Belum ada laporan.');
                }

                final data = snapshot.data!;
                final ringkasan = data.harian.ringkasan;
                final kategori = data.harian.perKategori;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jumlah kegiatan: ${ringkasan.jumlahKegiatan}'),
                    Text('Selesai: ${ringkasan.selesai}'),
                    const SizedBox(height: 8),
                    Text('Pemasukan: ${formatRupiah(ringkasan.pemasukan)}'),
                    Text('Pengeluaran: ${formatRupiah(ringkasan.pengeluaran)}'),
                    Text(
                      'Tabungan: ${formatRupiah(ringkasan.tabungan)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Pengeluaran per kategori',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (kategori.isEmpty) const Text('Belum ada pengeluaran.'),
                    for (final e in kategori)
                      ListTile(
                        title: Text(e.kategori),
                        trailing: Text(formatRupiah(e.total)),
                      ),
                    const SizedBox(height: 18),
                    Text(
                      '7 hari terakhir',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final e in data.rentang)
                      ListTile(
                        title: Text(formatTanggalPanjang(e.key)),
                        subtitle: Text(
                          'Pemasukan: ${formatRupiah(e.value.pemasukan)}\n'
                          'Pengeluaran: ${formatRupiah(e.value.pengeluaran)}',
                        ),
                        trailing: Text(formatRupiah(e.value.tabungan)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
