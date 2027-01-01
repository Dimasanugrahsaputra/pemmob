import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum12/services/api_exception.dart';
import 'package:praktikum12/services/laporan_api.dart';

const data = {
  'tanggal': '2026-10-06',
  'jumlah_kegiatan': 4,
  'selesai': 2,
  'pemasukan': 50000,
  'pengeluaran': 25000,
  'tabungan': 25000,
};

void main() {
  test('GET laporan harian', () async {
    final api = LaporanApi(
      client: MockClient((req) async {
        expect(req.url.path, '/laporan/harian');
        expect(req.url.queryParameters, {'tanggal': '2026-10-06'});
        return http.Response(
          jsonEncode({
            ...data,
            'per_kategori': [
              {'kategori': 'Makan', 'total': 15000},
              {'kategori': 'Transport', 'total': 10000},
            ],
          }),
          200,
        );
      }),
    );
    final hasil = await api.harian('2026-10-06');
    expect(hasil.tanggal, '2026-10-06');
    expect(hasil.perKategori.map((e) => e.kategori), ['Makan', 'Transport']);
    expect(hasil.perKategori.map((e) => e.total), [15000, 10000]);
  });
  test('GET laporan rentang termasuk hari kosong', () async {
    final api = LaporanApi(
      client: MockClient((req) async {
        expect(req.url.path, '/laporan/rentang');
        expect(req.url.queryParameters, {
          'mulai': '2026-10-06',
          'sampai': '2026-10-07',
        });
        return http.Response(
          jsonEncode([
            data,
            {
              'tanggal': '2026-10-07',
              'jumlah_kegiatan': 0,
              'selesai': 0,
              'pemasukan': 0,
              'pengeluaran': 0,
              'tabungan': 0,
            },
          ]),
          200,
        );
      }),
    );
    final hasil = await api.rentang('2026-10-06', '2026-10-07');
    expect(hasil.length, 2);
    expect(hasil.last.tanggal, '2026-10-07');
    expect(hasil.last.perKategori, isEmpty);
  });
  test('rentang tidak valid 400', () async {
    final api = LaporanApi(
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({'detail': 'Rentang harus 1 sampai 31 hari'}),
          400,
        ),
      ),
    );
    await expectLater(
      api.rentang('2026-10-07', '2026-10-06'),
      throwsA(isA<ApiException>().having((e) => e.kode, 'kode', 400)),
    );
  });
}
