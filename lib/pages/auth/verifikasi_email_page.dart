import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

class VerifikasiEmailPage extends StatefulWidget {
  const VerifikasiEmailPage({super.key});

  @override
  State<VerifikasiEmailPage> createState() => _VerifikasiEmailPageState();
}

class _VerifikasiEmailPageState extends State<VerifikasiEmailPage>
    with WidgetsBindingObserver {
  bool _memeriksa = false;
  bool _mengirimUlang = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_cekVerifikasi(tampilkanBelum: false));
    }
  }

  Future<void> _cekVerifikasi({bool tampilkanBelum = true}) async {
    if (_memeriksa) return;
    setState(() {
      _memeriksa = true;
      _status = null;
    });
    try {
      final terverifikasi = await AuthService().cekVerifikasi();
      if (!mounted) return;
      setState(() {
        _status = terverifikasi
            ? 'Email terverifikasi. Membuka aplikasi...'
            : tampilkanBelum
            ? 'Belum terverifikasi. Buka tautan terbaru dari email, lalu coba lagi.'
            : null;
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _status = e.pesan);
    } finally {
      if (mounted) setState(() => _memeriksa = false);
    }
  }

  Future<void> _kirimUlang() async {
    if (_mengirimUlang) return;
    setState(() {
      _mengirimUlang = true;
      _status = null;
    });
    try {
      await AuthService().kirimUlangVerifikasi();
      if (mounted) {
        setState(() => _status = 'Email verifikasi baru sudah dikirim.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _status = e.pesan);
    } finally {
      if (mounted) setState(() => _mengirimUlang = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Email')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mark_email_unread, size: 80),
              const SizedBox(height: 16),
              const Text('Tautan verifikasi dikirim ke:'),
              Text(email, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Buka email terbaru, termasuk folder Spam, lalu tekan tautan verifikasi. '
                'Setelah kembali ke aplikasi, status akan diperiksa otomatis.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (_status != null) ...[
                Text(_status!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _memeriksa ? null : _cekVerifikasi,
                child: Text(
                  _memeriksa ? 'Memeriksa...' : 'Saya sudah verifikasi',
                ),
              ),
              TextButton(
                onPressed: _mengirimUlang ? null : _kirimUlang,
                child: Text(
                  _mengirimUlang ? 'Mengirim...' : 'Kirim ulang email',
                ),
              ),
              TextButton(
                onPressed: () => AuthService().keluar(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
