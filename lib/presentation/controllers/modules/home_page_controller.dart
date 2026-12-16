import 'dart:async';

import 'package:jaya_propertiy/app/main/app_route.dart';
import 'package:jaya_propertiy/app/utils/common/app_common.dart';
import 'package:jaya_propertiy/app/utils/common/date_time_util.dart';
import 'package:jaya_propertiy/app/utils/common/kas_util.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/common/session_util.dart';
import 'package:jaya_propertiy/app/utils/constant/date_format_constant.dart';
import 'package:jaya_propertiy/app/utils/constant/string_constant.dart';
import 'package:jaya_propertiy/data/models/menu_item_model.dart';
import 'package:jaya_propertiy/data/services/main_service.dart';
import 'package:jaya_propertiy/domain/entities/auth/user_entity.dart';
import 'package:jaya_propertiy/domain/entities/shift/shift_detail_entity.dart';
import 'package:jaya_propertiy/presentation/components/custom_alert.dart';
import 'package:jaya_propertiy/presentation/components/custom_dialog.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/member/member_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/membership_bundle/membership_bundle_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/print_ticket/print_ticket_detail_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/print_ticket/print_ticket_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/proofofpayment/bukti_pembayaran_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_addon_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_cart_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_lapangan_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_kelas_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_ticket_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_voucher_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/gate/manual_exit_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/gate/take_out_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/setting/setting_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/shift/shift_page_controller.dart';
import 'package:jaya_propertiy/presentation/views/modules/member/member_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/membership_bundle/membership_bundle_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/print_ticket/print_ticket_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/proofofpayment/bukti_pembayaran_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/sale_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jaya_propertiy/presentation/views/modules/gate/manual_exit_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/gate/take_out_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/setting/setting_page.dart';
import 'package:jaya_propertiy/presentation/views/modules/shift/hitung_kas_dialog.dart';
import 'package:jaya_propertiy/presentation/views/modules/shift/shift_page.dart';

class HomePageController extends GetxController {
  HomePageController();
  final _authToken = Get.arguments[argConstant.authToken];

  final _service = MainService();
  final authToken = Get.arguments[argConstant.authToken];

  var isOpenDrawer = false.obs;
  var selectedMenu = 1.obs;
  double widthSidebar = 100;
  var username = "".obs;
  var timeString = RxString('');

  final user = UserEntity().obs;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Label lokasi di topbar.
  ///
  /// User multi-lokasi (punya >1 lokasi hak akses, atau tanpa pembatasan)
  /// menampilkan **nama unit** — mewakili gabungan lokasi. User satu lokasi
  /// tetap menampilkan nama lokasinya. Nama semua lokasi tidak tersedia di sisi
  /// mobile (token hanya membawa id lokasi), jadi nama unit dipakai sebagai
  /// wakilnya.
  String get topbarLocationLabel {
    final allowed = sessionUtil.getAllowedLocationIdList();
    final bool isMultiLocation = allowed.length != 1;
    if (isMultiLocation) {
      return user.value.unitName ?? user.value.locationName ?? '';
    }
    return user.value.locationName ?? '';
  }

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();

    // // For initial Notification
    // notificationUtil.initializeNotification();
    // notificationUtil.requestPermissions();
    // //

    // notificationUtil.selectNotificationStream.stream
    //     .listen((String? payload) async {
    //   logger.safeLog('Payload : $payload');
    //   // if (payload == inboxPayload) {
    //   //   doClickWFIcon();
    //   // }
    // });
    // notificationUtil.didReceiveLocalNotificationStream.stream
    //     .listen((ReceivedNotification receivedNotification) async {
    //   logger.safeLog('Payload : ${receivedNotification.toJson()}');
    // });

    // Logo & sambutan layar pelanggan dimuat di sini, bukan menunggu alur
    // cetak: keterangan lokasi dulu hanya ikut terbawa saat mencetak, sehingga
    // bilah atas layar pelanggan baru berubah setelah kasir kebetulan mencetak.
    common.muatTampilanLayarPelanggan(_authToken);

    // Halaman Penjualan langsung tampil saat masuk, sementara pemeriksaan
    // shift/modal di onSelectedMenu masih menunggu server: controllernya
    // harus sudah terdaftar lebih dulu.
    _daftarkanControllerMenu(1);
    onSelectedMenu(
        MenuItem(id: 1, name: 'Penjualan', icon: Icons.bar_chart_outlined));

    username.value = sessionUtil.getUserName();
    timeString.value = _formatDateTime(DateTime.now());
    Timer.periodic(Duration(seconds: 1), (Timer t) => _getTime());
    getUser();
    _sesuaikanMenuKategori();
    update();
  }

  // @override
  // void onClose() {
  //   notificationUtil.didReceiveLocalNotificationStream.close();
  //   notificationUtil.selectNotificationStream.close();
  //   super.onClose();
  // }

  void toggleDrawer() {
    if (scaffoldKey.currentState?.isDrawerOpen ?? false) {
      scaffoldKey.currentState?.openEndDrawer();
    } else {
      scaffoldKey.currentState?.openDrawer();
    }
  }

  void _getTime() {
    final DateTime now = DateTime.now();
    final String formattedDateTime = _formatDateTime(now);
    timeString.value = formattedDateTime;
    update();
  }

  String _formatDateTime(DateTime dateTime) {
    // return "${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}";
    return '${dateTimeUtil.getFormattedDate(date: dateTime, format: dateFormat.onlyDays)}, ${dateTimeUtil.getFormattedDate(
      date: dateTime,
      format: dateFormat.dateWithoutTime,
    )}';
  }

  void toogleDrawer() {
    isOpenDrawer.value = !isOpenDrawer.value;
    isOpenDrawer.value ? widthSidebar = 300 : widthSidebar = 100;
    update();
  }

  static final List<MenuItem> _semuaMenu = [
    MenuItem(id: 1, name: 'Penjualan', icon: Icons.bar_chart_outlined),
    MenuItem(
        id: 2, name: 'Bukti\nPembayaran', icon: Icons.receipt_long_outlined),
    MenuItem(id: 3, name: 'Cek\nOrder', icon: Icons.confirmation_num_outlined),
    MenuItem(id: 4, name: 'Member', icon: Icons.person),
    MenuItem(id: 10, name: 'Membership\nApps', icon: Icons.card_membership),
    MenuItem(id: 5, name: 'Shift', icon: Icons.confirmation_num_outlined),
    MenuItem(id: 6, name: 'Pengaturan', icon: Icons.settings),
    // Poin 5 & 9 (PRD gate). Ditaruh sebelum Logout supaya tombol keluar tetap
    // paling bawah — kasir terbiasa menekan yang paling bawah untuk logout.
    MenuItem(id: 8, name: 'TakeOut', icon: Icons.logout_outlined),
    MenuItem(
        id: 9, name: 'Keluar\nManual', icon: Icons.door_front_door_outlined),
    MenuItem(id: 7, name: 'Logout', icon: Icons.logout),
  ];

  /// Menu gate (TakeOut & Keluar Manual) hanya dipakai di playground.
  static const _menuKhususPlayground = {8, 9};

  /// Menu Membership Bundle: hanya bila Master Lokasi menyalakan
  /// "Tampilkan Membership Bundle di Kasir" (V184) di salah satu lokasi kasir.
  static const _menuMembershipBundle = 10;

  /// Disembunyikan dulu sampai kategori lokasi terbaca, supaya menu gate tidak
  /// sempat muncul lalu hilang di lokasi non-playground.
  final RxList<MenuItem> menuItems = _semuaMenu
      .where((m) =>
          !_menuKhususPlayground.contains(m.id) &&
          m.id != _menuMembershipBundle)
      .toList()
      .obs;

  /// Menampilkan TakeOut & Keluar Manual hanya bila salah satu lokasi kasir
  /// berkategori Playground (PLGRD). Kalau kategori gagal dimuat, semua menu
  /// ditampilkan supaya kasir playground tidak kehilangan menu gate.
  ///
  /// Menu Membership Bundle sebaliknya tetap tersembunyi bila lokasi gagal
  /// dimuat: menu itu bukan alat kerja wajib kasir, jadi lebih aman tidak muncul
  /// di lokasi yang tidak memakainya.
  Future<void> _sesuaikanMenuKategori() async {
    final Set<String> kategori = {};
    bool gagal = false;
    bool adaBundle = false;
    try {
      for (final locId in sessionUtil.getLocationIdListForQuery()) {
        final hasil = await _service.auth.getInfoMenuLokasi(
          authToken: _authToken,
          locId: locId,
        );
        hasil.fold((l) {
          logger.safeLog('Kategori lokasi $locId gagal dimuat : $l');
          gagal = true;
        }, (r) {
          kategori.addAll(r.kategori);
          if (r.bundleKasir) adaBundle = true;
        });
      }
    } catch (e) {
      logger.safeLog(e);
      gagal = true;
    }
    final adaPlayground =
        gagal || kategori.isEmpty || kategori.contains('PLGRD');
    menuItems.assignAll(_semuaMenu.where((m) {
      if (_menuKhususPlayground.contains(m.id)) return adaPlayground;
      if (m.id == _menuMembershipBundle) return adaBundle;
      return true;
    }));
  }

  Future<void> onSelectedMenu(MenuItem menu) async {
    logger.safeLog('CURR MENU : ${selectedMenu.value}');
    clearMemberMenu();
    bool isValid = true;
    if (menu.id == 1) {
      bool isActiveKasir = await common.shiftActive(_authToken);
      if (!isActiveKasir) {
        isValid = false;
        alert.warning(
          'Shift',
          'Tidak bisa melakukan penjualan, shift sudah berakhir',
        );

        if (selectedMenu.value == 1) {
          _pindahMenu(2);
        }
      }

      // Modal kas diperiksa sesudah shift, bukan sebelumnya: shift yang sudah
      // berakhir tidak perlu ditanyai modal sama sekali.
      if (isValid) {
        isValid = await pastikanModalKasTerisi();
        // Penjualan adalah menu bawaan saat aplikasi dibuka, jadi menolak
        // perpindahan saja tidak cukup — kasir tetap berdiri di layar itu.
        // Dipindahkan ke Bukti Pembayaran, sama seperti saat shift berakhir.
        if (!isValid && selectedMenu.value == 1) {
          _pindahMenu(2);
        }
      }
    }

    if (isValid) {
      if (menu.id == 7) {
        dialog.dialogDelete(
          title: 'LOGOUT',
          msg: 'Apakah anda yakin akan logout?',
          onYes: () async {
            Get.back();
            await logout();
          },
        );
      } else {
        _pindahMenu(menu.id);
      }
    }
  }

  /// Satu-satunya jalan mengganti menu aktif: controllernya didaftarkan dulu,
  /// baru halamannya tampil. Mengubah [selectedMenu] langsung (seperti jalur
  /// "shift berakhir" / "modal belum diisi" dulu) menampilkan halaman yang
  /// controllernya belum ada -> "BuktiPembayaranPageController" not found.
  void _pindahMenu(int menuId) {
    _daftarkanControllerMenu(menuId);
    selectedMenu.value = menuId;
    update();
  }

  /// Daftarkan ulang controller milik menu yang akan aktif.
  ///
  /// Dipanggil hanya di sini, saat kasir benar-benar berpindah menu --
  /// BUKAN dari getter [selectedContent]. Getter itu sebelumnya menjalankan
  /// delete+lazyPut ini setiap kali di-evaluasi, termasuk setiap detik gara-
  /// gara timer jam di [_getTime] yang memanggil [update]. Itu membongkar lalu
  /// membuat ulang controller menu yang SEDANG aktif (mis. ShiftPageController)
  /// tiap detik, sehingga Get.find yang terjadi di tengah proses (mis. sedang
  /// mencetak struk settlement) bisa jatuh ke jendela singkat sesudah delete
  /// tapi sebelum lazyPut berikutnya -> "ShiftPageController" not found.
  void _daftarkanControllerMenu(int menuId) {
    Get.delete<PrintTicketPageController>();
    Get.delete<PrintTicketDetailPageController>();
    Get.delete<ShiftPageController>();
    Get.delete<SettingPageController>();
    Get.delete<MembershipBundlePageController>();
    switch (menuId) {
      case 1:
        Get.lazyPut(() => SalePageController());
        Get.lazyPut(() => SaleTicketPageController());
        Get.lazyPut(() => SaleLapanganPageController());
        Get.lazyPut(() => SaleKelasPageController());
        Get.lazyPut(() => SaleVoucherPageController());
        Get.lazyPut(() => SaleAddonPageController());
        Get.lazyPut(() => SaleCartPageController());
        break;
      case 2:
        Get.lazyPut(() => BuktiPembayaranPageController());
        break;
      case 3:
        Get.lazyPut(() => PrintTicketPageController());
        break;
      case 4:
        Get.lazyPut(() => MemberPageController());
        break;
      case 5:
        Get.lazyPut(() => ShiftPageController());
        break;
      case 6:
        Get.lazyPut(() => SettingPageController());
        break;
      case 8:
        Get.lazyPut(() => TakeOutPageController());
        break;
      case 10:
        Get.lazyPut(() => MembershipBundlePageController());
        break;
      case 9:
        Get.lazyPut(() => ManualExitPageController());
        break;
    }
  }

  /// Memastikan modal kasir sudah diisi sebelum penjualan dibuka.
  ///
  /// Hanya menahan di lokasi yang memang memakai modal kas dan hanya sekali per
  /// shift. Kalau server tidak menjawab, penjualan tetap dibuka: menahan kasir
  /// karena gangguan jaringan jauh lebih merugikan daripada modal yang
  /// tercatat belakangan.
  Future<bool> pastikanModalKasTerisi() async {
    final userId = sessionUtil.getUserName();
    final tanggal = dateTimeUtil.getFormattedDate(
      date: DateTime.now(),
      format: dateFormat.yyyyMMdd,
    );

    ShiftDetailEntity? kas;
    final hasil = await _service.shift.getKas(
      authToken: _authToken,
      shiftDate: tanggal,
      userId: userId,
    );
    hasil.fold(
      (l) => logger.safeLog('MODAL KAS TIDAK TERBACA : $l'),
      (r) => kas = r,
    );
    if (kas == null) return true;

    if (!KasUtil.wajibIsiModal(
      pakaiModalKas: kas!.pakaiModal,
      modalAwal: kas!.modalAwal,
    )) {
      return true;
    }

    final lembar = await tampilkanHitungKas(
      judul: 'Modal Kasir',
      keterangan: 'Hitung uang modal yang diterima di awal shift, '
          'isi jumlah lembar tiap pecahan.',
      labelSimpan: 'Simpan Modal',
    );
    if (lembar == null) {
      alert.warning(
        'Modal Kasir',
        'Isi modal kasir dulu sebelum mulai berjualan.',
      );
      return false;
    }

    var berhasil = false;
    final simpan = await _service.shift.simpanModal(
      authToken: _authToken,
      shiftDate: tanggal,
      userId: userId,
      pecahan: lembar,
    );
    simpan.fold(
      (l) => alert.error('Modal Kasir', l),
      (r) {
        berhasil = true;
        alert.success(
          'Modal Kasir',
          'Modal Rp ${common.currencyFormat(r.modalAwal ?? 0)} tersimpan.',
        );
      },
    );
    return berhasil;
  }

  getUser() async {
    try {
      final result = await _service.auth
          .getUserInformation(authToken: authToken, userId: username.value);

      result.fold((l) {
        logger.safeLog(l);
      }, (r) {
        user.value = r.data!;
      });
      update();
    } catch (e) {
      logger.safeLog(e);
    }
  }

  logout() async {
    try {
      final result = await _service.auth
          .lastLogout(authToken: authToken, userId: username.value);

      result.fold(
        (l) {
          alert.error("Terjadi Kesalahan!", l);
        },
        (r) async {
          await sessionUtil.clear();
          Get.offAllNamed(
            RouteName.loginPage,
          );
          alert.success("Berhasil!", 'Logout Success');
        },
      );
      update();
    } catch (e) {
      logger.safeLog(e);
    }
  }

  /// Hanya memilih widget untuk menu yang sedang aktif. Controllernya sudah
  /// didaftarkan sebelumnya oleh [_daftarkanControllerMenu] saat menu ini
  /// dipilih -- getter ini dipanggil ulang tiap tik jam ([_getTime]), jadi
  /// TIDAK boleh mendaftar ulang (apalagi delete) controller apa pun di sini.
  Widget? get selectedContent {
    switch (selectedMenu.value) {
      case 1:
        return const SalePage();
      case 2:
        return const BuktiPembayaranPage();
      case 3:
        return const PrintTicketPage();
      case 4:
        return const MemberPage();
      case 5:
        return const ShiftPage();
      case 6:
        return const SettingPage();
      case 8:
        return const TakeOutPage();
      case 9:
        return const ManualExitPage();
      case 10:
        return const MembershipBundlePage();
      case 7:
        return null;
      default:
        return common.underConstruction();
    }
  }

  clearMemberMenu() {
    if (Get.isRegistered<MemberPageController>()) {
      final memberController = Get.find<MemberPageController>();
      memberController.clear();
    }
  }
}
