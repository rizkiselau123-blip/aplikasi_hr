import 'package:flutter/material.dart';

import '../../models/karyawan.dart';
import '../../services/karyawan_service.dart';
import '../../utils/format.dart';

class FormKaryawanPage extends StatefulWidget {
  const FormKaryawanPage({super.key, this.karyawan});
  final Karyawan? karyawan;
  @override
  State<FormKaryawanPage> createState() => _FormKaryawanPageState();
}

class _FormKaryawanPageState extends State<FormKaryawanPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = KaryawanService();
  late final _nikC = TextEditingController(text: widget.karyawan?.nik);
  late final _namaC = TextEditingController(text: widget.karyawan?.nama);
  late final _gajiC = TextEditingController(
    text: widget.karyawan?.gajiPokok.toString(),
  );
  final _skillC = TextEditingController();
  late String? _divisi = widget.karyawan?.divisi;
  late DateTime _tanggalMasuk = widget.karyawan?.tanggalMasuk ?? DateTime.now();
  late final List<String> _skills = [...?widget.karyawan?.skills];
  bool _menyimpan = false;

  bool get _modeEdit => widget.karyawan != null;

  @override
  void dispose() {
    _nikC.dispose();
    _namaC.dispose();
    _gajiC.dispose();
    _skillC.dispose();
    super.dispose();
  }

  void _tambahSkill() {
    final skill = _skillC.text.trim();
    if (skill.isEmpty || _skills.contains(skill)) return;
    setState(() {
      _skills.add(skill);
      _skillC.clear();
    });
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalMasuk,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (hasil != null && mounted) setState(() => _tanggalMasuk = hasil);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    final data = Karyawan(
      nik: _nikC.text.trim().toUpperCase(),
      nama: _namaC.text.trim(),
      divisi: _divisi!,
      gajiPokok: int.parse(_gajiC.text),
      aktif: widget.karyawan?.aktif ?? true,
      tanggalMasuk: _tanggalMasuk,
      skills: List.unmodifiable(_skills),
    );
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_modeEdit) {
        await _service.ubah(widget.karyawan!, data);
      } else {
        await _service.tambah(data);
      }
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(_modeEdit ? 'Data diperbarui' : 'Karyawan ditambahkan'),
        ),
      );
    } on KaryawanException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(e.pesan), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const jarak = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeEdit ? 'Edit Karyawan' : 'Tambah Karyawan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nikC,
              enabled: !_modeEdit,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'NIK',
                helperText: 'Format: ENG-001',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  RegExp(r'^[A-Za-z]{2,4}-[0-9]{3,}$').hasMatch(value ?? '')
                  ? null
                  : 'Format NIK tidak valid',
            ),
            jarak,
            TextFormField(
              controller: _namaC,
              decoration: const InputDecoration(
                labelText: 'Nama lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().length < 3)
                  ? 'Minimal 3 karakter'
                  : null,
            ),
            jarak,
            DropdownButtonFormField<String>(
              initialValue: _divisi,
              decoration: const InputDecoration(
                labelText: 'Divisi',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final divisi in daftarDivisi)
                  DropdownMenuItem(value: divisi, child: Text(divisi)),
              ],
              onChanged: (value) => setState(() => _divisi = value),
              validator: (value) => value == null ? 'Pilih divisi' : null,
            ),
            jarak,
            TextFormField(
              controller: _gajiC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Gaji pokok',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                  ? 'Masukkan angka lebih dari 0'
                  : null,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text('Tanggal masuk: ${formatTanggal(_tanggalMasuk)}'),
              onTap: _pilihTanggal,
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _skillC,
                    decoration: const InputDecoration(
                      labelText: 'Tambah skill',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _tambahSkill(),
                  ),
                ),
                IconButton(
                  tooltip: 'Tambah skill',
                  icon: const Icon(Icons.add),
                  onPressed: _tambahSkill,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final skill in _skills)
                  InputChip(
                    label: Text(skill),
                    onDeleted: () => setState(() => _skills.remove(skill)),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: const Icon(Icons.save),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
