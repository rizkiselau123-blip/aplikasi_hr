import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/karyawan.dart';
import '../../services/karyawan_service.dart';
import '../../utils/format.dart';
import 'form_karyawan_page.dart';

class DetailKaryawanPage extends StatefulWidget {
  const DetailKaryawanPage({super.key, required this.nik});
  final String nik;
  @override
  State<DetailKaryawanPage> createState() => _DetailKaryawanPageState();
}

class _DetailKaryawanPageState extends State<DetailKaryawanPage> {
  final _service = KaryawanService();
  late final _stream = _service.streamSatu(widget.nik);
  late final _log = _service.streamLog(widget.nik);

  Future<void> _ubahStatus(Karyawan karyawan) async {
    final arsipkan = karyawan.aktif;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(arsipkan ? 'Arsipkan karyawan?' : 'Pulihkan karyawan?'),
        content: Text(
          arsipkan
              ? '${karyawan.nama} dipindah ke Arsip. Data tidak dihapus.'
              : '${karyawan.nama} dikembalikan ke direktori.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(arsipkan ? 'Arsipkan' : 'Pulihkan'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      if (arsipkan) {
        await _service.arsipkan(karyawan);
      } else {
        await _service.pulihkan(karyawan);
      }
    } on KaryawanException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.pesan), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Karyawan?>(
    stream: _stream,
    builder: (context, snap) {
      final karyawan = snap.data;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.nik),
          actions: [
            if (karyawan != null)
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit),
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => FormKaryawanPage(karyawan: karyawan),
                  ),
                ),
              ),
          ],
        ),
        body: snap.hasError
            ? Center(child: SelectableText('Gagal memuat: ${snap.error}'))
            : karyawan == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _info('Nama', karyawan.nama),
                  _info('Divisi', karyawan.divisi),
                  _info('Gaji pokok', formatRupiah(karyawan.gajiPokok)),
                  _info('Tanggal masuk', formatTanggal(karyawan.tanggalMasuk)),
                  _info('Status', karyawan.aktif ? 'Aktif' : 'Diarsipkan'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final skill in karyawan.skills)
                        Chip(label: Text(skill)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: () => _ubahStatus(karyawan),
                    icon: Icon(
                      karyawan.aktif
                          ? Icons.archive_outlined
                          : Icons.unarchive_outlined,
                    ),
                    label: Text(karyawan.aktif ? 'Arsipkan' : 'Pulihkan'),
                  ),
                  const Divider(height: 32),
                  const Text(
                    'Log Aktivitas',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _daftarLog(),
                ],
              ),
      );
    },
  );

  Widget _info(String label, String nilai) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(nilai),
    subtitle: Text(label),
  );

  Widget _daftarLog() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _log,
    builder: (context, snap) {
      if (snap.hasError) {
        return SelectableText('Gagal memuat log: ${snap.error}');
      }
      if (!snap.hasData) return const LinearProgressIndicator();
      if (snap.data!.docs.isEmpty) return const Text('Belum ada aktivitas.');
      return Column(
        children: [
          for (final doc in snap.data!.docs)
            Builder(
              builder: (context) {
                final data = doc.data();
                final waktu = (data['waktu'] as Timestamp?)?.toDate();
                final perubahan = data['perubahan'] as Map?;
                final field = perubahan?.keys.join(', ');
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.history),
                  title: Text(
                    '${data['aksi']} oleh ${data['olehNama'] ?? 'Pengguna'}',
                  ),
                  subtitle: Text(
                    [
                      if (waktu != null) formatTanggal(waktu),
                      if (field != null && field.isNotEmpty) 'field: $field',
                    ].join(' · '),
                  ),
                );
              },
            ),
        ],
      );
    },
  );
}
