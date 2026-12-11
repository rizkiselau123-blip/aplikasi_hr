String formatTanggal(DateTime tanggal) =>
    '${tanggal.day.toString().padLeft(2, '0')}/'
    '${tanggal.month.toString().padLeft(2, '0')}/${tanggal.year}';

String formatRupiah(int nilai) {
  final angka = nilai.toString();
  final hasil = StringBuffer('Rp ');
  for (var i = 0; i < angka.length; i++) {
    if (i > 0 && (angka.length - i) % 3 == 0) hasil.write('.');
    hasil.write(angka[i]);
  }
  return hasil.toString();
}
