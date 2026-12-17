import 'package:flutter_test/flutter_test.dart';
import 'package:jaya_propertiy/app/utils/common/no_gelang_util.dart';
import 'package:jaya_propertiy/domain/entities/auth/user_entity.dart';

void main() {
  test('hanya RFID dan MIFARE yang meminta nomor gelang', () {
    final user = UserEntity.empty();
    for (final jenis in ['RFID', 'MIFARE', ' mifare ']) {
      user.locationTicketCodeType = jenis;
      expect(user.pakaiKartuGelang, isTrue, reason: jenis);
    }
    for (final jenis in [null, '', 'QR', 'BARCODE']) {
      user.locationTicketCodeType = jenis;
      expect(user.pakaiKartuGelang, isFalse, reason: '$jenis');
    }
  });

  test('daftar sejajar dengan jumlah tiket', () {
    expect(noGelangUtil.daftar(jumlah: 3, nilai: [' A1 ', 'B|2']),
        ['A1', 'B2', '']);
    expect(noGelangUtil.daftar(jumlah: 1, nilai: ['A', 'B']), ['A']);
    expect(noGelangUtil.daftar(jumlah: 0, nilai: ['A']), isEmpty);
  });

  test('posisi pendamping mengikuti urutan tiket per unit', () {
    expect(
      noGelangUtil.posisiBerpendamping([
        (qty: 2, pendamping: true),
        (qty: 1, pendamping: false),
        (qty: 1, pendamping: true),
      ]),
      [0, 1, 3],
    );
    expect(noGelangUtil.posisiBerpendamping([(qty: 2, pendamping: false)]),
        isEmpty);
  });

  test('gelang ganda terdeteksi, isian kosong diabaikan', () {
    expect(noGelangUtil.adaGanda(['04a1', '04A1']), isTrue);
    expect(noGelangUtil.adaGanda(['', '', '123']), isFalse);
  });
}
