import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/fcm_service.dart';

class FcmPage extends StatefulWidget {
  const FcmPage({super.key});
  @override
  State<FcmPage> createState() => _FcmPageState();
}

class _FcmPageState extends State<FcmPage> {
  late Future<String?> _token = FcmService.instance.simpanToken();

  void _muatUlang() {
    setState(() => _token = FcmService.instance.simpanToken());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifikasi FCM'),
      actions: [
        IconButton(
          tooltip: 'Muat ulang token',
          onPressed: _muatUlang,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Topic: ${FcmService.topik}'),
          const SizedBox(height: 12),
          const Text('Token FCM perangkat ini (tekan lama untuk menyalin):'),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SelectableText(
                  snapshot.hasError
                      ? 'Gagal mengambil token: ${snapshot.error}'
                      : snapshot.data ?? 'Memuat token...',
                ),
              ),
              IconButton(
                tooltip: 'Salin token FCM',
                onPressed: snapshot.data == null
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: snapshot.data!),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Token FCM disalin.')),
                        );
                      },
                icon: const Icon(Icons.copy),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Uji: Firebase Console → Messaging → New campaign → '
            'Notifications → Send test message, lalu tempel token di atas.',
          ),
          const SizedBox(height: 12),
          const Text(
            'Untuk mengirim ke semua perangkat, pilih target topic '
            'semua_karyawan.',
          ),
        ],
      ),
    ),
  );
}
