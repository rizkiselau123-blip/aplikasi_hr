import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'karyawan/direktori_page.dart';
import 'dokumen_page.dart';
import 'fcm_page.dart';
import 'profil_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final menu = <(IconData, String, Widget)>[
      (Icons.person, 'Profil Saya', const ProfilPage()),
      (Icons.groups, 'Direktori Karyawan', const DirektoriPage()),
      (Icons.folder_open, 'Dokumen Saya', const DokumenPage()),
      (Icons.notifications, 'Notifikasi FCM', const FcmPage()),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aplikasi HR'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await AuthService().keluar();
              } on AuthException catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.pesan)));
              }
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.userChanges(),
            builder: (context, snap) => ListTile(
              title: Text('Halo, ${snap.data?.displayName ?? '-'}'),
              subtitle: Text(snap.data?.email ?? ''),
            ),
          ),
          const Divider(),
          for (final (ikon, judul, halaman) in menu)
            ListTile(
              leading: Icon(ikon),
              title: Text(judul),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(builder: (_) => halaman),
              ),
            ),
        ],
      ),
    );
  }
}
