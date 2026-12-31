class Pengguna {
  final int id;
  final String nama;
  final String email;
  final int targetHarian;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.targetHarian,
  });

  factory Pengguna.fromJson(Map<String, dynamic> json) {
    return Pengguna(
      id: json['id'] as int,
      nama: json['nama'] as String,
      email: json['email'] as String,
      targetHarian: json['target_harian'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'email': email,
      'target_harian': targetHarian,
    };
  }
}
