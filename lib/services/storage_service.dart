import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../config.dart';

class StorageService {
  final FirebaseStorage _storage = storageInstance();

  Future<String> uploadFotoProfil({
    required String uid,
    required File file,
    void Function(double progress)? onProgress,
  }) async {
    final nama = '${DateTime.now().microsecondsSinceEpoch}.jpg';
    final ref = _storage.ref('profil/$uid/$nama');
    await _upload(ref, file, 'image/jpeg', onProgress);
    final url = await ref.getDownloadURL();

    // Hapus file lama setelah file baru berhasil diunggah.
    final isi = await _storage.ref('profil/$uid').listAll();
    for (final item in isi.items) {
      if (item.fullPath != ref.fullPath) await item.delete();
    }
    return url;
  }

  Future<void> uploadDokumen({
    required String uid,
    required File file,
    required String nama,
    void Function(double progress)? onProgress,
  }) async {
    final namaAman = nama.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'dokumen/$uid/${DateTime.now().microsecondsSinceEpoch}_$namaAman';
    final namaLower = nama.toLowerCase();
    final contentType = namaLower.endsWith('.png')
        ? 'image/png'
        : namaLower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    await _upload(_storage.ref(path), file, contentType, onProgress);
  }

  Future<List<FullMetadata>> listDokumen(String uid) async {
    final hasil = await _storage.ref('dokumen/$uid').listAll();
    final metadata = await Future.wait(
      hasil.items.map((ref) => ref.getMetadata()),
    );
    metadata.sort(
      (a, b) => (b.timeCreated ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.timeCreated ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
    return metadata;
  }

  Future<String> urlDokumen(String fullPath) =>
      _storage.ref(fullPath).getDownloadURL();

  Future<void> hapus(String fullPath) => _storage.ref(fullPath).delete();

  Future<void> _upload(
    Reference ref,
    File file,
    String contentType,
    void Function(double progress)? onProgress,
  ) async {
    final task = ref.putFile(file, SettableMetadata(contentType: contentType));
    final subscription = task.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    });
    try {
      await task;
    } finally {
      await subscription.cancel();
    }
  }
}
