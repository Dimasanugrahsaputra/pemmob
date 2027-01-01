import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum12/data/cache_store.dart';
import 'package:praktikum12/models/pengguna.dart';
import 'package:praktikum12/services/cache_client.dart';
import 'package:praktikum12/services/token_storage.dart';
import 'package:praktikum12/state/sesi.dart';

void main() {
  final url = Uri.parse('http://localhost:8000/kegiatan?tanggal=2026-12-31');
  final budi = Pengguna.fromJson({
    'id': 1,
    'nama': 'Budi',
    'email': 'budi@contoh.id',
    'target_harian': 20000,
  });
  final ani = Pengguna.fromJson({
    'id': 2,
    'nama': 'Ani',
    'email': 'ani@contoh.id',
    'target_harian': 30000,
  });
  late CacheStore storeLama;
  late TokenStorage tokenLama;
  late MemoryCacheStore store;
  late CacheClient client;
  bool online = true;
  int status = 200;
  const isi = '[{"judul":"Belajar"}]';

  setUp(() async {
    storeLama = cacheStore;
    tokenLama = penyimpanToken;
    store = MemoryCacheStore();
    cacheStore = store;
    penyimpanToken = MemoryTokenStorage();
    await hapusSesi();
    await simpanSesi('access', budi, refresh: 'refresh');
    online = true;
    status = 200;
    client = CacheClient(
      inner: MockClient((request) async {
        if (!online) throw http.ClientException('Jaringan mati');
        return http.Response(
          isi,
          status,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
  tearDown(() async {
    client.close();
    await hapusSesi();
    cacheStore = storeLama;
    penyimpanToken = tokenLama;
  });

  test('online GET menyimpan cache', () async {
    expect((await client.get(url)).body, isi);
    final entry = await store.baca(CacheClient.kunci(1, url));
    expect(utf8.decode(base64Decode(entry!.isi)), isi);
    expect(statusOffline.value, isNull);
  });
  test('offline memakai cache dan waktu, online pulih', () async {
    await client.get(url);
    final entry = await store.baca(CacheClient.kunci(1, url));
    online = false;
    final response = await client.get(url);
    expect(response.statusCode, 200);
    expect(response.body, isi);
    expect(statusOffline.value, entry!.waktu);
    online = true;
    await client.get(url);
    expect(statusOffline.value, isNull);
  });
  test('offline tanpa cache melempar galat', () async {
    online = false;
    await expectLater(client.get(url), throwsA(isA<http.ClientException>()));
  });
  test('POST tidak di-cache atau memakai fallback', () async {
    await client.post(url, body: '{}');
    expect(await store.baca(CacheClient.kunci(1, url)), isNull);
    await client.get(url);
    online = false;
    await expectLater(
      client.post(url, body: '{}'),
      throwsA(isA<http.ClientException>()),
    );
  });
  test('akun lain tidak memakai cache meskipun cache lama ada', () async {
    await client.get(url);
    // Simulasi pergantian identitas tanpa menghapus entri, khusus uji kunci.
    pengguna.value = ani;
    versiSesi++;
    online = false;
    expect(await store.baca(CacheClient.kunci(1, url)), isNotNull);
    await expectLater(client.get(url), throwsA(isA<http.ClientException>()));
  });
  test('logout menghapus cache dan status offline', () async {
    await client.get(url);
    online = false;
    await client.get(url);
    await hapusSesi();
    expect(await store.baca(CacheClient.kunci(1, url)), isNull);
    expect(statusOffline.value, isNull);
    expect(pengguna.value, isNull);
  });
  test('HTTP 401 tidak mengambil cache', () async {
    await client.get(url);
    status = 401;
    expect((await client.get(url)).statusCode, 401);
    expect(statusOffline.value, isNull);
  });
  test('timeout mengambil cache', () async {
    await client.get(url);
    final lambat = CacheClient(
      timeout: const Duration(milliseconds: 5),
      inner: MockClient((_) => Completer<http.Response>().future),
    );
    try {
      expect((await lambat.get(url)).body, isi);
    } finally {
      lambat.close();
    }
  });
  test('GET lama tidak menulis cache setelah logout', () async {
    final mulai = Completer<void>();
    final balasan = Completer<http.Response>();
    final lambat = CacheClient(
      inner: MockClient((_) {
        mulai.complete();
        return balasan.future;
      }),
    );
    try {
      final future = lambat.get(url);
      final cek = expectLater(future, throwsStateError);
      await mulai.future;
      await hapusSesi();
      balasan.complete(http.Response(isi, 200));
      await cek;
      expect(await store.baca(CacheClient.kunci(1, url)), isNull);
    } finally {
      lambat.close();
    }
  });
}
