class Kategori {
  const Kategori(this.id, this.nama);
  final int id;
  final String nama;
  factory Kategori.fromJson(Map<String, dynamic> json) =>
      Kategori(json['id'] as int, json['nama'] as String);
}

const kategoriBawaan = [
  Kategori(1, 'Makan'),
  Kategori(2, 'Transport'),
  Kategori(3, 'Belajar'),
  Kategori(4, 'Hiburan'),
  Kategori(5, 'Lainnya'),
];

int? idKategoriBawaan(String nama) {
  for (final k in kategoriBawaan) {
    if (k.nama == nama) return k.id;
  }
  return null;
}
