import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart' show batasWaktu;
import '../state/sesi.dart';

class ApiClient extends http.BaseClient {
  final http.Client _inner;

  ApiClient([http.Client? inner]) : _inner = inner ?? http.Client();

  // Satu proses refresh digunakan bersama oleh
  // seluruh instance ApiClient.
  static Future<bool>? _refreshBerjalan;

  static int? _versiRefresh;
  static int _nomorRefresh = 0;

  // Endpoint publik tidak boleh memicu refresh.
  bool _endpointPublik(Uri uri) {
    return uri.path == '/auth/login' ||
        uri.path == '/auth/register' ||
        uri.path == '/auth/refresh';
  }

  // Salin request sebelum dikirim.
  // Request HTTP yang sudah dikirim tidak dapat
  // digunakan kembali secara langsung.
  http.Request _salinRequest(http.Request request) {
    return http.Request(request.method, request.url)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection
      ..headers.addAll(request.headers)
      ..bodyBytes = request.bodyBytes;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final tokenAwal = accessToken;
    final versi = versiSesi;

    // Login, register, dan refresh tidak
    // menggunakan mekanisme auto-refresh.
    if (_endpointPublik(request.url) || tokenAwal == null) {
      return _inner.send(request);
    }

    final nomorAwal = _nomorRefresh;

    final refreshSaatKirim = _versiRefresh == versi ? _refreshBerjalan : null;

    request.headers['Authorization'] = 'Bearer $tokenAwal';

    // Menyiapkan salinan untuk retry.
    final ulang = request is http.Request ? _salinRequest(request) : null;

    final respons = await _inner.send(request);

    // Hanya HTTP 401 yang memicu refresh.
    if (respons.statusCode != 401 || ulang == null || versi != versiSesi) {
      return respons;
    }

    // Apabila token belum diperbarui oleh request
    // lain, jalankan atau tunggu refresh bersama.
    if (accessToken == tokenAwal) {
      final berhasil = await _refreshSekali(
        versi,
        request.url,
        nomorAwal,
        refreshSaatKirim,
      );

      if (!berhasil) {
        return respons;
      }
    }

    final tokenBaru = accessToken;

    if (tokenBaru == null || versi != versiSesi) {
      return respons;
    }

    // Buang respons lama sebelum retry.
    await respons.stream.drain<void>();

    ulang.headers['Authorization'] = 'Bearer $tokenBaru';

    // Retry hanya satu kali.
    // Gunakan _inner agar tidak terjadi
    // refresh berulang secara rekursif.
    return _inner.send(ulang);
  }

  Future<bool> _refreshSekali(
    int versi,
    Uri url,
    int nomorAwal,
    Future<bool>? refreshSaatKirim,
  ) {
    final sedangBerjalan = _refreshBerjalan;

    // Jika sudah ada proses refresh,
    // gunakan Future yang sama.
    if (sedangBerjalan != null && _versiRefresh == versi) {
      return sedangBerjalan;
    }

    // Request yang dikirim saat refresh berjalan
    // menggunakan hasil refresh tersebut.
    if (refreshSaatKirim != null) {
      return refreshSaatKirim;
    }

    // Jangan memulai refresh tambahan untuk
    // request lama yang gagal secara bersamaan.
    if (nomorAwal != _nomorRefresh) {
      return Future<bool>.value(false);
    }

    _nomorRefresh++;
    _versiRefresh = versi;

    late final Future<bool> proses;

    proses = _refresh(versi, url).whenComplete(() {
      if (identical(_refreshBerjalan, proses)) {
        _refreshBerjalan = null;
        _versiRefresh = null;
      }
    });

    _refreshBerjalan = proses;

    return proses;
  }

  Future<bool> _refresh(int versi, Uri url) async {
    if (versi != versiSesi) {
      return false;
    }

    final token = refreshToken;

    if (token == null || token.isEmpty) {
      await hapusSesi(versi: versi);
      return false;
    }

    http.Response res;

    try {
      res = await _inner
          .post(
            url.resolve('/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': token}),
          )
          .timeout(batasWaktu);
    } on Exception {
      // Server tidak dapat dihubungi.
      // Jangan menghapus sesi pengguna.
      return false;
    }

    if (versi != versiSesi) {
      return false;
    }

    // Refresh ditolak oleh backend.
    if (res.statusCode == 400 ||
        res.statusCode == 401 ||
        res.statusCode == 403 ||
        res.statusCode == 422) {
      await hapusSesi(versi: versi);
      return false;
    }

    // Server error tidak menyebabkan logout.
    if (res.statusCode != 200) {
      return false;
    }

    String accessBaru;
    String refreshBaru;

    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      accessBaru = data['access_token'] as String;
      refreshBaru = data['refresh_token'] as String;

      if (accessBaru.isEmpty || refreshBaru.isEmpty) {
        return false;
      }
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    }

    await simpanTokenBaru(accessBaru, refreshBaru, versi: versi);

    return versi == versiSesi;
  }

  @override
  void close() {
    _inner.close();
  }
}
