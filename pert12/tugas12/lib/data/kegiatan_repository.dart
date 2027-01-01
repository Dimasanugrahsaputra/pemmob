import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/kegiatan.dart';
import '../models/kategori.dart';
import '../services/kategori_api.dart';
import '../models/laporan_harian.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import '../utils/format.dart';
import 'db_helper.dart';

/// Naik setelah operasi tulis berhasil.
final versiData = ValueNotifier<int>(0);

abstract class KegiatanRepository {
  Future<List<Kategori>> daftarKategori();
  Future<List<Kegiatan>> pada(String tanggal, {String q = '', Tipe? tipe});
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  );

  Future<void> tambah(Kegiatan k);
  Future<void> ubah(Kegiatan k);
  Future<void> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);
}

KegiatanRepository repo = modeData == 'lokal'
    ? SqliteKegiatanRepository()
    : ApiKegiatanRepository();

class ApiKegiatanRepository implements KegiatanRepository {
  final KegiatanApi _kegiatan;
  final KategoriApi _kategori;
  final LaporanApi _laporan;

  ApiKegiatanRepository({
    KegiatanApi? kegiatan,
    LaporanApi? laporan,
    KategoriApi? kategori,
  }) : _kegiatan = kegiatan ?? KegiatanApi(),
       _laporan = laporan ?? LaporanApi(),
       _kategori = kategori ?? KategoriApi();

  @override
  Future<List<Kategori>> daftarKategori() => _kategori.daftar();

  @override
  Future<List<Kegiatan>> pada(String tanggal, {String q = '', Tipe? tipe}) =>
      _kegiatan.daftar(tanggal: tanggal, q: q, tipe: tipe);

  @override
  Future<Ringkasan> ringkasan(String tanggal) async =>
      (await _laporan.harian(tanggal)).ringkasan;

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _laporan.harian(tanggal);

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async {
    final hasil = await _laporan.rentang(
      formatTanggalDatabase(mulai),
      formatTanggalDatabase(sampai),
    );
    return hasil
        .map((e) => MapEntry(DateTime.parse(e.tanggal), e.ringkasan))
        .toList();
  }

  @override
  Future<void> tambah(Kegiatan k) async {
    await _kegiatan.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await _kegiatan.ubah(k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await _kegiatan.setSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await _kegiatan.hapus(id);
    versiData.value++;
  }
}

class SqliteKegiatanRepository implements KegiatanRepository {
  @override
  Future<List<Kategori>> daftarKategori() async => kategoriBawaan;
  @override
  Future<List<Kegiatan>> pada(
    String tanggal, {
    String q = '',
    Tipe? tipe,
  }) async {
    final data = await DbHelper.cariPada(tanggal, tipe: tipe);
    final teks = q.trim().toLowerCase();
    if (teks.isEmpty) return data;
    return data.where((k) => k.judul.toLowerCase().contains(teks)).toList();
  }

  @override
  Future<Ringkasan> ringkasan(String tanggal) => DbHelper.ringkasan(tanggal);

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) async {
    final ringkasan = await DbHelper.ringkasan(tanggal);
    final kategori = await DbHelper.pengeluaranPerKategori(tanggal);
    return LaporanHarian(
      tanggal: tanggal,
      ringkasan: ringkasan,
      perKategori: [
        for (final e in kategori.entries) KategoriTotal(e.key, e.value),
      ],
    );
  }

  @override
  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async {
    final hasil = <MapEntry<DateTime, Ringkasan>>[];
    final akhir = DateTime(sampai.year, sampai.month, sampai.day);
    for (
      var d = DateTime(mulai.year, mulai.month, mulai.day);
      !d.isAfter(akhir);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      hasil.add(MapEntry(d, await ringkasan(formatTanggalDatabase(d))));
    }
    return hasil;
  }

  @override
  Future<void> tambah(Kegiatan k) async {
    await DbHelper.tambah(k);
    versiData.value++;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    await DbHelper.ubah(k);
    versiData.value++;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await DbHelper.ubahSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await DbHelper.hapus(id);
    versiData.value++;
  }
}
