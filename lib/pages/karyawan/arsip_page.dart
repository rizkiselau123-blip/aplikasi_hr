import 'package:flutter/material.dart';

import '../../models/karyawan.dart';
import '../../services/karyawan_service.dart';

class ArsipPage extends StatefulWidget {
  const ArsipPage({super.key});
  @override
  State<ArsipPage> createState() => _ArsipPageState();
}

class _ArsipPageState extends State<ArsipPage> {
  final _service = KaryawanService();
  late final _stream = _service.streamKaryawan(aktif: false);
  final Set<String> _memulihkan = {};

  Future<void> _pulihkan(Karyawan karyawan) async {
    setState(() => _memulihkan.add(karyawan.nik));
    try {
      await _service.pulihkan(karyawan);
    } on KaryawanException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.pesan), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _memulihkan.remove(karyawan.nik));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Arsip Karyawan')),
    body: StreamBuilder<List<Karyawan>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) return SelectableText('Error: ${snap.error}');
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data!;
        if (list.isEmpty) return const Center(child: Text('Arsip kosong'));
        return ListView(
          children: [
            for (final karyawan in list)
              ListTile(
                leading: const Icon(Icons.person_off_outlined),
                title: Text(karyawan.nama),
                subtitle: Text('${karyawan.nik} · ${karyawan.divisi}'),
                trailing: TextButton(
                  onPressed: _memulihkan.contains(karyawan.nik)
                      ? null
                      : () => _pulihkan(karyawan),
                  child: Text(
                    _memulihkan.contains(karyawan.nik)
                        ? 'Memulihkan...'
                        : 'Pulihkan',
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
