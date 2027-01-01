import 'package:flutter/material.dart';

import '../state/pengaturan.dart';
import '../data/cache_store.dart';
import 'beranda_page.dart';
import 'laporan_page.dart';
import 'pengaturan_page.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({super.key, required this.pengaturan});
  final Pengaturan pengaturan;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ValueListenableBuilder<DateTime?>(
            valueListenable: statusOffline,
            builder: (context, waktu, _) {
              if (waktu == null) return const SizedBox.shrink();
              final lokal = waktu.toLocal();
              final jam = lokal.hour.toString().padLeft(2, '0');
              final menit = lokal.minute.toString().padLeft(2, '0');
              final warna = Theme.of(context).colorScheme;
              return ColoredBox(
                color: warna.tertiaryContainer,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_off, color: warna.onTertiaryContainer),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Offline: menampilkan data tersimpan '
                            '(terakhir diperbarui pukul $jam:$menit)',
                            style: TextStyle(color: warna.onTertiaryContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                BerandaPage(pengaturan: widget.pengaturan),
                const LaporanPage(),
                PengaturanPage(pengaturan: widget.pengaturan),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (nilai) => setState(() => _tab = nilai),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Hari Ini'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
