import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/password_strength.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaC = TextEditingController();
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  final _konfC = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _namaC.dispose();
    _emailC.dispose();
    _passC.dispose();
    _konfC.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService().daftar(
        nama: _namaC.text,
        email: _emailC.text,
        password: _passC.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun dibuat. Cek email untuk verifikasi.'),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.pesan), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dekorasi(String label, IconData ikon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(ikon),
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Akun')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextFormField(
            controller: _namaC,
            decoration: _dekorasi('Nama lengkap', Icons.person_outline),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Minimal 3 karakter'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailC,
            keyboardType: TextInputType.emailAddress,
            decoration: _dekorasi('Email', Icons.email_outlined),
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passC,
            obscureText: true,
            decoration: _dekorasi('Password', Icons.lock_outline),
            onChanged: (_) => setState(() {}),
            validator: validasiPassword,
          ),
          IndikatorPassword(password: _passC.text),
          const SizedBox(height: 16),
          TextFormField(
            controller: _konfC,
            obscureText: true,
            decoration: _dekorasi('Konfirmasi password', Icons.lock),
            validator: (v) => v != _passC.text ? 'Password tidak sama' : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _loading ? null : _daftar,
            child: Text(_loading ? 'Memproses...' : 'Daftar'),
          ),
        ],
      ),
    ),
  );
}
