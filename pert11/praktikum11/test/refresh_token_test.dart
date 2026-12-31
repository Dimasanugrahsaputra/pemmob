import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:praktikum11/models/pengguna.dart';
import 'package:praktikum11/services/api_client.dart';
import 'package:praktikum11/services/api_exception.dart';
import 'package:praktikum11/services/auth_api.dart';
import 'package:praktikum11/services/token_storage.dart';
import 'package:praktikum11/state/sesi.dart';

const accessLama = 'access-token-lama';
const refreshLama = 'refresh-token-lama';

const accessBaru = 'access-token-baru';
const refreshBaru = 'refresh-token-baru';

const profilUji = Pengguna(
  id: 1,
  nama: 'Budi',
  email: 'budi@contoh.id',
  targetHarian: 20000,
);

final uriKegiatan = Uri.parse('http://localhost:8000/kegiatan');

http.Response pasanganTokenBaru() {
  return http.Response(
    jsonEncode({
      'access_token': accessBaru,
      'refresh_token': refreshBaru,
      'token_type': 'bearer',
    }),
    200,
    headers: {'Content-Type': 'application/json'},
  );
}

http.Response ditolak() {
  return http.Response('{"detail":"Token tidak valid"}', 401);
}

ApiClient buatClient(Future<http.Response> Function(http.Request) handler) {
  final client = ApiClient(MockClient(handler));

  addTearDown(client.close);

  return client;
}

Future<void> pastikanSesiLama() async {
  expect(accessToken, accessLama);
  expect(refreshToken, refreshLama);
  expect(pengguna.value?.id, profilUji.id);

  expect(await penyimpanToken.baca('access_token'), accessLama);

  expect(await penyimpanToken.baca('refresh_token'), refreshLama);

  expect(await penyimpanToken.baca('profil'), isNotNull);
}

void main() {
  setUp(() async {
    penyimpanToken = MemoryTokenStorage();

    await hapusSesi();

    await simpanSesi(accessLama, profilUji, refresh: refreshLama);
  });

  tearDown(() async {
    await hapusSesi();
  });

  // Pengujian 1
  test('Refresh berhasil, menyimpan token dan retry request', () async {
    int jumlahRefresh = 0;
    int jumlahRequest = 0;

    const bodyUji = '{"judul":"Makan siang"}';

    final client = buatClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        expect(request.method, 'POST');

        final data = jsonDecode(request.body) as Map<String, dynamic>;

        expect(data['refresh_token'], refreshLama);

        return pasanganTokenBaru();
      }

      jumlahRequest++;

      expect(request.method, 'POST');
      expect(request.url.path, '/kegiatan');
      expect(request.body, bodyUji);

      expect(request.headers['x-uji'], 'tetap');

      final token = request.headers['authorization'];

      if (token == 'Bearer $accessLama') {
        return ditolak();
      }

      expect(token, 'Bearer $accessBaru');

      return http.Response('{"id":1,"judul":"Makan siang"}', 201);
    });

    final res = await client.post(
      uriKegiatan,
      headers: {'Content-Type': 'application/json', 'X-Uji': 'tetap'},
      body: bodyUji,
    );

    expect(res.statusCode, 201);

    expect(jumlahRefresh, 1);
    expect(jumlahRequest, 2);

    expect(accessToken, accessBaru);
    expect(refreshToken, refreshBaru);
    expect(pengguna.value?.nama, 'Budi');

    expect(await penyimpanToken.baca('access_token'), accessBaru);

    expect(await penyimpanToken.baca('refresh_token'), refreshBaru);
  });

  // Pengujian 2
  test('Request hanya diulang satu kali setelah refresh', () async {
    int jumlahRefresh = 0;
    int jumlahRequest = 0;

    final client = buatClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        return pasanganTokenBaru();
      }

      jumlahRequest++;

      // Request pertama dan retry sama-sama 401.
      return ditolak();
    });

    final res = await client.get(uriKegiatan);

    expect(res.statusCode, 401);
    expect(jumlahRefresh, 1);
    expect(jumlahRequest, 2);

    expect(accessToken, accessBaru);
    expect(refreshToken, refreshBaru);
  });

  // Pengujian 3 dan 4
  for (final statusCode in [401, 403]) {
    test('Refresh ditolak $statusCode menyebabkan logout', () async {
      int jumlahRefresh = 0;
      int jumlahRequest = 0;

      final client = buatClient((request) async {
        if (request.url.path == '/auth/refresh') {
          jumlahRefresh++;

          return http.Response('{"detail":"Refresh ditolak"}', statusCode);
        }

        jumlahRequest++;

        return ditolak();
      });

      final res = await client.get(uriKegiatan);

      expect(res.statusCode, 401);
      expect(jumlahRefresh, 1);
      expect(jumlahRequest, 1);

      expect(accessToken, isNull);
      expect(refreshToken, isNull);
      expect(pengguna.value, isNull);

      expect(await penyimpanToken.baca('access_token'), isNull);

      expect(await penyimpanToken.baca('refresh_token'), isNull);

      expect(await penyimpanToken.baca('profil'), isNull);
    });
  }

  // Pengujian 5 dan 6
  for (final jenis in ['koneksi', 'timeout']) {
    test('Refresh gagal karena $jenis tidak menyebabkan logout', () async {
      int jumlahRefresh = 0;

      final client = buatClient((request) async {
        if (request.url.path == '/auth/refresh') {
          jumlahRefresh++;

          if (jenis == 'timeout') {
            throw TimeoutException('Server tidak merespons');
          }

          throw http.ClientException('Server tidak dapat dihubungi');
        }

        return ditolak();
      });

      final res = await client.get(uriKegiatan);

      expect(res.statusCode, 401);
      expect(jumlahRefresh, 1);

      await pastikanSesiLama();
    });
  }

  // Pengujian 7
  test('Server error 500 saat refresh tidak logout', () async {
    int jumlahRefresh = 0;

    final client = buatClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        return http.Response('{"detail":"Internal Server Error"}', 500);
      }

      return ditolak();
    });

    final res = await client.get(uriKegiatan);

    expect(res.statusCode, 401);
    expect(jumlahRefresh, 1);

    await pastikanSesiLama();
  });

  // Pengujian 8
  test('Tiga request bersamaan hanya satu refresh', () async {
    int jumlahRefresh = 0;
    int jumlahRequestLama = 0;
    int jumlahRequestBaru = 0;

    final semuaRequestLama = Completer<void>();
    final izinkanRefresh = Completer<void>();

    Future<http.Response> handler(http.Request request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        await izinkanRefresh.future;

        return pasanganTokenBaru();
      }

      final token = request.headers['authorization'];

      if (token == 'Bearer $accessLama') {
        jumlahRequestLama++;

        if (jumlahRequestLama == 3) {
          semuaRequestLama.complete();
        }

        return ditolak();
      }

      expect(token, 'Bearer $accessBaru');

      jumlahRequestBaru++;

      return http.Response('[]', 200);
    }

    // Tiga instance ApiClient berbeda.
    final clientA = buatClient(handler);
    final clientB = buatClient(handler);
    final clientC = buatClient(handler);

    final hasil = Future.wait([
      clientA.get(uriKegiatan),
      clientB.get(Uri.parse('http://localhost:8000/laporan/harian')),
      clientC.get(Uri.parse('http://localhost:8000/laporan/rentang')),
    ]);

    await semuaRequestLama.future;

    izinkanRefresh.complete();

    final respons = await hasil;

    expect(respons.map((r) => r.statusCode), everyElement(200));

    expect(jumlahRefresh, 1);
    expect(jumlahRequestLama, 3);
    expect(jumlahRequestBaru, 3);

    expect(accessToken, accessBaru);
    expect(refreshToken, refreshBaru);
  });

  // Pengujian 9
  test('Respons 401 terlambat tidak memicu refresh kedua', () async {
    int jumlahRefresh = 0;

    final requestLambatDimulai = Completer<void>();

    final lepaskanRequestLambat = Completer<void>();

    final client = buatClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        return pasanganTokenBaru();
      }

      final token = request.headers['authorization'];

      if (token == 'Bearer $accessLama') {
        if (request.url.queryParameters['uji'] == 'lambat') {
          requestLambatDimulai.complete();

          await lepaskanRequestLambat.future;
        }

        return ditolak();
      }

      expect(token, 'Bearer $accessBaru');

      return http.Response('[]', 200);
    });

    final lambat = client.get(
      uriKegiatan.replace(queryParameters: {'uji': 'lambat'}),
    );

    await requestLambatDimulai.future;

    final cepat = await client.get(uriKegiatan);

    expect(cepat.statusCode, 200);
    expect(jumlahRefresh, 1);

    // Respons 401 lama tiba setelah refresh selesai.
    lepaskanRequestLambat.complete();

    final responsLambat = await lambat;

    expect(responsLambat.statusCode, 200);
    expect(jumlahRefresh, 1);

    expect(accessToken, accessBaru);
    expect(refreshToken, refreshBaru);
  });

  // Pengujian 10
  test('Login gagal 401 tidak memicu refresh', () async {
    int jumlahLogin = 0;
    int jumlahRefresh = 0;

    final client = buatClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;

        return pasanganTokenBaru();
      }

      expect(request.url.path, '/auth/login');

      expect(request.method, 'POST');

      expect(request.headers['authorization'], isNull);

      jumlahLogin++;

      return http.Response('{"detail":"Email atau password salah"}', 401);
    });

    final api = AuthApi(client: client);

    await expectLater(
      api.masuk('budi@contoh.id', 'passwordsalah'),
      throwsA(isA<ApiException>()),
    );

    expect(jumlahLogin, 1);
    expect(jumlahRefresh, 0);

    await pastikanSesiLama();
  });
}
