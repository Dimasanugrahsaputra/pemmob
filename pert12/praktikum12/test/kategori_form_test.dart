import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum12/data/kegiatan_repository.dart';
import 'package:praktikum12/models/kategori.dart';
import 'package:praktikum12/models/kegiatan.dart';
import 'package:praktikum12/pages/form_kegiatan_page.dart';

class RepoUji implements KegiatanRepository {
  bool tersimpan = false;
  @override
  Future<List<Kategori>> daftarKategori() async => [const Kategori(6, 'Kos')];
  @override
  Future<void> tambah(Kegiatan k) async {
    tersimpan = true;
  }

  @override
  Future<void> ubah(Kegiatan k) async {
    tersimpan = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late KegiatanRepository asli;
  late RepoUji palsu;
  setUp(() {
    asli = repo;
    palsu = RepoUji();
    repo = palsu;
  });
  tearDown(() {
    repo = asli;
  });
  const tanpaKategori = Kegiatan(
    judul: 'Uji pengeluaran',
    tanggal: '2026-10-06',
    tipe: Tipe.pengeluaran,
    nominal: 15000,
  );
  testWidgets('Chip kategori berasal dari repository', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FormKegiatanPage(kegiatan: tanpaKategori)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Kos'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.widgetWithText(ChoiceChip, 'Kos'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Makan'), findsNothing);
  });
  testWidgets('Pengeluaran tanpa kategori ditolak', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FormKegiatanPage(kegiatan: tanpaKategori)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan Kegiatan'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan Kegiatan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih kategori pengeluaran'), findsOneWidget);
    expect(palsu.tersimpan, isFalse);
  });
  testWidgets('Kategori nonaktif milik kegiatan lama tetap terpilih', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FormKegiatanPage(
          kegiatan: tanpaKategori.copyWith(
            id: 10,
            kategori: 'Hiburan',
            kategoriId: 4,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chip = find.widgetWithText(ChoiceChip, 'Hiburan');
    await tester.scrollUntilVisible(
      chip,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
  });
}
