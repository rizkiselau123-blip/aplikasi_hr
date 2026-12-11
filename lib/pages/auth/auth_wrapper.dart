import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../home_page.dart';
import 'login_page.dart';
import 'verifikasi_email_page.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.userChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return const LoginPage();
      final pakaiPassword = user.providerData.any(
        (p) => p.providerId == 'password',
      );
      if (pakaiPassword && !user.emailVerified) {
        return const VerifikasiEmailPage();
      }
      return const HomePage();
    },
  );
}
