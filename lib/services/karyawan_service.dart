import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/karyawan.dart';

class KaryawanException implements Exception {
  const KaryawanException(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

class KaryawanService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ref =>
      _db.collection('karyawan');
  DocumentReference<Map<String, dynamic>> get _statistik =>
      _db.collection('statistik').doc('divisi');

  Stream<List<Karyawan>> streamKaryawan({
    required bool aktif,
    String? divisi,
    String cari = '',
  }) {
    Query<Map<String, dynamic>> query = _ref.where('aktif', isEqualTo: aktif);
    if (divisi != null) query = query.where('divisi', isEqualTo: divisi);
    query = query.orderBy('namaLower');
    final kata = cari.trim().toLowerCase();
    if (kata.isNotEmpty) query = query.startAt([kata]).endAt(['$kata\uf8ff']);
    return query
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(Karyawan.fromDoc).toList());
  }

  Stream<Karyawan?> streamSatu(String nik) => _ref
      .doc(nik)
      .snapshots()
      .map((doc) => doc.exists ? Karyawan.fromDoc(doc) : null);

  Stream<QuerySnapshot<Map<String, dynamic>>> streamLog(String nik) => _ref
      .doc(nik)
      .collection('log_aktivitas')
      .orderBy('waktu', descending: true)
      .limit(30)
      .snapshots();

  Stream<Map<String, int>> streamStatistik() =>
      _statistik.snapshots().map((doc) {
        final data = doc.data()?['jumlah'] as Map<String, dynamic>? ?? {};
        return data.map((key, value) => MapEntry(key, (value as num).toInt()));
      });

  Future<void> tambah(Karyawan karyawan) async {
    final docRef = _ref.doc(karyawan.nik);
    try {
      await _db.runTransaction((transaction) async {
        final existing = await transaction.get(docRef);
        if (existing.exists) {
          throw const KaryawanException('NIK sudah terdaftar');
        }
        transaction.set(docRef, {
          ...karyawan.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(
          _statistik,
          _deltaDivisi({karyawan.divisi: 1}),
          SetOptions(merge: true),
        );
        transaction.set(
          docRef.collection('log_aktivitas').doc(),
          _log('dibuat', {}),
        );
      });
    } on FirebaseException catch (e) {
      throw KaryawanException(_pesanError(e));
    }
  }

  Future<void> ubah(Karyawan lama, Karyawan baru) async {
    final perubahan = _bandingkan(lama, baru);
    if (perubahan.isEmpty) return;
    final docRef = _ref.doc(lama.nik);
    final batch = _db.batch()
      ..update(docRef, {
        ...baru.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    if (lama.divisi != baru.divisi && baru.aktif) {
      batch.set(
        _statistik,
        _deltaDivisi({lama.divisi: -1, baru.divisi: 1}),
        SetOptions(merge: true),
      );
    }
    batch.set(
      docRef.collection('log_aktivitas').doc(),
      _log('diubah', perubahan),
    );
    await _jalankanBatch(batch);
  }

  Future<void> arsipkan(Karyawan karyawan) =>
      _ubahStatus(karyawan, aktif: false);
  Future<void> pulihkan(Karyawan karyawan) =>
      _ubahStatus(karyawan, aktif: true);

  Future<void> _ubahStatus(Karyawan karyawan, {required bool aktif}) async {
    if (karyawan.aktif == aktif) return;
    final docRef = _ref.doc(karyawan.nik);
    final batch = _db.batch()
      ..update(docRef, {
        'aktif': aktif,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(
        _statistik,
        _deltaDivisi({karyawan.divisi: aktif ? 1 : -1}),
        SetOptions(merge: true),
      )
      ..set(
        docRef.collection('log_aktivitas').doc(),
        _log(aktif ? 'dipulihkan' : 'diarsipkan', {}),
      );
    await _jalankanBatch(batch);
  }

  Future<void> _jalankanBatch(WriteBatch batch) async {
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw KaryawanException(_pesanError(e));
    }
  }

  Map<String, dynamic> _deltaDivisi(Map<String, int> delta) => {
    'jumlah': {
      for (final entry in delta.entries)
        entry.key: FieldValue.increment(entry.value),
    },
  };

  Map<String, dynamic> _log(String aksi, Map<String, dynamic> perubahan) {
    final user = FirebaseAuth.instance.currentUser;
    return {
      'aksi': aksi,
      'perubahan': perubahan,
      'olehUid': user?.uid,
      'olehNama': user?.displayName ?? user?.email ?? 'Pengguna',
      'waktu': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _bandingkan(Karyawan lama, Karyawan baru) {
    final before = lama.toMap();
    final after = baru.toMap();
    final output = <String, dynamic>{};
    for (final key in after.keys) {
      if (key == 'namaLower') continue;
      final oldValue = before[key];
      final newValue = after[key];
      final same = oldValue is List && newValue is List
          ? listEquals(oldValue, newValue)
          : '$oldValue' == '$newValue';
      if (!same) output[key] = {'dari': '$oldValue', 'ke': '$newValue'};
    }
    return output;
  }

  String _pesanError(FirebaseException error) {
    if (error.code == 'permission-denied') {
      return 'Akses ditolak. Pastikan aturan Firestore sudah diterbitkan.';
    }
    if (error.code == 'failed-precondition') {
      return 'Query memerlukan index Firestore. Buka tautan index pada pesan error.';
    }
    return error.message ?? 'Operasi Firestore gagal (${error.code}).';
  }
}
