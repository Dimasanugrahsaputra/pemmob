import 'package:flutter/material.dart';

import '../services/api_exception.dart';

String pesanGalat(Object e) => e is ApiException
    ? e.pesan
    : 'Tidak dapat terhubung ke server.\nPeriksa koneksi dan alamat API.';

class GalatView extends StatelessWidget {
  final Object galat;
  final VoidCallback onCobaLagi;

  const GalatView({super.key, required this.galat, required this.onCobaLagi});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              galat is ApiException ? Icons.error_outline : Icons.cloud_off,
              size: 64,
            ),
            const SizedBox(height: 12),
            Text(pesanGalat(galat), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

void tampilkanGalat(BuildContext context, Object e) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(pesanGalat(e))));
}
