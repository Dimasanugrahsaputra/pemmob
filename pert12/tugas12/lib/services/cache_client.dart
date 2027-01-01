import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart' show batasWaktu;
import '../data/cache_store.dart';
import '../state/sesi.dart';
import 'api_client.dart';

// Network first: hanya GET 200 yang disimpan. Galat HTTP tidak memakai cache.
class CacheClient extends http.BaseClient {
  final http.Client _inner;
  final Duration timeout;
  CacheClient({http.Client? inner, this.timeout = batasWaktu})
    : _inner = inner ?? ApiClient();

  static String kunci(int id, Uri url) => '$id|$url';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method.toUpperCase() != 'GET') return _inner.send(request);
    final id = pengguna.value?.id;
    final versi = versiSesi;
    final store = cacheStore;
    bool sesiSama() => versiSesi == versi && pengguna.value?.id == id;
    final key = id == null ? null : kunci(id, request.url);
    http.Response response;
    try {
      // Timeout mencakup pembacaan seluruh body, bukan hanya header.
      response = await _inner
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on Exception catch (e) {
      if (e is! http.ClientException &&
          e is! TimeoutException &&
          e is! SocketException) {
        rethrow;
      }
      if (key == null || !sesiSama()) rethrow;
      final cached = await antreCache(() async {
        if (!sesiSama()) return null;
        return store.baca(key);
      });
      if (cached == null || !sesiSama()) rethrow;
      statusOffline.value = cached.waktu;
      final bytes = base64Decode(cached.isi);
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        contentLength: bytes.length,
        request: request,
      );
    }
    if (response.statusCode == 200 && key != null) {
      if (!sesiSama()) throw StateError('Sesi telah berubah');
      try {
        await antreCache(() async {
          if (!sesiSama()) return;
          await store.simpan(
            key,
            CacheEntry(base64Encode(response.bodyBytes), DateTime.now()),
          );
        });
      } catch (e) {
        // Data online tetap bisa digunakan jika penyimpanan lokal gagal.
        debugPrint('Cache gagal disimpan: $e');
      }
      if (!sesiSama()) throw StateError('Sesi telah berubah');
      statusOffline.value = null;
    }
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      contentLength: response.bodyBytes.length,
      request: request,
      reasonPhrase: response.reasonPhrase,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
    );
  }

  @override
  void close() => _inner.close();
}
