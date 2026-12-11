import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/foto_profil_uploader.dart';

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  Future<void> _editNama(BuildContext context, String namaLama) async {
    final namaBaru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogEditNama(namaAwal: namaLama),
    );
    if (namaBaru == null || namaBaru.isEmpty || !context.mounted) return;
    try {
      await AuthService().updateNama(namaBaru);
    } on AuthException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.pesan)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil Saya')),
    body: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return const SizedBox.shrink();
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(child: FotoProfilUploader(user: user)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(user.displayName ?? '-'),
              subtitle: const Text('Nama'),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _editNama(context, user.displayName ?? ''),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(user.email ?? '-'),
              subtitle: Text(
                user.emailVerified ? 'Terverifikasi' : 'Belum terverifikasi',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.login),
              title: Text(
                user.providerData.map((p) => p.providerId).join(', '),
              ),
              subtitle: const Text('Metode login'),
            ),
          ],
        );
      },
    ),
  );
}

class _DialogEditNama extends StatefulWidget {
  const _DialogEditNama({required this.namaAwal});

  final String namaAwal;

  @override
  State<_DialogEditNama> createState() => _DialogEditNamaState();
}

class _DialogEditNamaState extends State<_DialogEditNama> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.namaAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _tutup([String? nama]) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(nama);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit Nama'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Nama lengkap'),
      onSubmitted: (_) => _tutup(_controller.text.trim()),
    ),
    actions: [
      TextButton(onPressed: _tutup, child: const Text('Batal')),
      FilledButton(
        onPressed: () => _tutup(_controller.text.trim()),
        child: const Text('Simpan'),
      ),
    ],
  );
}
