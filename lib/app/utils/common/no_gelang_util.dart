/// Nomor gelang anak (lokasi RFID/MIFARE): dari isian layar menjadi nilai yang
/// dikirim ke server.
class NoGelangUtil {
  const NoGelangUtil();

  /// Pemisah '|' dibuang karena server memakainya untuk memisahkan antar anak.
  String bersihkan(String nilai) => nilai.replaceAll('|', '').trim();

  /// Daftar sepanjang [jumlah] tiket playground, urut. Posisi yang belum diisi
  /// tetap menempati tempatnya sebagai string kosong.
  List<String> daftar({required int jumlah, required List<String> nilai}) {
    if (jumlah <= 0) return const [];
    return List.generate(
        jumlah, (i) => i < nilai.length ? bersihkan(nilai[i]) : '');
  }

  /// Posisi tiket (urut per unit) yang punya pendamping. [tiket] = isi keranjang
  /// playground, urut seperti dikirim ke server.
  List<int> posisiBerpendamping(List<({int qty, bool pendamping})> tiket) {
    final hasil = <int>[];
    var posisi = 0;
    for (final t in tiket) {
      for (var i = 0; i < t.qty; i++, posisi++) {
        if (t.pendamping) hasil.add(posisi);
      }
    }
    return hasil;
  }

  /// Satu gelang dipakai dua orang. Isian kosong tidak dihitung.
  bool adaGanda(List<String> nomor) {
    final terisi = nomor
        .map((n) => bersihkan(n).toUpperCase())
        .where((n) => n.isNotEmpty)
        .toList();
    return terisi.toSet().length != terisi.length;
  }
}

NoGelangUtil noGelangUtil = const NoGelangUtil();
