import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/storage_service.dart';
import '../utils/format.dart';

class DokumenPage extends StatefulWidget {
  const DokumenPage({super.key});
  @override
  State<DokumenPage> createState() => _DokumenPageState();
}

class _DokumenPageState extends State<DokumenPage> {
  final _storage = StorageService();
  final _picker = ImagePicker();
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late Future<List<FullMetadata>> _future = _muatDokumen();
  double? _progress;

  Future<List<FullMetadata>> _muatDokumen() => _storage
      .listDokumen(_uid)
      .timeout(const Duration(seconds: 20));

  void _muatUlang() {
    setState(() {
      _future = _muatDokumen();
    });
  }

  void _pesan(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: error ? Colors.red : null),
    );
  }

  Future<void> _unggah() async {
    final gambar = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (gambar == null || !mounted) return;
    setState(() => _progress = 0);
    try {
      final file = File(gambar.path);
      if (await file.length() >= 5 * 1024 * 1024) {
        throw const FormatException('Ukuran dokumen harus kurang dari 5 MB.');
      }
      await _storage.uploadDokumen(
        uid: _uid,
        file: file,
        nama: gambar.name,
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
      );
      if (!mounted) return;
      _muatUlang();
      _pesan('Dokumen berhasil diunggah.');
    } on FormatException catch (e) {
      if (mounted) _pesan(e.message, error: true);
    } on FirebaseException catch (e) {
      if (mounted) _pesan('Upload gagal: ${e.message ?? e.code}', error: true);
    } catch (e) {
      if (mounted) _pesan('Upload gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _hapus(FullMetadata metadata) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus dokumen?'),
        content: Text('${metadata.name} akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    try {
      await _storage.hapus(metadata.fullPath);
      if (!mounted) return;
      _muatUlang();
      _pesan('Dokumen dihapus.');
    } on FirebaseException catch (e) {
      if (mounted) {
        _pesan('Gagal menghapus: ${e.message ?? e.code}', error: true);
      }
    }
  }

  void _buka(FullMetadata metadata) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PratinjauDokumenPage(
          nama: metadata.name,
          url: _storage.urlDokumen(metadata.fullPath),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return Scaffold(
      appBar: AppBar(title: const Text('Dokumen Saya')),
      floatingActionButton: FloatingActionButton(
        onPressed: progress == null ? _unggah : null,
        tooltip: 'Unggah dokumen',
        child: const Icon(Icons.upload_file),
      ),
      body: Column(
        children: [
          if (progress != null) ...[
            LinearProgressIndicator(value: progress),
            Text('Mengunggah ${(progress * 100).toStringAsFixed(0)}%'),
          ],
          Expanded(
            child: FutureBuilder<List<FullMetadata>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Dokumen belum bisa dimuat. Pastikan Storage Emulator '
                            'aktif dan HP terhubung, lalu coba lagi.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snap.error}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _muatUlang,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final files = snap.data!;
                if (files.isEmpty) {
                  return const Center(child: Text('Belum ada dokumen'));
                }
                return ListView(
                  children: [
                    for (final file in files)
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(file.name),
                        onTap: () => _buka(file),
                        subtitle: Text(
                          [
                            '${((file.size ?? 0) / 1024).toStringAsFixed(1)} KB',
                            if (file.timeCreated != null)
                              formatTanggal(file.timeCreated!),
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Hapus dokumen',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _hapus(file),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PratinjauDokumenPage extends StatelessWidget {
  const _PratinjauDokumenPage({required this.nama, required this.url});

  final String nama;
  final Future<String> url;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(nama)),
    body: FutureBuilder<String>(
      future: url,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Foto tidak bisa dibuka: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return Center(
          child: InteractiveViewer(
            child: Image.network(
              snapshot.data!,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Foto gagal ditampilkan.'),
              ),
            ),
          ),
        );
      },
    ),
  );
}
