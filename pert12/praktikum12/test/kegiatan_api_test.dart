import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum12/models/kegiatan.dart';
import 'package:praktikum12/services/api_exception.dart';
import 'package:praktikum12/services/kegiatan_api.dart';

const data = {
  'id': 1,
  'judul': 'Makan siang',
  'tanggal': '2026-10-06',
  'selesai': false,
  'tipe': 'pengeluaran',
  'nominal': 15000,
  'kategori': 'Makan',
  'kategori_id': 1,
};

void main() {
  test('fromJson dan toJson', () {
    final k = Kegiatan.fromJson(data);
    expect(k.id, 1);
    expect(
      k.toJson(),
      equals(
        Map<String, dynamic>.of(data)
          ..remove('id')
          ..remove('kategori'),
      ),
    );
  });
  test('GET dengan filter tanggal', () async {
    final api = KegiatanApi(
      client: MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/kegiatan');
        expect(req.url.queryParameters['tanggal'], '2026-10-06');
        return http.Response(jsonEncode([data]), 200);
      }),
    );
    expect((await api.daftar(tanggal: '2026-10-06')).single.id, 1);
  });
  test('POST mengirim JSON', () async {
    final k = Kegiatan.fromJson(data);
    final api = KegiatanApi(
      client: MockClient((req) async {
        expect(req.method, 'POST');
        expect(jsonDecode(req.body), k.toJson());
        return http.Response(jsonEncode(data), 201);
      }),
    );
    expect((await api.tambah(k)).id, 1);
  });
  test('PUT mengirim semua field', () async {
    final k = Kegiatan.fromJson(data);
    final api = KegiatanApi(
      client: MockClient((req) async {
        expect(req.method, 'PUT');
        expect(req.url.path, '/kegiatan/1');
        expect(jsonDecode(req.body), k.toJson());
        return http.Response(jsonEncode(data), 200);
      }),
    );
    expect((await api.ubah(k)).id, 1);
  });
  test('PATCH hanya mengirim selesai', () async {
    final api = KegiatanApi(
      client: MockClient((req) async {
        expect(req.method, 'PATCH');
        expect(req.url.path, '/kegiatan/1');
        expect(jsonDecode(req.body), {'selesai': true});
        return http.Response(jsonEncode({...data, 'selesai': true}), 200);
      }),
    );
    expect((await api.setSelesai(1, true)).selesai, true);
  });
  test('DELETE 204', () async {
    final api = KegiatanApi(
      client: MockClient((req) async {
        expect(req.method, 'DELETE');
        expect(req.url.path, '/kegiatan/1');
        return http.Response('', 204);
      }),
    );
    await api.hapus(1);
  });
  test('pesan 422 terbaca', () async {
    final api = KegiatanApi(
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({
            'detail': [
              {'msg': 'Value error, judul wajib diisi'},
            ],
          }),
          422,
        ),
      ),
    );
    await expectLater(
      api.tambah(Kegiatan.fromJson(data)),
      throwsA(
        isA<ApiException>()
            .having((e) => e.kode, 'kode', 422)
            .having((e) => e.pesan, 'pesan', 'judul wajib diisi'),
      ),
    );
  });
}
