import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart' show apiUrl, batasWaktu;
import '../models/kegiatan.dart';
import 'api_client.dart';
import 'api_exception.dart';

class KegiatanApi {
  final http.Client _client;

  KegiatanApi({http.Client? client}) : _client = client ?? ApiClient();

  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${apiUrl.value}$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  // Latihan Mandiri 4: pencarian judul melalui parameter q.
  Future<List<Kegiatan>> daftar({
    String? tanggal,
    String? q,
    Tipe? tipe,
  }) async {
    final pencarian = q?.trim() ?? '';
    final res = _cek(
      await _client
          .get(
            _uri('/kegiatan', {
              'tanggal': ?tanggal,
              if (pencarian.isNotEmpty) 'q': pencarian,
              if (tipe != null) 'tipe': tipe.name,
            }),
          )
          .timeout(batasWaktu),
    );

    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => Kegiatan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Kegiatan> tambah(Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .post(
            _uri('/kegiatan'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> ubah(Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .put(
            _uri('/kegiatan/${kegiatan.id}'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> setSelesai(int id, bool selesai) async {
    final res = _cek(
      await _client
          .patch(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode({'selesai': selesai}),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> hapus(int id) async {
    _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
  }
}
