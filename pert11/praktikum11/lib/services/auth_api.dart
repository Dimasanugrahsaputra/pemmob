import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart' show apiUrl, batasWaktu;
import '../models/pengguna.dart';
import '../state/sesi.dart';
import 'api_exception.dart';

class AuthApi {
  final http.Client _client;

  AuthApi({http.Client? client}) : _client = client ?? http.Client();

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
}
