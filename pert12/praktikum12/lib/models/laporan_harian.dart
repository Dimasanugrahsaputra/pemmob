import 'kegiatan.dart';

class KategoriTotal {
  final String kategori;
  final int total;
  const KategoriTotal(this.kategori, this.total);
  factory KategoriTotal.fromJson(Map<String, dynamic> j) =>
      KategoriTotal(j['kategori'] as String, j['total'] as int);
}

class LaporanHarian {
  final String tanggal;
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;
  const LaporanHarian({
    required this.tanggal,
    required this.ringkasan,
    required this.perKategori,
  });
  factory LaporanHarian.fromJson(Map<String, dynamic> j) => LaporanHarian(
    tanggal: j['tanggal'] as String,
    ringkasan: Ringkasan.fromJson(j),
    perKategori: (j['per_kategori'] as List<dynamic>? ?? [])
        .map((e) => KategoriTotal.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
