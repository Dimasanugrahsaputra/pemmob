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

  // Mendaftarkan pengguna baru.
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

  // Login menggunakan form OAuth2.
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

    final token =
        (jsonDecode(res.body) as Map<String, dynamic>)['access_token']
            as String;

    final p = await profil(token);

    await simpanSesi(token, p);

    return p;
  }

  // Mengambil profil pengguna.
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
