import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_api.dart';
import 'sesi.dart';

class Pengaturan extends ChangeNotifier {
  int? _targetSementara;
  int _versiTarget = versiSesi;
  bool _menyimpanTarget = false;
  bool _disposed = false;

  Pengaturan() {
    pengguna.addListener(_akunBerubah);
  }

  void _akunBerubah() {
    if (_versiTarget != versiSesi) {
      _versiTarget = versiSesi;
      _targetSementara = null;
      _menyimpanTarget = false;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    pengguna.removeListener(_akunBerubah);
    _disposed = true;
    super.dispose();
  }

  bool _modeGelap = false;
  String _warna = 'Hijau';

  int get targetHarian => pengguna.value?.targetHarian ?? 20000;
  int get target => _targetSementara ?? targetHarian;
  bool get menyimpanTarget => _menyimpanTarget;
  bool get modeGelap => _modeGelap;
  String get warna => _warna;
  static const pilihanWarna = ['Hijau', 'Biru', 'Ungu'];

  Color get warnaUtama {
    switch (_warna) {
      case 'Biru':
        return Colors.blue;
      case 'Ungu':
        return Colors.deepPurple;
      default:
        return Colors.teal;
    }
  }

  Future<void> muat() async {
    final pref = await SharedPreferences.getInstance();
    _modeGelap = pref.getBool('mode_gelap') ?? false;
    final warnaTersimpan = pref.getString('warna') ?? 'Hijau';
    _warna = pilihanWarna.contains(warnaTersimpan) ? warnaTersimpan : 'Hijau';
    notifyListeners();
  }

  // Pratinjau selama slider digeser; kirim hanya saat dilepas.
  void pratinjauTarget(int nilai) {
    if (_menyimpanTarget || pengguna.value == null) return;
    _targetSementara = nilai;
    notifyListeners();
  }

  Future<void> aturTarget(int nilai) async {
    if (_menyimpanTarget || pengguna.value == null) return;
    final versi = versiSesi;
    _targetSementara = nilai;
    _menyimpanTarget = true;
    notifyListeners();
    try {
      await AuthApi().ubahTarget(nilai);
    } finally {
      // Baik sukses maupun gagal, kembali ke profil yang tersimpan.
      if (!_disposed && versi == versiSesi) {
        _targetSementara = null;
        _menyimpanTarget = false;
        notifyListeners();
      }
    }
  }

  Future<void> aturModeGelap(bool aktif) async {
    _modeGelap = aktif;
    notifyListeners();
    final pref = await SharedPreferences.getInstance();
    await pref.setBool('mode_gelap', aktif);
  }

  Future<void> aturWarna(String warnaBaru) async {
    if (!pilihanWarna.contains(warnaBaru)) return;
    _warna = warnaBaru;
    notifyListeners();
    final pref = await SharedPreferences.getInstance();
    await pref.setString('warna', warnaBaru);
  }
}
