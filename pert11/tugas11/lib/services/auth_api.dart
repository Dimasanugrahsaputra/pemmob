import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart' show apiUrl, batasWaktu;
import '../models/pengguna.dart';
import '../state/sesi.dart';
import 'api_exception.dart';
import 'api_client.dart';

class AuthApi {
  final http.Client? _clientUji;
  late final http.Client _client = _clientUji ?? http.Client();

  AuthApi({http.Client? client}) : _clientUji = client;

  Uri _uri(String path) {
    return Uri.parse('${apiUrl.value}$path');
  }

  // Registrasi pengguna.
  Future<Pengguna> daftar(String nama, String email, String password) async {
    final res = await _client
        .post(
          _uri('/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'nama': nama,
            'email': email,
            'password': password,
          }),
        )
        .timeout(batasWaktu);

    if (res.statusCode != 201) {
      throw ApiException.dariRespons(res);
    }

    return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // Login menghasilkan access dan refresh token.
  Future<Pengguna> masuk(String email, String password) async {
    final res = await _client
        .post(
          _uri('/auth/login'),
          body: {'username': email, 'password': password},
        )
        .timeout(batasWaktu);

    if (res.statusCode != 200) {
      throw ApiException.dariRespons(res);
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;

    final access = data['access_token'] as String;
    final refresh = data['refresh_token'] as String;

    final p = await profil(access);

    await simpanSesi(access, p, refresh: refresh);

    return p;
  }

  // Mengambil profil dengan access token.
  Future<Pengguna> profil(String token) async {
    final res = await _client
        .get(_uri('/users/me'), headers: {'Authorization': 'Bearer $token'})
        .timeout(batasWaktu);

    if (res.statusCode != 200) {
      throw ApiException.dariRespons(res);
    }

    return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // Tugas A: simpan target dengan ApiClient agar refresh token tetap bekerja.
  Future<Pengguna> ubahTarget(int target) async {
    if (target < 0 || target > 10000000) {
      throw RangeError.range(target, 0, 10000000);
    }
    final versi = versiSesi;
    final akun = pengguna.value;
    final token = accessToken;
    if (akun == null || token == null) {
      throw StateError('Sesi belum tersedia');
    }
    final client = _clientUji ?? ApiClient();
    try {
      final res = await client
          .patch(
            _uri('/users/me'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'target_harian': target}),
          )
          .timeout(batasWaktu);
      if (res.statusCode != 200) throw ApiException.dariRespons(res);
      final p = Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      if (p.id != akun.id || !await simpanProfilBaru(p, versi: versi)) {
        throw StateError('Sesi telah berubah');
      }
      return p;
    } finally {
      if (_clientUji == null) client.close();
    }
  }
}
