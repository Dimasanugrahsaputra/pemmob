import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<String?> baca(String kunci);

  Future<void> tulis(String kunci, String nilai);

  Future<void> hapusSemua();
}

/// Penyimpanan token secara aman.
class SecureTokenStorage implements TokenStorage {
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> baca(String kunci) {
    return _storage.read(key: kunci);
  }

  @override
  Future<void> tulis(String kunci, String nilai) {
    return _storage.write(key: kunci, value: nilai);
  }

  @override
  Future<void> hapusSemua() {
    return _storage.deleteAll();
  }
}

/// Penyimpanan berbasis Map untuk unit test.
class MemoryTokenStorage implements TokenStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> baca(String kunci) async {
    return _data[kunci];
  }

  @override
  Future<void> tulis(String kunci, String nilai) async {
    _data[kunci] = nilai;
  }

  @override
  Future<void> hapusSemua() async {
    _data.clear();
  }
}
