import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// true memakai emulator Storage gratis; false memakai bucket Blaze di cloud.
const pakaiStorageEmulator = true;

/// Untuk HP Android lewat USB, jalankan `adb reverse tcp:9199 tcp:9199`.
/// Untuk Android Emulator, gunakan `10.0.2.2`.
const hostEmulator = 'localhost';

FirebaseStorage storageInstance() {
  final app = Firebase.app();
  final bucket =
      app.options.storageBucket ??
      '${app.options.projectId}.firebasestorage.app';
  return FirebaseStorage.instanceFor(bucket: bucket);
}

Future<void> siapkanStorage() async {
  if (pakaiStorageEmulator) {
    await storageInstance().useStorageEmulator(
      hostEmulator,
      9199,
      automaticHostMapping: false,
    );
  }
}
