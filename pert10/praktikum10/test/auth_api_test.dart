import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:praktikum10/models/pengguna.dart';
import 'package:praktikum10/services/api_client.dart';
import 'package:praktikum10/services/api_exception.dart';
import 'package:praktikum10/services/auth_api.dart';
import 'package:praktikum10/services/token_storage.dart';
import 'package:praktikum10/state/sesi.dart';

void main() {
  const tokenUji = 'token-jwt-pengujian';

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

  // Pengujian 1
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
          jsonEncode({'access_token': tokenUji, 'token_type': 'bearer'}),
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
    expect(pengguna.value?.email, 'budi@contoh.id');

    expect(await penyimpanToken.baca('access_token'), tokenUji);

    expect(await penyimpanToken.baca('profil'), isNotNull);
  });

  // Pengujian 2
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
    expect(pengguna.value, isNull);

    expect(await penyimpanToken.baca('access_token'), isNull);

    expect(await penyimpanToken.baca('profil'), isNull);
  });

  // Pengujian 3
  test('Sesi dipulihkan dari storage', () async {
    await simpanSesi(tokenUji, profilUji);

    // Simulasi aplikasi dibuka ulang.
    accessToken = null;
    pengguna.value = null;

    await muatSesi();

    expect(accessToken, tokenUji);
    expect(pengguna.value?.id, 1);
    expect(pengguna.value?.nama, 'Budi');
    expect(pengguna.value?.email, 'budi@contoh.id');
    expect(pengguna.value?.targetHarian, 20000);
  });

  // Pengujian 4
  test('ApiClient menambahkan header Authorization', () async {
    accessToken = tokenUji;

    final mock = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer $tokenUji');

      return http.Response('[]', 200);
    });

    final client = ApiClient(mock);

    final res = await client.get(Uri.parse('http://localhost:8000/kegiatan'));

    expect(res.statusCode, 200);

    client.close();
  });

  // Pengujian 5
  test('hapusSesi mengosongkan semuanya', () async {
    await simpanSesi(tokenUji, profilUji);

    expect(accessToken, isNotNull);
    expect(pengguna.value, isNotNull);

    await hapusSesi();

    expect(accessToken, isNull);
    expect(pengguna.value, isNull);

    expect(await penyimpanToken.baca('access_token'), isNull);

    expect(await penyimpanToken.baca('profil'), isNull);
  });
}
