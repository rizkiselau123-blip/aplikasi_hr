import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'config.dart';
import 'pages/auth/auth_wrapper.dart';
import 'services/fcm_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await siapkanStorage();
  FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
  await FcmService.instance.init();
  await GoogleSignIn.instance.initialize();
  runApp(const AplikasiHR());
}

class AplikasiHR extends StatelessWidget {
  const AplikasiHR({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Aplikasi HR',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
    home: const AuthWrapper(),
  );
}
