import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kategori.dart';
import 'api_exception.dart';
import 'cache_client.dart';

class KategoriApi {
  KategoriApi({http.Client? client}) : _client = client ?? CacheClient();
  final http.Client _client;
  Future<List<Kategori>> daftar() async {
    final res = await _client.get(Uri.parse('${apiUrl.value}/kategori'));
    if (res.statusCode != 200) throw ApiException.dariRespons(res);
    return (jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>)
        .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
