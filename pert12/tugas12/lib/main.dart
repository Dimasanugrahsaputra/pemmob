import 'package:flutter/material.dart';

import 'config/api_config.dart';
import 'data/cache_store.dart';
import 'models/pengguna.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/shell_page.dart';
import 'pages/status_server_page.dart';
import 'state/pengaturan.dart';
import 'state/sesi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cacheStore = SqliteCacheStore();

  final pengaturan = Pengaturan();

  await Future.wait<void>([pengaturan.muat(), muatAlamatApi()]);

  // Memulihkan sesi pengguna dari secure storage.
  await muatSesi();

  runApp(TabungKuApp(pengaturan: pengaturan));
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key, required this.pengaturan});

  final Pengaturan pengaturan;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pengaturan,
      builder: (context, _) => MaterialApp(
        title: 'TabungKu - Tugas 11',
        debugShowCheckedModeBanner: false,

        themeMode: pengaturan.modeGelap ? ThemeMode.dark : ThemeMode.light,

        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: pengaturan.warnaUtama),
        ),

        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: pengaturan.warnaUtama,
            brightness: Brightness.dark,
          ),
        ),

        initialRoute: '/',

        routes: {
          '/': (_) => ValueListenableBuilder<Pengguna?>(
            valueListenable: pengguna,
            builder: (context, p, _) {
              return p == null
                  ? const LoginPage()
                  : ShellPage(key: ValueKey(p.id), pengaturan: pengaturan);
            },
          ),

          '/daftar': (_) => const RegisterPage(),

          '/status-server': (_) => const StatusServerPage(),
        },
      ),
    );
  }
}
