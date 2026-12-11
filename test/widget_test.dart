import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasi_hr/utils/format.dart';
import 'package:aplikasi_hr/widgets/password_strength.dart';

void main() {
  group('validasiPassword', () {
    test('menolak password yang tidak memenuhi syarat', () {
      expect(validasiPassword(null), 'Minimal 8 karakter');
      expect(validasiPassword('Ab1'), 'Minimal 8 karakter');
      expect(validasiPassword('password1'), 'Minimal 1 huruf kapital');
      expect(validasiPassword('Password'), 'Minimal 1 angka');
    });

    test('menerima password yang memenuhi syarat', () {
      expect(validasiPassword('Password1'), isNull);
    });
  });

  group('skorPassword', () {
    test('menghitung indikator kekuatan password', () {
      expect(skorPassword('abc'), 0);
      expect(skorPassword('Password1'), 3);
      expect(skorPassword('Password1!'), 4);
    });
  });

  group('format', () {
    test('memformat angka sebagai rupiah', () {
      expect(formatRupiah(5000000), 'Rp 5.000.000');
      expect(formatRupiah(0), 'Rp 0');
    });

    test('memformat tanggal dengan dua digit hari dan bulan', () {
      expect(formatTanggal(DateTime(2026, 1, 5)), '05/01/2026');
    });
  });
}
