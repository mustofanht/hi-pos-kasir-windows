import 'dart:io';

import 'package:jaya_propertiy/app/utils/common/layar_pelanggan_jarak_jauh.dart';
import 'package:jaya_propertiy/app/utils/common/layar_pelanggan_windows.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:presentation_displays/display.dart';
import 'package:presentation_displays/displays_manager.dart';

class DisplayUtil {
  DisplayManager displayManager = DisplayManager();
  List<Display?> displays = [];

  /// Layar kedua versi Android (Presentation API).
  ///
  /// Plugin `presentation_displays` hanya punya implementasi Android. Di
  /// Windows layar pelanggan adalah jendela kedua aplikasi — lihat
  /// [LayarPelangganWindows] — jadi seluruh jalur Presentation dilewati, bukan
  /// dibiarkan melempar MissingPluginException dari layar splash.
  bool get _pakaiPresentation => Platform.isAndroid;

  /// Apakah dialog "Menunggu Pembayaran" di layar kasir ikut menampilkan QR.
  ///
  /// Android: hanya bila tidak ada layar kedua (tab satu layar). Windows:
  /// selalu — [displays] di sana selalu kosong karena layar pelanggan berupa
  /// jendela terpisah, dan kasir tetap perlu melihat QR seperti di tab.
  bool get tampilkanQrDiKasir => Platform.isWindows || displays.length == 1;

  getDisplay() async {
    if (!_pakaiPresentation) return;
    final values = await displayManager.getDisplays();
    displays.clear();
    displays.addAll(values!);
  }

  // hideDisplay(int? displayId) {
  //   if (displayId != null) {
  //     for (final display in displays) {
  //       if (display?.displayId == displayId) {
  //         displayManager.hideSecondaryDisplay(displayId: displayId);
  //       }
  //     }
  //   }
  // }

  showDisplay(String? displayId) {
    if (!_pakaiPresentation) return;
    if (displayId != null) {
      for (final display in displays) {
        if (display?.a == displayId) {
          displayManager.showSecondaryDisplay(
              displayId: displayId, routerName: "presentation");
        }
      }
    }
  }

  /// Kunci muatan yang hanya boleh sampai ke layar kedua di perangkat ini.
  static const String kunciRahasia = 'authToken';

  /// Salinan kiriman tanpa [kunciRahasia], untuk diteruskan lewat server.
  Object? _tanpaRahasia(Object? data) {
    if (data is Map && data['value'] is Map && (data['value'] as Map).containsKey(kunciRahasia)) {
      final value = Map<dynamic, dynamic>.from(data['value'] as Map)..remove(kunciRahasia);
      return {...data, 'value': value};
    }
    return data;
  }

  transferData(Object? data) async {
    // Layar pelanggan di perangkat terpisah (V165) menerima kiriman yang sama,
    // di samping layar kedua bila ada. Tidak ditunggu: jaringan yang lambat
    // tidak boleh menahan kasir.
    layarPelangganKasir.kirim(_tanpaRahasia(data));
    if (Platform.isWindows) {
      await layarPelangganWindows.kirim(data);
      return;
    }
    if (!_pakaiPresentation) return;
    await displayManager
        .transferDataToPresentation(data)!
        .then((value) => logger.safeLog('Send To Second Display : ${value}'))
        .onError((error, stackTrace) =>
            logger.safeLog('Erros Send to second display : ${error}'));
  }

  displayCustomer(Object? val) async {
    if (Platform.isWindows) {
      // Jendela pelanggan dibuka dari menu Setting (atau otomatis saat aplikasi
      // dijalankan); di sini cukup mengirimkan keadaan terakhirnya.
      layarPelangganKasir.kirim(_tanpaRahasia(val));
      await layarPelangganWindows.kirim(val);
      return;
    }
    if (!_pakaiPresentation) return;
    await getDisplay();
    logger.safeLog('list display : ${displays}');
    if (displays.isNotEmpty) {
      for (var element in displays) {
        String? id = element?.a;
        if (id != null) {
          logger.safeLog('Display ID : ${id}');
          logger.safeLog('Display NAME : ${element?.d}');
          if (int.parse(id) != 0) {
            // await hideDisplay(id);
            await showDisplay(id);
            await transferData(val);
          }
        } else {
          logger.safeLog('ID DISPLAY NULL');
        }
      }
    }
  }

  updateSecondDisplay(Object val) async {
    // await displayCustomer(val);
    // logger.safeLog('TEST ${displayManager.connectedDisplaysChangedStream}');
    logger.safeLog('Value To Second Display :${val}');
    await transferData(val);
  }
}

DisplayUtil displayUtil = DisplayUtil();
