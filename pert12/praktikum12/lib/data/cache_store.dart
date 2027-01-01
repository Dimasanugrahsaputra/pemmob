import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class CacheEntry {
  final String isi;
  final DateTime waktu;
  const CacheEntry(this.isi, this.waktu);
}

abstract class CacheStore {
  Future<CacheEntry?> baca(String kunci);
  Future<void> simpan(String kunci, CacheEntry data);
  Future<void> hapusSemua();
}

class SqliteCacheStore implements CacheStore {
  Future<Database>? _db;

  Future<Database> get database => _db ??= _buka();

  Future<Database> _buka() async {
    final lokasi = join(await getDatabasesPath(), 'tabungku_cache.db');
    return openDatabase(
      lokasi,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE cache ('
          'kunci TEXT PRIMARY KEY, isi TEXT NOT NULL, waktu TEXT NOT NULL)',
        );
      },
    );
  }

  @override
  Future<CacheEntry?> baca(String kunci) async {
    final db = await database;
    final rows = await db.query(
      'cache',
      where: 'kunci = ?',
      whereArgs: [kunci],
    );
    if (rows.isEmpty) return null;
    return CacheEntry(
      rows.single['isi'] as String,
      DateTime.parse(rows.single['waktu'] as String),
    );
  }

  @override
  Future<void> simpan(String kunci, CacheEntry data) async {
    final db = await database;
    await db.insert('cache', {
      'kunci': kunci,
      'isi': data.isi,
      'waktu': data.waktu.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> hapusSemua() async {
    final db = await database;
    await db.delete('cache');
  }
}

class MemoryCacheStore implements CacheStore {
  final Map<String, CacheEntry> _data = {};
  @override
  Future<CacheEntry?> baca(String kunci) async => _data[kunci];
  @override
  Future<void> simpan(String kunci, CacheEntry data) async {
    _data[kunci] = data;
  }

  @override
  Future<void> hapusSemua() async {
    _data.clear();
  }
}

// main() memilih SQLite; unit test tidak memerlukan plugin platform.
CacheStore cacheStore = MemoryCacheStore();
final statusOffline = ValueNotifier<DateTime?>(null);
Future<void> _antreanCache = Future<void>.value();

Future<T> antreCache<T>(Future<T> Function() aksi) {
  final hasil = _antreanCache.then((_) => aksi());
  _antreanCache = hasil.then<void>(
    (_) {},
    onError: (Object error, StackTrace stack) {},
  );
  return hasil;
}

Future<void> hapusCacheSesi() {
  statusOffline.value = null;
  return antreCache(() => cacheStore.hapusSemua());
}
