import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:praktikum12/models/pengguna.dart';
import 'package:praktikum12/services/api_client.dart';
import 'package:praktikum12/services/api_exception.dart';
import 'package:praktikum12/services/auth_api.dart';
import 'package:praktikum12/services/token_storage.dart';
import 'package:praktikum12/state/sesi.dart';

void main() {
  const tokenUji = 'access-token-uji';
  const refreshUji = 'refresh-token-uji';

  const profilUji = Pengguna(
    id: 1,
    nama: 'Budi',
    email: 'budi@contoh.id',
    targetHarian: 20000,
  );

  setUp(() async {
    penyimpanToken = MemoryTokenStorage();
    await hapusSesi();
  });

  tearDown(() async {
    await hapusSesi();
  });

  test('Login mengirim form dan menyimpan sesi', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/login') {
        expect(request.method, 'POST');

        expect(
          request.headers['content-type'],
          contains('application/x-www-form-urlencoded'),
        );

        expect(request.bodyFields['username'], 'budi@contoh.id');

        expect(request.bodyFields['password'], 'rahasia123');

        return http.Response(
          jsonEncode({
            'access_token': tokenUji,
            'refresh_token': refreshUji,
            'token_type': 'bearer',
          }),
          200,
        );
      }

      if (request.url.path == '/users/me') {
        expect(request.method, 'GET');

        expect(request.headers['authorization'], 'Bearer $tokenUji');

        return http.Response(jsonEncode(profilUji.toJson()), 200);
      }

      return http.Response('Not found', 404);
    });

    final api = AuthApi(client: client);

    final hasil = await api.masuk('budi@contoh.id', 'rahasia123');

    expect(hasil.nama, 'Budi');
    expect(accessToken, tokenUji);
    expect(refreshToken, refreshUji);

    expect(pengguna.value?.email, 'budi@contoh.id');

    expect(await penyimpanToken.baca('access_token'), tokenUji);

    expect(await penyimpanToken.baca('refresh_token'), refreshUji);

    expect(await penyimpanToken.baca('profil'), isNotNull);
  });

  test('Login salah tidak menyimpan sesi', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/auth/login');

      return http.Response(
        jsonEncode({'detail': 'Email atau password salah'}),
        401,
      );
    });

    final api = AuthApi(client: client);

    await expectLater(
      api.masuk('budi@contoh.id', 'passwordsalah'),
      throwsA(isA<ApiException>()),
    );

    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(pengguna.value, isNull);

    expect(await penyimpanToken.baca('access_token'), isNull);

    expect(await penyimpanToken.baca('refresh_token'), isNull);

    expect(await penyimpanToken.baca('profil'), isNull);
  });

  test('Sesi dipulihkan dari storage', () async {
    await simpanSesi(tokenUji, profilUji, refresh: refreshUji);

    accessToken = null;
    refreshToken = null;
    pengguna.value = null;

    await muatSesi();

    expect(accessToken, tokenUji);
    expect(refreshToken, refreshUji);

    expect(pengguna.value?.id, 1);
    expect(pengguna.value?.nama, 'Budi');

    expect(pengguna.value?.email, 'budi@contoh.id');

    expect(pengguna.value?.targetHarian, 20000);
  });

  test('ApiClient menambahkan header Authorization', () async {
    await simpanSesi(tokenUji, profilUji, refresh: refreshUji);

    final mock = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer $tokenUji');

      return http.Response('[]', 200);
    });

    final client = ApiClient(mock);

    final res = await client.get(Uri.parse('http://localhost:8000/kegiatan'));

    expect(res.statusCode, 200);

    client.close();
  });

  test('hapusSesi mengosongkan semuanya', () async {
    await simpanSesi(tokenUji, profilUji, refresh: refreshUji);

    expect(accessToken, isNotNull);
    expect(refreshToken, isNotNull);
    expect(pengguna.value, isNotNull);

    await hapusSesi();

    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(pengguna.value, isNull);

    expect(await penyimpanToken.baca('access_token'), isNull);

    expect(await penyimpanToken.baca('refresh_token'), isNull);

    expect(await penyimpanToken.baca('profil'), isNull);
  });
}
