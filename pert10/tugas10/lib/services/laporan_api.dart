import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart' show apiUrl, batasWaktu;
import '../models/laporan_harian.dart';
import 'api_client.dart';
import 'api_exception.dart';

class LaporanApi {
  final http.Client _client;

  LaporanApi({http.Client? client}) : _client = client ?? ApiClient();

  Future<dynamic> _get(String path, Map<String, String> query) async {
    final uri = Uri.parse('${apiUrl.value}$path')
        .replace(queryParameters: query);

    final res = await _client.get(uri).timeout(batasWaktu);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }

    return jsonDecode(res.body);
  }

  Future<LaporanHarian> harian(String tanggal) async {
    final data = await _get('/laporan/harian', {'tanggal': tanggal});

    return LaporanHarian.fromJson(data as Map<String, dynamic>);
  }

  Future<List<LaporanHarian>> rentang(String mulai, String sampai) async {
    final data = await _get('/laporan/rentang', {
      'mulai': mulai,
      'sampai': sampai,
    }) as List<dynamic>;

    return data
        .map((e) => LaporanHarian.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
