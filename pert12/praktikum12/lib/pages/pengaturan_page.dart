import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../state/pengaturan.dart';
import '../state/sesi.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import 'status_server_page.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key, required this.pengaturan});

  final Pengaturan pengaturan;

  Future<void> _ubahAlamat(BuildContext context) async {
    final controller = TextEditingController(text: apiUrl.value);

    final formKey = GlobalKey<FormState>();

    final hasil = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alamat API'),

        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Base URL'),
            validator: (nilai) => validasiApiUrl(nilai ?? ''),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),

          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (hasil == null || !context.mounted) {
      controller.dispose();
      return;
    }

    try {
      await simpanAlamatApi(hasil);

      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Alamat API disimpan')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Alamat tidak valid: $error')));
      }
    } finally {
      controller.dispose();
    }
  }

  // Konfirmasi keluar dari akun.
  Future<void> _keluar(BuildContext context) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),

        content: const Text('Apakah kamu yakin ingin keluar dari akun?'),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),

          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !context.mounted) {
      return;
    }

    await hapusSesi();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([pengaturan, pengguna]),

      builder: (context, _) {
        final akun = pengguna.value;

        return Scaffold(
          appBar: AppBar(title: const Text('Pengaturan')),

          body: ListView(
            padding: const EdgeInsets.all(16),

            children: [
              // Informasi akun pengguna.
              if (akun != null) ...[
                Text('Akun', style: Theme.of(context).textTheme.titleMedium),

                const SizedBox(height: 8),

                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(akun.nama),
                        subtitle: Text(akun.email),
                      ),

                      const Divider(),

                      ListTile(
                        leading: const Icon(Icons.logout),
                        title: const Text('Keluar'),
                        onTap: () => _keluar(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
              ],

              SwitchListTile.adaptive(
                title: const Text('Mode Gelap'),
                value: pengaturan.modeGelap,
                onChanged: pengaturan.aturModeGelap,
              ),

              const Divider(),

              Text(
                'Warna tema',
                style: Theme.of(context).textTheme.titleMedium,
              ),

              Wrap(
                spacing: 8,
                children: Pengaturan.pilihanWarna.map((warna) {
                  return ChoiceChip(
                    label: Text(warna),
                    selected: pengaturan.warna == warna,
                    onSelected: (aktif) {
                      if (aktif) {
                        pengaturan.aturWarna(warna);
                      }
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              Text(
                'Target menabung: '
                '${formatRupiah(pengaturan.target)}',
              ),

              Slider(
                min: 0,
                max: 10000000,
                divisions: 2000,
                value: pengaturan.target.clamp(0, 10000000).toDouble(),
                label: formatRupiah(pengaturan.target),
                onChanged: akun == null || pengaturan.menyimpanTarget
                    ? null
                    : (nilai) => pengaturan.pratinjauTarget(nilai.round()),
                onChangeEnd: (nilai) async {
                  final versi = versiSesi;
                  try {
                    await pengaturan.aturTarget(nilai.round());
                  } catch (e) {
                    if (context.mounted && versi == versiSesi) {
                      tampilkanGalat(context, e);
                    }
                  }
                },
              ),
              if (pengaturan.menyimpanTarget)
                const LinearProgressIndicator(minHeight: 3),

              const Divider(),

              ValueListenableBuilder<String>(
                valueListenable: apiUrl,
                builder: (context, url, _) => ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('Alamat API'),
                  subtitle: Text(url),
                  trailing: const Icon(Icons.edit),
                  onTap: () => _ubahAlamat(context),
                ),
              ),

              ListTile(
                leading: const Icon(Icons.dns),
                title: const Text('Status Server'),
                subtitle: const Text('Memeriksa endpoint /health'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StatusServerPage()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
