import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:get/get.dart';
import 'package:either_dart/either.dart';
import 'package:jaya_propertiy/app/utils/common/app_common.dart';
import 'package:jaya_propertiy/app/utils/common/date_time_util.dart';
import 'package:jaya_propertiy/app/utils/common/display_util.dart';
import 'package:jaya_propertiy/app/utils/common/generate_member_print_util.dart';
import 'package:jaya_propertiy/app/utils/common/gelang_util.dart';
import 'package:jaya_propertiy/app/utils/common/generate_print_util.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/common/printer_util.dart';
import 'package:jaya_propertiy/app/utils/common/qr_tiket_util.dart';
import 'package:jaya_propertiy/app/utils/common/session_util.dart';
import 'package:jaya_propertiy/app/utils/constant/date_format_constant.dart';
import 'package:jaya_propertiy/app/utils/constant/string_constant.dart';
import 'package:jaya_propertiy/data/models/customer/customer_display_model.dart';
import 'package:jaya_propertiy/data/models/customer/customer_payment_model.dart';
import 'package:jaya_propertiy/data/models/order/order_member_model.dart';
import 'package:jaya_propertiy/data/models/order/order_model.dart';
import 'package:jaya_propertiy/data/services/main_service.dart';
import 'package:jaya_propertiy/domain/entities/auth/auth_token.dart';
import 'package:jaya_propertiy/domain/entities/auth/user_entity.dart';
import 'package:jaya_propertiy/domain/entities/order/response_create_ticket_no_entity.dart';
import 'package:jaya_propertiy/domain/entities/sale/ticket_entity.dart';
import 'package:jaya_propertiy/presentation/components/custom_alert.dart';
import 'package:jaya_propertiy/presentation/components/custom_dialog.dart';
import 'package:jaya_propertiy/presentation/components/custom_loading.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/member/cart_member_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/member/member_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_cart_page_controller.dart';

/// Penutup sebuah transaksi: tutup semua dialog/halaman yang masih menumpuk
/// sehingga kasir kembali ke menu utama.
///
/// Dipakai di keempat titik akhir transaksi (penjualan & pendaftaran member,
/// masing-masing lewat jalur cetak maupun "Pesanan Baru"). Sebelumnya tiap
/// titik hanya memanggil `Get.back()` — itu cuma menutup dialog loading
/// terakhir, sehingga sisa dialog/halaman bisa tertinggal di layar.
///
/// JANGAN memakai `Get.offAllNamed(RouteName.homePage)` di sini.
///
/// HomePage adalah route DASAR dan modul penjualan hidup di dalamnya
/// (`HomePageController.selectedContent`), bukan sebagai route tersendiri.
/// Membuang route-nya ikut membuang SalePageController & SaleCartPageController
/// (dan seluruh state tab Sale beserta TabController-nya), lalu dibuat ulang
/// dari nol — mahal dan tidak perlu dibanding sekadar membersihkan tumpukan
/// dialog/halaman di atasnya.
///
/// (Sampai 29 Okt 2026 ada bug tambahan di titik ini: GetBuilder pembungkus
/// `sale_page.dart`/`sale_cart_page.dart` mendaftarkan controller dengan tag
/// yang salah pasang (beda dari registrasi tanpa-tag di `home_page_controller`),
/// sehingga `Get.delete` milik GetBuilder itu bisa membuang instance yang masih
/// dipakai bagian lain — pernah membuat panel order tampak kosong, lalu
/// menyebabkan crash "TextEditingController used after being disposed" begitu
/// kotak pencarian Tiket/Item ditambahkan. Tag-nya sudah dihapus di seluruh
/// `GetBuilder(init: controller, ...)` modul Sale, jadi akar masalahnya
/// sudah tidak ada — tapi `Get.until` di bawah ini tetap pilihan yang benar
/// terlepas dari itu.)
///
/// `Get.until(route.isFirst)` cukup: seluruh dialog dan halaman yang menumpuk
/// ditutup sampai kembali ke HomePage, tanpa menghidupkan ulang controller.
/// Reset isi layarnya sendiri sudah dikerjakan `clearCartOrder()`, yang
/// mengembalikan `openPayment` ke false dan memuat ulang daftar tiket.
void _selesaiKeMenuUtama() {
  Get.until((route) => route.isFirst);
}

class OrderUtil {
  final _service = MainService();
  DisplayUtil displayUtil = DisplayUtil();

  showPaymentSuccessAlert(
    AuthToken authToken,
    OrderModel body,
    Rxn<String>? orderNo,
  ) async {
    await _createTicket(authToken, body, orderNo, 'P');
    // Satu-satunya tempat yang dilalui SEMUA penjualan yang berhasil — QRIS
    // maupun EDC/tunai. Survei dipicu dari sini supaya tidak bergantung pada
    // jalur pembayaran mana yang dipakai.
    mintaSurvei(orderNo?.value);
    dialog.paymentQrSuccess(
      title: 'Success Pembayaran Telah Berhasil',
      msg: 'Terimakasih telah menggunakan layanan pembayaran kami.',
      onSendProofOfPayment: () async {
        Get.back();
        loading.popUpLoading();
        await Future.delayed(const Duration(seconds: 1), () {});
        Get.back();
        await _handleSendProofOfPayment(authToken, body, orderNo?.value ?? '');
      },
      onPrint: () async {
        // Cukup salah satu printer ada. Dulu seluruh alur cetak digantungkan
        // pada printer struk, sehingga printer struk yang belum tercolok ikut
        // mematikan cetak gelang — padahal keduanya perangkat terpisah.
        if (printerUtil.currPrinter != null || printerUtil.punyaPrinterGelang) {
          Get.back();
          loading.popUpLoading();
          await Future.delayed(const Duration(seconds: 1), () {});
          Get.back();
          await _handleOnPrintOrder(authToken, body, orderNo);
        } else {
          alert.error('Error', 'please check connection printer');
          printerUtil.connectPrinter();
        }
      },
    );
  }

  _handleSendProofOfPayment(
    AuthToken authToken,
    OrderModel body,
    String orderNo,
  ) {
    logger.safeLog('_handleSendProofOfPayment ');
    dialog.paymentSendProofOfPayment(
      title: 'Pembayaran Berhasil',
      orderEmailValue: body.orderEmail != ' ' ? body.orderEmail : null,
      orderNoWaValue:
          body.orderPhoneNumber != ' ' ? body.orderPhoneNumber : null,
      // orderNoWaValue: body.orderPhoneNumber,
      onSendEmail: (val) async {
        loading.popUpLoading();
        logger.safeLog('_handleSendProofOfPayment Email : $val');
        try {
          var result = await _service.message.sendEmail(
            authToken: authToken,
            orderNo: orderNo,
            mailTo: val,
            message: 'Thanks For Order ${body.orderReffno}',
          );
          result.fold(
            (left) {
              if (Get.isDialogOpen == true) Get.back();
              alert.error('Error', left);
            },
            (right) {
              if (Get.isDialogOpen == true) Get.back();
              alert.success('Success', 'Send Email Sucess');
            },
          );
        } catch (e) {
          if (Get.isDialogOpen == true) Get.back();
          alert.error('Error', 'Send Email Internal Server Error');
        }
      },
      onSendWa: (val) async {
        loading.popUpLoading();
        logger.safeLog('_handleSendProofOfPayment WA : $val');
        try {
          var result = await _service.message.sendWa(
            authToken: authToken,
            orderNo: orderNo,
            phoneNumber: int.parse(val),
            message: 'Thanks For Order ${body.orderReffno}',
          );
          result.fold(
            (left) {
              if (Get.isDialogOpen == true) Get.back();
              alert.error('Error', left);
            },
            (right) {
              if (Get.isDialogOpen == true) Get.back();
              alert.success('Success', 'Send Wa Sucess');
            },
          );
        } catch (e) {
          if (Get.isDialogOpen == true) Get.back();
          alert.error('Error', 'Send Wa Internal Server Error');
        }
      },
      onNewOrder: _handleNewOrder,
    );
  }

  _handleNewOrder() async {
    Get.back();
    loading.popUpLoading();
    await Future.delayed(const Duration(seconds: 1), () {});
    await orderUtil.doRefreshCustomerDisplay(paymentMethod: PaymentMethod.QRIS);
    await orderUtil.clearOrder();
    _selesaiKeMenuUtama();
  }

  _handleOnPrintOrder(
    AuthToken authToken,
    OrderModel body,
    Rxn<String>? orderNo,
  ) async {
    await _createTicket(authToken, body, orderNo, 'C');
    logger.safeLog('TEST : ${body.toJson()}');

    logger.safeLog('LIST PRINTER : ${printerUtil.currPrinter}');
    printerUtil.connectPrinter();
    if (printerUtil.currPrinter != null || printerUtil.punyaPrinterGelang) {
      String locationName = "";
      String kasirName = "";
      UserEntity? user = await common.getUser(
        authToken: authToken,
      );
      if (user != null) {
        locationName = user.locationName!;
      }
      kasirName = sessionUtil.getUserName();

      List<int> data = [];
      data = await generatePrintUtil.dataPaymentTiketPrint(
        locationName: locationName,
        locationAddress: user?.locationAddress,
        locationPhone: user?.locationPhone,
        kasirName: kasirName,
        paperSize: PaperSize.mm80,
        body: body,
        // Transaksi baru yang ada uang tunainya: laci kasir dibuka bersamaan
        // dengan struk. QRIS/EDC/VA tidak membuka laci.
        bukaLaci: body.adaTunai,
      );
      // Berapa tiket yang QR-nya bergantung pada printer struk. Dipakai di
      // bawah untuk membedakan "tidak ada yang perlu dicetak di struk" dari
      // "ada QR yang kehilangan tujuan".
      var jumlahKeStruk = 0;
      if (body.listCreateTicket != null) {
        // E-tiket booking lapangan TIDAK dicetak QR gate-nya (booking lapangan
        // tidak perlu QR). Dikenali dari nama tiket = nama court pada struk.
        final lapanganNames = <String>{
          for (final l in (body.lapanganPrintLines ?? []))
            if (l.addOn?.productName != null) l.addOn!.productName!
        };
        // Tiket yang disetup Tanpa Scan tidak dicetak sama sekali — tidak
        // sebagai gelang, tidak pula sebagai kertas QR. Tiket yang tidak pernah
        // dipindai tidak membutuhkan keduanya, dan gelang yang tetap keluar
        // hanya menghabiskan pita. Disaring sebelum cetak gelang supaya
        // keputusannya hanya ada di satu tempat.
        final namaTanpaScan = await _namaTiketTanpaScan(authToken, body);
        final ticketsToPrint = QrTiketUtil.perluDicetak(
          body.listCreateTicket!
              .where((e) => !lapanganNames.contains(e.ticketName))
              .toList(),
          namaTanpaScan,
        );

        // Hanya tiket playground yang dicetak sebagai gelang. Kategorinya
        // diambil dari keranjang, tempat entitas tiketnya masih utuh; balasan
        // pembuatan tiket hanya membawa namanya.
        final namaPlayground = <String>{
          for (final t in body.listTicket)
            if (t.ticket?.isPlayground == true && t.ticket?.ticketName != null)
              t.ticket!.ticketName!
        };

        // Sisanya — kolam renang, kelas, dan lain-lain — QR-nya tetap keluar di
        // kertas struk seperti sebelumnya. Begitu juga bila printer gelang belum
        // diatur atau cetaknya gagal.
        final hasilGelang = await gelangUtil.cetak(
          ticketsToPrint,
          namaPlayground: namaPlayground,
          lokasi: locationName,
          pembeli: body.orderName,
          // Sumber yang sama dengan waktu di kertas struk, supaya keduanya tidak
          // pernah berbeda di tangan pelanggan.
          waktu: body.paymentDate ?? DateTime.now(),
          barcode: user?.gelangPakaiBarcode ?? false,
        );

        final tiketDiStruk = hasilGelang.keStruk;
        jumlahKeStruk = tiketDiStruk.length;
        int count = 1;
        int totalPak = tiketDiStruk.length;
        String reffNo = body.orderReffno ?? '';
        for (var element in tiketDiStruk) {
          // String reffNo = element.ticketNo ?? '';
          List<int> dataPrint = await generatePrintUtil.dataGatePrint(
            locationName: locationName,
            paperSize: PaperSize.mm80,
            orderNo: body.orderNumber ?? '',
            reffNo: reffNo,
            pakOf: count,
            pakTotal: totalPak,
            qrCode: element.ticketNo!,
            // expiredAt: dateTimeUtil.now(format: dateFormat.dateDDMMMMYYYY),
            // ticketActiveDateLocal diutamakan — sudah diformat backend ke
            // zona waktu LOKASI tiket, bukan zona device kasir.
            expiredAt: dateTimeUtil.getFormattedDate(
              date: element.ticketActiveDateLocal != null
                  ? dateTimeUtil
                      .parseLocalFormatted(element.ticketActiveDateLocal!)
                  : element.ticketActiveDate!.toLocal(),
              format: dateFormat.dateDDMMMMYYYY,
            ),
            ticketName: element.ticketName,
            isCompanion: element.isCompanion, // Pass flag pendamping
            paymentDate: body.paymentDate ?? DateTime.now(),
            namaPembeli: body.orderName,
            barcode: user?.tiketPakaiBarcode ?? false,
          );
          data.addAll(dataPrint);
          count++;
        }
      }

      Get.back();
      loading.popUpLoading();
      if (printerUtil.currPrinter != null) {
        await printerUtil.print(printerUtil.currPrinter!, data);
      } else if (jumlahKeStruk == 0) {
        // Tidak ada printer struk, dan memang tidak ada QR yang harus keluar di
        // sana — semuanya sudah jadi gelang. Diam saja; ini keadaan yang wajar
        // saat mengkalibrasi printer gelang sebelum printer struk terpasang.
        logger.safeLog('CETAK : printer struk tidak ada, struk dilewati');
      } else {
        // Ada QR yang seharusnya keluar di struk tapi tidak punya tujuan.
        // Pelanggan akan pulang tanpa tiket untuk tiket-tiket itu.
        alert.warning('Struk Tidak Tercetak',
            '$jumlahKeStruk tiket seharusnya dicetak QR-nya di struk, '
            'tapi printer struk belum terpasang.');
      }
      await doRefreshCustomerDisplay(
        paymentMethod: PaymentMethod.QRIS,
      );
      await clearOrder();
      _selesaiKeMenuUtama();
    } else {
      alert.error('Error', 'please check connection printer');
      printerUtil.connectPrinter();
    }
  }

  /// Nama tiket yang disetup **Tanpa Scan**, dari keranjang **dan** dari setup
  /// terbaru di server.
  ///
  /// Keranjang saja tidak cukup. Entitas tiket di keranjang berasal dari daftar
  /// tiket yang dimuat saat kasir membuka halaman penjualan — bisa jauh lebih
  /// awal daripada perubahan setupnya, dan pada sebagian jalur pembayaran
  /// entitas itu bahkan tidak ikut terbawa sampai ke pencetakan. Setup dibaca
  /// ulang di sini supaya yang menentukan adalah keadaan saat kertas dicetak.
  ///
  /// Gagal membaca setup berarti hanya keranjang yang dipakai: lebih baik ada
  /// tiket tercetak yang sebenarnya tidak perlu daripada pelanggan pulang tanpa
  /// tiket yang dibutuhkan.
  Future<Set<String>> _namaTiketTanpaScan(
      AuthToken authToken, OrderModel body) async {
    final nama = QrTiketUtil.namaTanpaScan(body.listTicket.map((e) => e.ticket));
    try {
      final result = await _service.sale.ticketService.getAll(
        authToken: authToken,
        paramsFilter: {
          'page': '0',
          'size': '1000',
          'flMobile': 'Y',
          'locationId': sessionUtil.getLocationIdsQueryParam(),
        },
      );
      result.fold(
        (l) => logger.safeLog('TANPA SCAN: setup tiket tidak terbaca - $l'),
        (r) => nama.addAll(QrTiketUtil.namaTanpaScan(r.data ?? <TicketEntity>[])),
      );
    } catch (e) {
      logger.safeLog('TANPA SCAN: setup tiket tidak terbaca - $e');
    }
    logger.safeLog('TANPA SCAN: ${nama.length} tiket tidak dicetak QR-nya $nama');
    return nama;
  }

  Future<void> _createTicket(AuthToken authToken, OrderModel body,
      Rxn<String>? orderNo, String status) async {
    if (orderNo?.value != null) {
      List<ResponseCreateTicketNoEntity> listCreateTicket =
          await createTicketNo(
        authToken,
        orderNo!.value!,
        status,
      );
      body.paymentDate = DateTime.now();
      body.orderNumber = orderNo.value ?? '';
      body.listCreateTicket = listCreateTicket;
    }
  }

  Future<List<ResponseCreateTicketNoEntity>> createTicketNo(
      AuthToken authToken, String orderNo, String status) async {
    try {
      List<ResponseCreateTicketNoEntity> dataList = [];
      var result = await _service.order.orderService.createTicketNo(
          authToken: authToken, reffNo: orderNo, status: status);

      result.fold(
        (l) {
          logger.safeLog(l);
          logger.safeLog('Create Ticket No Error 1');
          alert.error('Error', 'Terjadi Kesalahan!');
        },
        (r) {
          logger.safeLog('Create Ticket No Success');
          logger.safeLog(r);
          dataList = r;
        },
      );
      return dataList;
    } catch (e) {
      logger.safeLog('Create Ticket No Error 2');
      logger.safeLog(e.toString());
      return [];
    }
  }

  /// Jeda sebelum survei muncul, dihitung sejak kasir menekan cetak.
  ///
  /// Tanpa jeda, survei muncul tepat saat kasir masih menyerahkan struk dan
  /// kembalian — pelanggan belum memandang layar, lalu layarnya keburu
  /// tergantikan keranjang transaksi berikutnya. Lima detik memberi jeda
  /// menyerahkan uang dulu. Permintaan outlet, 25 September 2026.
  static const Duration jedaSurvei = Duration(seconds: 5);

  /// Minta layar pelanggan menampilkan survei kepuasan.
  ///
  /// Sengaja tidak ditunggu: kasir tidak boleh menunggu lima detik hanya untuk
  /// bisa melanjutkan transaksi berikutnya.
  String? _namaKasir() {
    try {
      return sessionUtil.getUserName();
    } catch (_) {
      return null;
    }
  }

  /// Token & lokasi sesi kasir, untuk layar pelanggan extend.
  Map<String, dynamic> _kredensialSurvei() {
    try {
      return {
        DisplayUtil.kunciRahasia: sessionUtil.getToken().token,
        'locationId': sessionUtil.getLocationId(),
      };
    } catch (e) {
      logger.safeLog('SURVEI kredensial sesi tidak terbaca : $e');
      return {};
    }
  }

  void mintaSurvei(String? orderNo) {
    Future.delayed(jedaSurvei, () {
      displayUtil.updateSecondDisplay(
        CustomerDisplay(
          key: CustomerDisplayAction.SURVEY,
          value: {
            'orderNo': orderNo,
            // Tablet layar pelanggan terpisah tidak punya sesi kasir.
            'cashier': _namaKasir(),
            ..._kredensialSurvei(),
          },
        ).toJson(),
      );
    });
  }

  doRefreshCustomerDisplay({required String paymentMethod}) {
    displayUtil.updateSecondDisplay(
      CustomerDisplay(
        key: CustomerDisplayAction.PAYMENT,
        value: CustomerPayment(
          type: paymentMethod,
          isSuccess: false,
        ).toJson(),
      ).toJson(),
    );
  }

  clearOrder() {
    final saleController = Get.find<SaleCartPageController>();
    saleController.clearCartOrder();
  }
}

class OrderMemberUtil {
  final _service = MainService();
  DisplayUtil displayUtil = DisplayUtil();

  showPaymentMemberSuccessAlert(
    AuthToken authToken,
    OrderMemberModel body,
    Rxn<String>? orderNo,
  ) async {
    await _createMemberTicket(authToken, body, orderNo, 'P');
    dialog.paymentQrSuccess(
      title: 'Success Pembayaran Telah Berhasil',
      msg: 'Terimakasih telah menggunakan layanan pembayaran kami.',
      onSendProofOfPayment: () async {
        Get.back();
        loading.popUpLoading();
        await Future.delayed(const Duration(seconds: 1), () {});
        Get.back();
        await _handleSendProofOfPayment(authToken, body, orderNo?.value ?? '');
      },
      onPrint: () async {
        if (printerUtil.currPrinter != null) {
          Get.back();
          loading.popUpLoading();
          await Future.delayed(const Duration(seconds: 1), () {});
          Get.back();
          await _handleOnPrintOrder(authToken, body, orderNo);
        } else {
          alert.error('Error', 'please check connection printer');
          printerUtil.connectPrinter();
        }
      },
    );
  }

  Future<void> _createMemberTicket(AuthToken authToken, OrderMemberModel body,
      Rxn<String>? orderNo, String status) async {
    if (orderNo?.value != null) {
      List<ResponseCreateTicketNoEntity> listCreateTicket =
          await createTicketNo(
        authToken,
        orderNo!.value!,
        status,
      );
      // body.paymentDate = DateTime.now();
      // body.orderNumber = orderNo.value ?? '';
      // body.listCreateTicket = listCreateTicket;
    }
  }

  _handleSendProofOfPayment(
    AuthToken authToken,
    OrderMemberModel body,
    String orderNo,
  ) {
    logger.safeLog('_handleSendProofOfPayment Member');
    dialog.paymentSendProofOfPayment(
      title: 'Pembayaran Berhasil',
      orderEmailValue: body.orderEmail != ' ' ? body.orderEmail : null,
      orderNoWaValue:
          body.orderPhoneNumber != ' ' ? body.orderPhoneNumber : null,
      // orderNoWaValue: body.orderPhoneNumber,
      onSendEmail: (val) async {
        loading.popUpLoading();
        logger.safeLog('_handleSendProofOfPayment Member Email : $val');
        try {
          var result = await _service.message.sendEmail(
            authToken: authToken,
            orderNo: orderNo,
            mailTo: val,
            message: 'Thanks For Order ${body.orderReffno}',
          );
          result.fold(
            (left) {
              if (Get.isDialogOpen == true) Get.back();
              alert.error('Error', left);
            },
            (right) {
              if (Get.isDialogOpen == true) Get.back();
              alert.success('Success', 'Send Email Sucess');
            },
          );
        } catch (e) {
          if (Get.isDialogOpen == true) Get.back();
          alert.error('Error', 'Send Email Internal Server Error');
        }
      },
      onSendWa: (val) async {
        loading.popUpLoading();
        logger.safeLog('_handleSendProofOfPayment Member WA : $val');
        try {
          var result = await _service.message.sendWa(
            authToken: authToken,
            orderNo: orderNo,
            phoneNumber: int.parse(val),
            message: 'Thanks For Order ${body.orderReffno}',
          );
          result.fold(
            (left) {
              if (Get.isDialogOpen == true) Get.back();
              alert.error('Error', left);
            },
            (right) {
              if (Get.isDialogOpen == true) Get.back();
              alert.success('Success', 'Send Wa Sucess');
            },
          );
        } catch (e) {
          if (Get.isDialogOpen == true) Get.back();
          alert.error('Error', 'Send Wa Internal Server Error');
        }
      },
      onNewOrder: _handleNewOrder,
    );
  }

  _handleNewOrder() async {
    Get.back();
    loading.popUpLoading();
    await Future.delayed(const Duration(seconds: 1), () {});
    await doRefreshCustomerDisplay(paymentMethod: PaymentMethod.QRIS);
    await clearOrderMember();
    _selesaiKeMenuUtama();
  }

  _handleOnPrintOrder(
    AuthToken authToken,
    OrderMemberModel body,
    Rxn<String>? orderNo,
  ) async {
    await _createTicket(authToken, body, orderNo, 'C');
    logger.safeLog('TEST : ${body.toJson()}');

    logger.safeLog('LIST PRINTER : ${printerUtil.currPrinter}');
    printerUtil.connectPrinter();
    if (printerUtil.currPrinter != null) {
      String locationName = "";
      String kasirName = "";
      UserEntity? user = await common.getUser(
        authToken: authToken,
      );
      if (user != null) {
        locationName = user.locationName!;
      }
      kasirName = sessionUtil.getUserName();

      List<int> data = [];
      data = await generateMemberPrintUtil.paymentPrint(
        locationName: locationName,
        locationAddress: user?.locationAddress,
        locationPhone: user?.locationPhone,
        kasirName: kasirName,
        paperSize: PaperSize.mm80,
        paymentDate: DateTime.now(),
        body: body,
        bukaLaci: body.adaTunai,
      );

      Get.back();
      loading.popUpLoading();
      await printerUtil.print(printerUtil.currPrinter!, data);
      await doRefreshCustomerDisplay(
        paymentMethod: PaymentMethod.QRIS,
      );
      await clearOrderMember();
      _selesaiKeMenuUtama();
    } else {
      alert.error('Error', 'please check connection printer');
      printerUtil.connectPrinter();
    }
  }

  Future<void> _createTicket(AuthToken authToken, OrderMemberModel body,
      Rxn<String>? orderNo, String status) async {
    if (orderNo?.value != null) {
      List<ResponseCreateTicketNoEntity> listCreateTicket =
          await createTicketNo(
        authToken,
        orderNo!.value!,
        status,
      );
      // body.paymentDate = DateTime.now();
      // body.orderNumber = orderNo.value ?? '';
      // body.listCreateTicket = listCreateTicket;
    }
  }

  Future<List<ResponseCreateTicketNoEntity>> createTicketNo(
      AuthToken authToken, String orderNo, String status) async {
    try {
      List<ResponseCreateTicketNoEntity> dataList = [];
      var result = await _service.order.orderService.createTicketNo(
          authToken: authToken, reffNo: orderNo, status: status);

      result.fold(
        (l) {
          logger.safeLog(l);
          logger.safeLog('Create Ticket No Error 1');
          alert.error('Error', 'Terjadi Kesalahan!');
        },
        (r) {
          logger.safeLog('Create Ticket No Success');
          logger.safeLog(r);
          dataList = r;
        },
      );
      return dataList;
    } catch (e) {
      logger.safeLog('Create Ticket No Error 2');
      logger.safeLog(e.toString());
      return [];
    }
  }

  doRefreshCustomerDisplay({required String paymentMethod}) {
    displayUtil.updateSecondDisplay(
      CustomerDisplay(
        key: CustomerDisplayAction.PAYMENT,
        value: CustomerPayment(
          type: paymentMethod,
          isSuccess: false,
        ).toJson(),
      ).toJson(),
    );
  }

  clearOrderMember() {
    logger.safeLog(':) clearOrderMember :(');
    if (Get.isRegistered<MemberPageController>()) {
      final headerController = Get.find<MemberPageController>();
      headerController.clearAndRefreshMenu();
    }
    if (Get.isRegistered<CartMemberController>()) {
      final headerController = Get.find<CartMemberController>();
      headerController.clearOrder();
    }
  }
}

OrderUtil orderUtil = OrderUtil();
OrderMemberUtil orderMemberUtil = OrderMemberUtil();
