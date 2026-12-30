import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import '../services/token_storage.dart';

/// Pengguna yang sedang login.
/// Null berarti pengguna belum login.
final pengguna = ValueNotifier<Pengguna?>(null);

/// Access token disimpan di memori.
String? accessToken;

/// Penyimpanan token.
TokenStorage penyimpanToken = SecureTokenStorage();

Future<void> muatSesi() async {
  final token = await penyimpanToken.baca('access_token');
  final profil = await penyimpanToken.baca('profil');

  if (token != null && profil != null) {
    accessToken = token;

    pengguna.value = Pengguna.fromJson(
      jsonDecode(profil) as Map<String, dynamic>,
    );
  } else {
    accessToken = null;
    pengguna.value = null;
  }
}

Future<void> simpanSesi(String token, Pengguna p) async {
  await penyimpanToken.tulis('access_token', token);

  await penyimpanToken.tulis('profil', jsonEncode(p.toJson()));

  accessToken = token;
  pengguna.value = p;
}

Future<void> hapusSesi() async {
  await penyimpanToken.hapusSemua();

  accessToken = null;
  pengguna.value = null;
}
