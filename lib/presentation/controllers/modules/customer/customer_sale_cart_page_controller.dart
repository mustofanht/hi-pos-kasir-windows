import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:jaya_propertiy/app/utils/common/layar_pelanggan_jarak_jauh.dart';
import 'package:jaya_propertiy/app/utils/common/app_common.dart';
import 'package:jaya_propertiy/app/utils/common/local_storage_util.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/constant/string_constant.dart';
import 'package:jaya_propertiy/data/models/cart/cart_addon_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_deposit_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_ticket_mode.dart';
import 'package:jaya_propertiy/data/models/cart/cart_potongan_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_voucher_model.dart';
import 'package:jaya_propertiy/data/models/customer/customer_display_model.dart';
import 'package:jaya_propertiy/data/models/customer/customer_payment_model.dart';
import 'package:jaya_propertiy/data/models/customer/customer_sale_cart_model.dart';
import 'package:jaya_propertiy/domain/entities/member/membership.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/customer/customer_survey_controller.dart';

class CustomerSaleCartPageController extends GetxController {
  CustomerSaleCartPageController();

  /// Satu-satunya pintu untuk mendapatkan controller ini — permanen, dengan
  /// alasan yang sama seperti [CustomerSurveyController.instance]: isi layar
  /// pelanggan tidak boleh hilang hanya karena jendelanya ditutup sebentar.
  static CustomerSaleCartPageController get instance =>
      Get.isRegistered<CustomerSaleCartPageController>()
          ? Get.find<CustomerSaleCartPageController>()
          : Get.put(CustomerSaleCartPageController(), permanent: true);

  var totalOrder = RxDouble(0);
  var paymentFee = RxDouble(0);
  var reffNo = RxString('');

  final addonList = RxList<CartAddon>([]);
  final bundleList = RxList<CartAddon>([]);
  final ticketList = RxList<CartTicket>([]);
  final potonganList = RxList<CartPotongan>([]);
  final voucherList = RxList<CartVoucher>([]);
  final depositList = RxList<CartDeposit>([]);
  final memberList = RxList<Membership>([]);
  late var orderList = Cart(
    cartTicketList: ticketList,
    cartPotonganList: potonganList,
    cartVoucherList: voucherList,
    cartDepositList: depositList,
    addonList: addonList,
  ).obs;

  // List<File> images = [];
  final images = <File>[].obs;

  // final showBarcode = RxBool(false);
  final qrCode = Rxn<String>(null);

  /// Logo outlet dan teks sambutan di bilah atas; null = pakai bawaan.
  final logoOutlet = Rxn<String>(null);
  final teksSambutan = Rxn<String>(null);
  final showPaymentSuccess = RxBool(false);

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    doPrepared();

    // dummy test product list
    // addonList.add(CartAddon(
    //   qtyOrder: 1,
    //   addon: AddonEntity(
    //     minRentPrd: 1,
    //     productId: 1,
    //     productLoc: 1,
    //     productLocName: 'Loc',
    //     productName: 'Gabezo',
    //     productType: 'S',
    //   ),
    //   rentModel: CartRentModel(
    //     startDate: DateTime.now(),
    //     endDate: DateTime.now().add(const Duration(hours: 5)),
    //     newBuyPrice: 1000000,
    //     totalHours: 5,
    //   ),
    // ));
  }

  doPrepared() async {
    qrCode.value = null;
    showPaymentSuccess.value = false;

    await loadImages();

    logger.safeLog('IMAGE PROMO : ${images.length}');
    update();
  }

  updateDataCustomer(Object value) async {
    qrCode.value = null;
    showPaymentSuccess.value = false;

    // try {
      if (value is Map<Object?, Object?>) {
        Map<String, dynamic> convertedValue =
            common.convertToMapStringDynamic(value);

        CustomerDisplay customerDisplay =
            CustomerDisplay.fromJson(convertedValue);

        if (customerDisplay.value != null) {
          if (customerDisplay.key == CustomerDisplayAction.MEMBER_ADD_CART) {
            logger.safeLog('MEMBER ADD CART');
            _tutupSurvei(
              keranjangKosong: _keranjangKosong(customerDisplay.value!),
            );
            doMemberAddCart(customerDisplay.value!);
          } else if (customerDisplay.key == CustomerDisplayAction.ADD_CART) {
            logger.safeLog('ADD CART');
            _tutupSurvei(
              keranjangKosong: _keranjangKosong(customerDisplay.value!),
            );
            doAddCart(customerDisplay.value!);
          } else if (customerDisplay.key == CustomerDisplayAction.PAYMENT) {
            logger.safeLog('PAYMENT QRIS');
            doShowPaymentQris(customerDisplay.value!);
            // showBarcode.value = true;
          } else if (customerDisplay.key == CustomerDisplayAction.BRANDING) {
            logger.safeLog('BRANDING LAYAR PELANGGAN');
            final isi = customerDisplay.value!;
            // String kosong berarti outlet menghapus setelannya: kembali ke
            // logo bawaan, bukan tetap memakai gambar lama.
            final logo = isi['logo']?.toString().trim() ?? '';
            final teks = isi['teks']?.toString().trim() ?? '';
            logoOutlet.value = logo.isEmpty ? null : logo;
            teksSambutan.value = teks.isEmpty ? null : teks;
          } else if (customerDisplay.key == CustomerDisplayAction.SURVEY) {
            logger.safeLog('SURVEY');
            CustomerSurveyController.instance.buka(
              orderNo: customerDisplay.value!['orderNo']?.toString(),
              kasir: customerDisplay.value!['cashier']?.toString(),
              token: customerDisplay.value!['authToken']?.toString(),
              locationId: int.tryParse(
                  customerDisplay.value!['locationId']?.toString() ?? ''),
            );
          } else if (customerDisplay.key == aksiPromoJarakJauh) {
            // Hanya dikirim ke tablet layar pelanggan terpisah.
            final gambar = customerDisplay.value!['gambar'];
            if (gambar is List) {
              await layarPelangganPerangkat
                  .simpanPromo(gambar.map((e) => e.toString()).toList());
            }
          }
        }
      }
    // } catch (e) {
    //   logger.safeLog('error : ${e}');
    // }
    await loadImages();
    update();
  }

  /// Survei ditutup saat keranjang transaksi BERIKUTNYA muncul — bukan pada
  /// setiap kiriman data. Payload pembayaran masih bagian dari transaksi yang
  /// sama; menutup survei di situ membuatnya hilang tepat setelah dibuka, karena
  /// pada jalur QRIS payload "pembayaran berhasil" justru dikirim paling akhir.
  ///
  /// Keranjang KOSONG juga tidak menutupnya. Selesai satu penjualan, layar kasir
  /// membersihkan keranjang dan kiriman itu sampai beberapa saat setelah survei
  /// muncul — pelanggan melihat surveinya berkedip lalu hilang sebelum sempat
  /// disentuh. Keranjang kosong berarti "tidak ada transaksi berjalan", bukan
  /// transaksi baru.
  void _tutupSurvei({bool keranjangKosong = false}) {
    if (keranjangKosong) return;
    if (Get.isRegistered<CustomerSurveyController>()) {
      CustomerSurveyController.instance.tutup();
    }
  }

  /// Keranjang tanpa satu pun baris jualan.
  bool _keranjangKosong(Map<String, dynamic> val) {
    const kunci = [
      'ticketList',
      'addonList',
      'bundleList',
      'potonganList',
      'voucherList',
      'depositList',
      'memberList',
    ];
    for (final k in kunci) {
      final isi = val[k];
      if (isi is List && isi.isNotEmpty) return false;
    }
    return true;
  }

  doShowPaymentQris(Map<String, dynamic> val) {
    try {
      CustomerPayment customerPayment = CustomerPayment.fromJson(val);
      logger.safeLog('customerPayment ${customerPayment.toJson()}');
      if (customerPayment.isSuccess) {
        showPaymentSuccess.value = true;
      } else if (customerPayment.qrCode != null) {
        qrCode.value = customerPayment.qrCode;
      }
      if (customerPayment.orderNo != null) {
        reffNo.value = customerPayment.orderNo ?? '';
      }
    } catch (e) {
      logger.safeLog(e);
    }
  }

  Widget getQrImg() {
    final value = qrCode.value;
    if (value == null || value.isEmpty) {
      return const Center(child: Text('QR belum tersedia'));
    }
    // Backend mengirim URL gambar (http/https) → muat langsung.
    if (value.contains('http')) {
      return Image.network(value, fit: BoxFit.fill, errorBuilder:
          (BuildContext context, Object exception, StackTrace? stackTrace) {
        return const Center(child: Text('QR gagal dimuat'));
      });
    }
    // Selain itu dianggap payload QRIS (string) → gambar QR di sisi aplikasi.
    return QrImageView(
      data: value,
      version: QrVersions.auto,
      backgroundColor: Colors.white,
      padding: const EdgeInsets.all(12),
    );
  }

  doMemberAddCart(Map<String, dynamic> val) {
    ticketList.clear();
    potonganList.clear();
    voucherList.clear();
    depositList.clear();
    addonList.clear();
    bundleList.clear();
    memberList.clear();
    
    CustomerSaleCart customerSaleCart = CustomerSaleCart.fromJson(val);
    // logger.safeLog('INI CEKKK = ${customerSaleCart.toJson()}');

    if (customerSaleCart.memberList != null &&
        customerSaleCart.memberList!.isNotEmpty) {
      memberList.addAll(customerSaleCart.memberList!);
    }
    if (customerSaleCart.totalOrder != null) {
      totalOrder.value = customerSaleCart.totalOrder!;
    }
    if (customerSaleCart.paymentFee != null) {
      paymentFee.value = customerSaleCart.paymentFee ?? 0;
    }
  }

  doAddCart(Map<String, dynamic> val) {
    ticketList.clear();
    potonganList.clear();
    voucherList.clear();
    depositList.clear();
    addonList.clear();
    bundleList.clear();
    memberList.clear();

    CustomerSaleCart customerSaleCart = CustomerSaleCart.fromJson(val);

    if (customerSaleCart.ticketList != null) {
      ticketList.addAll(customerSaleCart.ticketList!);
    }
    if (customerSaleCart.potonganList != null) {
      potonganList.addAll(customerSaleCart.potonganList!);
    }
    if (customerSaleCart.voucherList != null) {
      voucherList.addAll(customerSaleCart.voucherList!);
    }
    if (customerSaleCart.depositList != null) {
      depositList.addAll(customerSaleCart.depositList!);
    }
    if (customerSaleCart.addonList != null) {
      addonList.addAll(customerSaleCart.addonList!);
    }
    if (customerSaleCart.bundleList != null) {
      bundleList.addAll(customerSaleCart.bundleList!);
    }
    if (customerSaleCart.totalOrder != null) {
      totalOrder.value = customerSaleCart.totalOrder!;
    }
    if (customerSaleCart.paymentFee != null) {
      paymentFee.value = customerSaleCart.paymentFee ?? 0;
    }
  }

  Future<void> loadImages() async {
    // localStorage.getSavedImages().then((List<File> val) {
    //   images.addAll(val);
    // });
    // for (int i = 0; i < 10; i++) {
    //   images.add('https://picsum.photos/1000/1000');
    // }
    var listImage = await localStorage.getImagesPromoLocal();
    logger.safeLog('LIST IMAGE ADS : ${listImage.length}');
    images.clear();
    images.addAll(listImage);
    update();
  }
}
