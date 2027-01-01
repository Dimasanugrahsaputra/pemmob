import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import '../services/token_storage.dart';
import '../data/cache_store.dart';

final pengguna = ValueNotifier<Pengguna?>(null);

String? accessToken;
String? refreshToken;

TokenStorage penyimpanToken = SecureTokenStorage();

// Membedakan sesi lama dengan sesi pengguna yang baru.
int versiSesi = 0;

// Mencegah operasi penyimpanan token saling menimpa.
Future<void> _antrean = Future<void>.value();

Future<T> _ubahSesi<T>(Future<T> Function() aksi) {
  final hasil = _antrean.then((_) => aksi());

  _antrean = hasil.then<void>(
    (_) {},
    onError: (Object error, StackTrace stack) {},
  );

  return hasil;
}

// Memulihkan sesi ketika aplikasi dibuka kembali.
Future<void> muatSesi() {
  return _ubahSesi(() async {
    final access = await penyimpanToken.baca('access_token');

    final refresh = await penyimpanToken.baca('refresh_token');

    final profil = await penyimpanToken.baca('profil');

    versiSesi++;

    if (access != null && refresh != null && profil != null) {
      final p = Pengguna.fromJson(jsonDecode(profil) as Map<String, dynamic>);

      accessToken = access;
      refreshToken = refresh;
      pengguna.value = p;
    } else {
      await penyimpanToken.hapusSemua();

      accessToken = null;
      refreshToken = null;
      pengguna.value = null;
      await hapusCacheSesi();
    }
  });
}

// Menyimpan sesi setelah login berhasil.
Future<void> simpanSesi(String token, Pengguna p, {required String refresh}) {
  return _ubahSesi(() async {
    if (pengguna.value != null && pengguna.value!.id != p.id) {
      versiSesi++;
      await hapusCacheSesi();
    }
    await penyimpanToken.tulis('access_token', token);

    await penyimpanToken.tulis('refresh_token', refresh);

    await penyimpanToken.tulis('profil', jsonEncode(p.toJson()));

    versiSesi++;

    accessToken = token;
    refreshToken = refresh;
    pengguna.value = p;
  });
}

// Menyimpan pasangan token baru setelah refresh berhasil.
Future<void> simpanTokenBaru(
  String access,
  String refresh, {
  required int versi,
}) {
  return _ubahSesi(() async {
    if (versi != versiSesi) return;

    await penyimpanToken.tulis('access_token', access);

    await penyimpanToken.tulis('refresh_token', refresh);

    accessToken = access;
    refreshToken = refresh;
  });
}

// Menghapus semua data sesi ketika logout.
Future<void> hapusSesi({int? versi}) {
  return _ubahSesi(() async {
    if (versi != null && versi != versiSesi) {
      return;
    }

    await penyimpanToken.hapusSemua();

    versiSesi++;

    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    await hapusCacheSesi();
  });
}

// Perbarui profil tanpa menimpa token baru hasil refresh.
Future<bool> simpanProfilBaru(Pengguna p, {required int versi}) {
  return _ubahSesi(() async {
    if (versi != versiSesi || pengguna.value?.id != p.id) return false;
    await penyimpanToken.tulis('profil', jsonEncode(p.toJson()));
    pengguna.value = p;
    return true;
  });
}
