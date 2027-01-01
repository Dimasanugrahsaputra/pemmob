import 'package:flutter/material.dart';

import '../data/kegiatan_repository.dart';
import '../widgets/galat_view.dart';
import '../models/kegiatan.dart';
import '../models/kategori.dart';
import '../utils/format.dart';

class FormKegiatanPage extends StatefulWidget {
  const FormKegiatanPage({super.key, this.kegiatan});

  final Kegiatan? kegiatan;

  @override
  State<FormKegiatanPage> createState() => _FormKegiatanPageState();
}

class _FormKegiatanPageState extends State<FormKegiatanPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _nominal;
  late DateTime _tanggal;
  late Tipe _tipe;
  late bool _selesai;
  Kategori? _kategori;
  late Future<List<Kategori>> _daftarKategori;
  String? _galatKategori;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    final kegiatan = widget.kegiatan;
    _judul = TextEditingController(text: kegiatan?.judul ?? '');
    _nominal = TextEditingController(text: '${kegiatan?.nominal ?? 0}');
    _tanggal = kegiatan == null
        ? DateTime.now()
        : DateTime.parse(kegiatan.tanggal);
    _tipe = kegiatan?.tipe ?? Tipe.tanpa;
    _selesai = kegiatan?.selesai ?? false;
    final id = kegiatan?.kategoriId;
    if (id != null && kegiatan != null) {
      _kategori = Kategori(id, kegiatan.kategori);
    }
    _daftarKategori = _tipe == Tipe.pengeluaran
        ? repo.daftarKategori()
        : Future.value(<Kategori>[]);
  }

  void _muatKategori() {
    setState(() => _daftarKategori = repo.daftarKategori());
  }

  @override
  void dispose() {
    _judul.dispose();
    _nominal.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (mounted && tanggal != null) setState(() => _tanggal = tanggal);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate() || _menyimpan) return;
    if (_tipe == Tipe.pengeluaran && _kategori == null) {
      setState(() => _galatKategori = 'Pilih kategori pengeluaran');
      return;
    }
    final nominal = _tipe == Tipe.tanpa ? 0 : int.parse(_nominal.text.trim());
    final kegiatan = Kegiatan(
      id: widget.kegiatan?.id,
      judul: _judul.text.trim(),
      tanggal: formatTanggalDatabase(_tanggal),
      tipe: _tipe,
      selesai: _selesai,
      nominal: nominal,
      kategori: _tipe == Tipe.pengeluaran ? _kategori!.nama : '-',
      kategoriId: _tipe == Tipe.pengeluaran ? _kategori!.id : null,
    );
    setState(() => _menyimpan = true);
    try {
      if (kegiatan.id == null) {
        await repo.tambah(kegiatan);
      } else {
        await repo.ubah(kegiatan);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      tampilkanGalat(context, error);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.kegiatan == null ? 'Tambah Kegiatan' : 'Ubah Kegiatan',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judul,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Judul kegiatan',
                border: OutlineInputBorder(),
              ),
              validator: (teks) =>
                  (teks ?? '').trim().isEmpty ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pilihTanggal,
              icon: const Icon(Icons.calendar_today),
              label: Text('Tanggal: ${formatTanggalPanjang(_tanggal)}'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Tipe>(
              initialValue: _tipe,
              decoration: const InputDecoration(
                labelText: 'Jenis kegiatan',
                border: OutlineInputBorder(),
              ),
              items: Tipe.values
                  .map(
                    (tipe) =>
                        DropdownMenuItem(value: tipe, child: Text(tipe.name)),
                  )
                  .toList(),
              onChanged: (nilai) {
                if (nilai != null) {
                  setState(() {
                    if (_tipe != Tipe.pengeluaran &&
                        nilai == Tipe.pengeluaran) {
                      _daftarKategori = repo.daftarKategori();
                    }
                    _tipe = nilai;
                  });
                }
              },
            ),
            if (_tipe != Tipe.tanpa) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _nominal,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  border: OutlineInputBorder(),
                ),
                validator: (teks) {
                  final angka = int.tryParse((teks ?? '').trim());
                  return angka == null || angka <= 0
                      ? 'Nominal wajib lebih dari 0'
                      : null;
                },
              ),
            ],
            if (_tipe == Tipe.pengeluaran) ...[
              const SizedBox(height: 12),
              const Text('Kategori'),
              FutureBuilder<List<Kategori>>(
                future: _daftarKategori,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return TextButton.icon(
                      onPressed: _muatKategori,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Gagal memuat kategori. Coba lagi'),
                    );
                  }
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  final daftar = [...snapshot.data!];
                  final lama = widget.kegiatan;
                  final idLama = lama?.kategoriId;
                  if (idLama != null &&
                      lama != null &&
                      !daftar.any((c) => c.id == idLama)) {
                    daftar.add(Kategori(idLama, lama.kategori));
                  }
                  return Wrap(
                    spacing: 8,
                    children: [
                      for (final c in daftar)
                        ChoiceChip(
                          label: Text(c.nama),
                          selected: _kategori?.id == c.id,
                          onSelected: (_) => setState(() {
                            _kategori = c;
                            _galatKategori = null;
                          }),
                        ),
                    ],
                  );
                },
              ),
              if (_galatKategori != null)
                Text(
                  _galatKategori!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
            SwitchListTile(
              title: const Text('Sudah selesai'),
              value: _selesai,
              onChanged: (nilai) => setState(() => _selesai = nilai),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Kegiatan'),
            ),
          ],
        ),
      ),
    );
  }
}
