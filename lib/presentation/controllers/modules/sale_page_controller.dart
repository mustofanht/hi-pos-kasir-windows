import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jaya_propertiy/app/utils/common/date_time_util.dart';
import 'package:jaya_propertiy/app/utils/common/display_util.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/common/no_gelang_util.dart';
import 'package:jaya_propertiy/app/utils/common/ribuan_input_formatter.dart';
import 'package:jaya_propertiy/app/utils/common/session_util.dart';
import 'package:jaya_propertiy/app/utils/constant/string_constant.dart';
import 'package:jaya_propertiy/data/models/cart/cart_addon_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_deposit_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_ticket_mode.dart';
import 'package:jaya_propertiy/data/models/cart/cart_potongan_model.dart';
import 'package:jaya_propertiy/data/models/cart/cart_voucher_model.dart';
import 'package:jaya_propertiy/data/models/cart/voucher_unit.dart';
import 'package:jaya_propertiy/data/models/common/filter_model.dart';
import 'package:jaya_propertiy/data/models/order/order_addon_model.dart';
import 'package:jaya_propertiy/data/models/order/order_booked_model.dart';
import 'package:jaya_propertiy/data/models/order/order_deposit_model.dart';
import 'package:jaya_propertiy/data/models/order/order_model.dart';
import 'package:jaya_propertiy/data/models/order/order_rental_model.dart';
import 'package:jaya_propertiy/data/models/order/order_ticket_model.dart';
import 'package:jaya_propertiy/data/models/order/order_potongan_model.dart';
import 'package:jaya_propertiy/data/models/order/order_voucher_model.dart';
import 'package:jaya_propertiy/data/models/order/split_payment_leg_model.dart';
import 'package:jaya_propertiy/data/services/main_service.dart';
import 'package:jaya_propertiy/domain/entities/common/custom_id_name_entity.dart';
import 'package:jaya_propertiy/domain/entities/masterdata/mst_payment.dart';
import 'package:jaya_propertiy/domain/entities/member/member_list.dart';
import 'package:jaya_propertiy/domain/entities/member/member_valid.dart';
// import 'package:jaya_propertiy/domain/entities/member/membership.dart';
import 'package:jaya_propertiy/domain/entities/order/response_order_entity.dart';
import 'package:jaya_propertiy/domain/entities/sale/voucher_entity.dart';
import 'package:jaya_propertiy/presentation/components/custom_alert.dart';
import 'package:jaya_propertiy/presentation/components/custom_dialog.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/order/order_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_addon_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_cart_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_lapangan_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_kelas_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_ticket_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_voucher_page_controller.dart';

class SalePageController extends GetxController
    with SingleGetTickerProviderMixin {
  SalePageController();
  final _service = MainService();
  final _authToken = Get.arguments[argConstant.authToken];
  DisplayUtil displayUtil = DisplayUtil();

  final scrollController = ScrollController();

  TabController? tabController;

  /// Tab yang tampil, mengikuti kategori lokasi kasir (mst_location_category):
  /// Ticket untuk kolam/playground/toilet, Lapangan untuk LPNGN, Kelas untuk
  /// KELAS. Potongan & Item selalu ada. Kasir multi-lokasi mendapat gabungan
  /// kategori semua lokasinya. Bila kategori gagal dimuat, semua tab tampil
  /// supaya kasir tidak terkunci dari penjualan.
  final tabs = <SaleTab>[].obs;
  final tabsSiap = false.obs;

  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    _siapkanTab();
  }

  Future<void> _siapkanTab() async {
    final Set<String> kategori = {};
    bool gagal = false;
    try {
      for (final locId in sessionUtil.getLocationIdListForQuery()) {
        final hasil = await _service.auth.getKategoriLokasi(
          authToken: _authToken,
          locId: locId,
        );
        hasil.fold((l) {
          logger.safeLog('Kategori lokasi $locId gagal dimuat : $l');
          gagal = true;
        }, (r) => kategori.addAll(r));
      }
    } catch (e) {
      logger.safeLog(e);
      gagal = true;
    }
    tabs.value = tabUntukKategori(gagal ? <String>{} : kategori);
    tabController = TabController(length: tabs.length, vsync: this);
    tabController!.addListener(_handleTabSelection);
    tabsSiap.value = true;
  }

  /// Kategori yang dijual lewat tab Ticket (tiket masuk biasa).
  static const _kategoriTiket = {'KLMRG', 'PLGRD', 'WC'};

  static List<SaleTab> tabUntukKategori(Set<String> kategori) {
    if (kategori.isEmpty) {
      return SaleTab.values.toList();
    }
    // Kategori yang belum dikenal aplikasi ini diperlakukan sebagai tiket
    // biasa, supaya kategori baru tidak membuat tiketnya tak bisa dijual.
    final bool adaTiket = kategori.any(
      (k) => _kategoriTiket.contains(k) || !{'LPNGN', 'KELAS'}.contains(k),
    );
    return [
      if (adaTiket) SaleTab.ticket,
      if (kategori.contains('LPNGN')) SaleTab.lapangan,
      if (kategori.contains('KELAS')) SaleTab.kelas,
      SaleTab.potongan,
      SaleTab.item,
    ];
  }

  @override
  void dispose() {
    tabController?.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (!tabController!.indexIsChanging) {
      changeTabIndex(tabController!.index);
    }
  }

  final openPayment = false.obs;

  var tabIndex = 0.obs;
  void changeTabIndex(int index) {
    tabIndex.value = index;
    // Setiap pindah tab, muat ulang daftar tab tujuan dari server supaya data
    // selalu terkini tanpa perlu logout (mis. booking/okupansi dari device lain
    // atau transaksi sebelumnya langsung terlihat).
    _refreshTab(index);
  }

  final isMuatUlang = false.obs;

  /// Tombol refresh di menu Penjualan: muat ulang daftar tab yang sedang
  /// dibuka (sisa kuota kelas, okupansi lapangan, stok item, voucher). Di
  /// Windows tarik-untuk-refresh tidak bisa dipakai dengan mouse.
  Future<void> muatUlangTabAktif() async {
    if (isMuatUlang.value) return;
    isMuatUlang.value = true;
    _refreshTab(tabController?.index ?? tabIndex.value);
    // Jeda singkat supaya tombol tidak bisa ditekan beruntun.
    await Future.delayed(const Duration(milliseconds: 800));
    isMuatUlang.value = false;
  }

  /// Muat ulang daftar untuk tab pada indeks tertentu (lihat [tabs]). Aman
  /// dipanggil walau controller tab belum terdaftar (di-skip; controller
  /// memuat sendiri saat pertama dibuka).
  void _refreshTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    try {
      switch (tabs[index]) {
        case SaleTab.ticket:
          if (Get.isRegistered<SaleTicketPageController>()) {
            Get.find<SaleTicketPageController>().doPrepareList(page: 0);
          }
          break;
        case SaleTab.lapangan:
          if (Get.isRegistered<SaleLapanganPageController>()) {
            Get.find<SaleLapanganPageController>().doPrepareCourtList();
          }
          break;
        case SaleTab.kelas:
          if (Get.isRegistered<SaleKelasPageController>()) {
            Get.find<SaleKelasPageController>().muat();
          }
          break;
        case SaleTab.potongan:
          if (Get.isRegistered<SaleVoucherPageController>()) {
            Get.find<SaleVoucherPageController>().doPrepareList(page: 0);
          }
          break;
        case SaleTab.item:
          if (Get.isRegistered<SaleAddonPageController>()) {
            final addonController = Get.find<SaleAddonPageController>();
            addonController.doPrepareList(
              page: 0,
              typeProduct: addonController.selectedTypeItemList.value.id ?? 'H',
            );
          }
          break;
      }
    } catch (e) {
      logger.safeLog(e);
    }
  }

  final orderNameController = TextEditingController();
  final emailController = TextEditingController();
  final noWaController = TextEditingController();
  final referenceIdController = TextEditingController();
  final alamatController = TextEditingController();
  final keteranganVoucher = TextEditingController();
  final paymentType = <CustomIdNameEntity>[].obs;
  final selectedPaymentType = CustomIdNameEntity().obs;
  final totalOrderQty = RxInt(0);
  final totalOrderAmnt = RxDouble(0);
  final addonList = RxList<CartAddon>([]);
  final ticketList = RxList<CartTicket>([]);

  /// Merchandise yang ikut karena tiketnya dibundel; disalin dari
  /// SaleCartPageController setiap kali total dihitung ulang.
  final bundleList = RxList<CartAddon>([]);
  final potonganList = RxList<CartPotongan>([]);
  final voucherList = RxList<CartVoucher>([]);
  final depositList = RxList<CartDeposit>([]);

  final memberNo = TextEditingController();

  /// Jadwal les renang yang dipilih kasir di dialog "Member Detail" (format
  /// "HH:mm"). Dikirim di [OrderModel.checkIn]/[OrderModel.checkOut]; backend
  /// menyimpannya ke enrollment aktif member. Null bila jadwal tidak diaktifkan.
  String? memberCheckIn;
  String? memberCheckOut;

  var orderEntity = Rxn<ResponseOrderEntity>(null);

  final orderNo = Rxn<String>(null);

  final isLoadingPayment = false.obs;
  final mstPayments = <MstPayment>[].obs;

  // ── Split payment: 2 metode sekaligus, mis. setengah QRIS setengah cash ──
  final isSplitPayment = false.obs;
  final splitPayment1 = Rxn<MstPayment>(null);
  final splitPayment2 = Rxn<MstPayment>(null);
  final splitAmount1Controller = TextEditingController();
  final splitReffno1Controller = TextEditingController();
  final splitReffno2Controller = TextEditingController();

  double get splitAmount1 =>
      RibuanInputFormatter.bersihkan(splitAmount1Controller.text);
  double get splitAmount2 =>
      (totalOrderAmnt.value - splitAmount1) < 0 ? 0 : (totalOrderAmnt.value - splitAmount1);

  /// Reffno hanya diminta untuk metode selain QRIS/VA/Tunai — tunai otomatis
  /// diisi '-' sama seperti jalur pembayaran tunggal.
  bool splitLegNeedsReffno(MstPayment? mp) {
    if (mp == null) return false;
    return mp.pymntCategory != PaymentMethod.QRIS &&
        mp.pymntCategory != 'VA' &&
        mp.pymntCategory != PaymentMethod.CASH;
  }

  doToggleSplitPayment(bool value) {
    isSplitPayment.value = value;
    splitPayment1.value = null;
    splitPayment2.value = null;
    splitAmount1Controller.clear();
    splitReffno1Controller.clear();
    splitReffno2Controller.clear();
    // Tidak lewat doSelectPaymentType(id: null, ...) -- lookup mstPayments
    // .firstWhere di sana melempar (tidak ada kode null) untuk placeholder ini,
    // jadi reset admin fee (selectedMstPayment) tidak pernah tereksekusi kalau
    // lewat situ. Reset langsung di sini supaya split payment selalu mulai
    // dari admin fee 0 (split belum menghitung admin fee per leg di Tahap 1).
    selectedPaymentType.value =
        CustomIdNameEntity(id: null, name: ' --- Pilih Pembayaran --- ');
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();
    saleCartPageController.selectedMstPayment.value = MstPayment();
    saleCartPageController.calculateTotalOrder();
    update();
  }

  doSelectSplitPayment1(MstPayment mp) {
    splitPayment1.value = mp;
    update();
  }

  doSelectSplitPayment2(MstPayment mp) {
    splitPayment2.value = mp;
    update();
  }

  doBackPayment() {
    openPayment.value = !openPayment.value;
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();
    saleCartPageController.selectedMstPayment.value = MstPayment();
    saleCartPageController.calculateTotalOrder();
    update();
  }

  refreshForm() {
    orderNo.value = null;
    orderNameController.text = '';
    emailController.text = '';
    noWaController.text = '';
    alamatController.text = '';
    keteranganVoucher.text = '';
    memberNo.text = '';
    memberCheckIn = null;
    memberCheckOut = null;
    doInitialValueDropdown();
    doSelectPaymentType(
      CustomIdNameEntity(
        id: null,
        name: ' --- Pilih Pembayaran --- ',
      ),
    );
  }

  doSelectPaymentType(CustomIdNameEntity value) {
    selectedPaymentType.value = value;

    MstPayment mstPayment = mstPayments.firstWhere(
      (e) => e.pymntCode == value.id,
    );
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();
    saleCartPageController.selectedMstPayment.value = mstPayment;
    saleCartPageController.calculateTotalOrder();
    update();
  }

  doPrepared() {
    doInitialValueDropdown();
  }

  doInitialValueDropdown() async {
    paymentType.clear();
    // paymentType.insert(
    //   0,
    //   CustomIdNameEntity(
    //     id: null,
    //     name: ' --- Pilih Pembayaran --- ',
    //   ),
    // );

    var result;
    List<FilterQuery> dataFilter = [];
    Map<String, dynamic> param = {
      'page': '0',
      'size': '999',
      'flMobile': 'Y',
    };

    isLoadingPayment.value = true;
    try {
      result = await _service.masterData.getAll(
        authToken: _authToken,
        dataFilter: dataFilter,
        paramsFilter: param,
      );

      result.fold((l) {
        logger.safeLog(l);
        isLoadingPayment.value = false;
      }, (r) {
        if (r.data != null) {
          mstPayments.value = r.data;
          for (var element in mstPayments) {
            paymentType.add(
              CustomIdNameEntity(
                id: element.pymntCode,
                name: element.pymntName,
              ),
            );
          }
        }
        isLoadingPayment.value = false;
      });
    } catch (e) {
      isLoadingPayment.value = false;
      logger.safeLog(e);
    }
    // selectedPaymentType.value = paymentType.first;
    update();
  }

  /// Nomor telepon tanpa spasi, tanda hubung, atau kurung.
  ///
  /// Yang dibuang hanya pemisah yang diketik orang; awalan tetap apa adanya
  /// (`08…` atau `+62…`) supaya nomor yang tersimpan sama dengan yang dibaca
  /// kasir di layar.
  static String nomorTelpBersih(String teks) =>
      teks.replaceAll(RegExp(r'[\s\-()./]'), '').trim();

  /// Nomor telepon dianggap sah bila angkanya 8-15 digit.
  ///
  /// Batas bawah menolak salah ketik seperti "08"; batas atas mengikuti panjang
  /// nomor internasional. Sengaja tidak memaksa awalan tertentu — nomor bisa
  /// ditulis 0812…, 62812…, atau +62812… dan ketiganya sah.
  static bool nomorTelpSah(String teks) {
    final angka = nomorTelpBersih(teks).replaceAll(RegExp(r'\D'), '');
    return angka.length >= 8 && angka.length <= 15;
  }

  bool doVerifyRequest() {
    bool isValid = true;
    final SaleCartPageController saleCart = Get.find<SaleCartPageController>();

    // Item sewa (sewa barang MAUPUN booking lapangan — keduanya baris
    // addonList dengan rentModel terisi, beda dari item biasa yang dibeli
    // lewat addAddon) mewajibkan nama & no WA pemesan: barangnya/lapangannya
    // dipinjamkan/dipakai dan harus bisa ditelusuri. Penjualan item biasa
    // TIDAK mewajibkan keduanya.
    final adaItemSewa = saleCart.addonList.any((e) => e.rentModel != null);
    // Tiket (ticketList — tiket masuk/playground/kelas/lapangan, beda dari
    // addonList) mewajibkan no WA saja (untuk follow-up/notifikasi), nama
    // TETAP opsional — beda dengan item sewa yang mewajibkan keduanya.
    final adaTiket = saleCart.ticketList.isNotEmpty ||
        saleCart.addonList.any((e) => e.isKelas);

    if (isValid && adaItemSewa && orderNameController.text.trim().isEmpty) {
      isValid = false;
      alert.error('Nama Belum Diisi',
          'Isi nama pemesan dulu sebelum pembayaran (wajib untuk item sewa).');
    }
    if (isValid &&
        (adaItemSewa || adaTiket) &&
        noWaController.text.trim().isEmpty) {
      isValid = false;
      alert.error('No WA Belum Diisi',
          'Isi nomor WhatsApp/telepon pelanggan dulu sebelum pembayaran '
          '(wajib untuk item sewa maupun tiket).');
    }
    // Format nomor tetap diperiksa walau tidak wajib — kalau kasir sudah
    // mengetik sesuatu, isinya harus masuk akal, bukan asal ketik.
    if (isValid &&
        noWaController.text.trim().isNotEmpty &&
        !nomorTelpSah(noWaController.text)) {
      isValid = false;
      alert.error('No WA Tidak Lengkap',
          'Periksa lagi nomornya — isi 8 sampai 15 angka, '
          'contoh 081234567890.');
    }
    if (isValid && !isSplitPayment.value && selectedPaymentType.value.id == null) {
      isValid = false;
      alert.error('Warning', 'Pilih Pembayaran terlebih dahulu!');
    }
    if (isValid && isSplitPayment.value) {
      if (splitPayment1.value?.pymntCode == null) {
        isValid = false;
        alert.error('Warning', 'Pilih metode pembayaran pertama (split)!');
      } else if (splitAmount1 <= 0 || splitAmount1 >= totalOrderAmnt.value) {
        isValid = false;
        alert.error('Warning',
            'Nominal metode pertama harus lebih dari 0 dan kurang dari total pembayaran.');
      } else if (splitPayment2.value?.pymntCode == null) {
        isValid = false;
        alert.error('Warning', 'Pilih metode pembayaran kedua (split)!');
      } else if (splitPayment1.value!.pymntCode == splitPayment2.value!.pymntCode) {
        isValid = false;
        alert.error('Warning', 'Dua metode split payment harus berbeda.');
      } else if (splitLegNeedsReffno(splitPayment1.value) &&
          splitReffno1Controller.text.trim().isEmpty) {
        isValid = false;
        alert.error('Warning', 'Isi nomor reference untuk metode pertama.');
      } else if (splitLegNeedsReffno(splitPayment2.value) &&
          splitReffno2Controller.text.trim().isEmpty) {
        isValid = false;
        alert.error('Warning', 'Isi nomor reference untuk metode kedua.');
      }
    }
    // Playground >1 tiket: nama anak wajib lengkap sebelum order dibuat.
    if (isValid) {
      if (!saleCart.validateChildNames()) {
        isValid = false;
        alert.error(
          'Nama Anak Belum Lengkap',
          'Mohon isi nama anak untuk setiap tiket.',
        );
      }
    }
    if (isValid && saleCart.needChildNames && saleCart.pakaiNoGelang) {
      if (noGelangUtil.adaGanda([
        ...saleCart.childWristbandNos,
        ...saleCart.companionWristbandNos,
      ])) {
        isValid = false;
        alert.error(
          'No Gelang Ganda',
          'Satu nomor gelang diisi untuk lebih dari satu orang.',
        );
      }
    }
    return isValid;
  }

  doPayment() {
    if (doVerifyRequest()) {
      // logger.safeLog('orderNo.value : ${orderNo.value}');
      final OrderController orderController = Get.put(OrderController());
      final OrderPaymentController orderPayment =
          Get.put(OrderPaymentController());

      if (isSplitPayment.value) {
        OrderModel body = getBodyOrderSplit();
        logger.safeLog('ORDER BODY SPLIT : ${body.toJson()}');
        orderController.doSplitPayment(body: body, orderNo: orderNo);
        return;
      }

      MstPayment mstPayment = mstPayments.firstWhere(
        (e) => e.pymntCode == selectedPaymentType.value.id,
      );
      if (mstPayment.pymntCategory == PaymentMethod.QRIS) {
        OrderModel body =
            getBodyOrder(mstPayment.pymntCode!, mstPayment.pymntName!);
        logger.safeLog('ORDER BODY : ${body.toJson()}');
        orderController.doPaymentQris(
          body: body,
          orderNo: orderNo,
        );
      } else if (mstPayment.pymntCategory != PaymentMethod.QRIS) {
        OrderModel body =
            getBodyOrder(mstPayment.pymntCode!, mstPayment.pymntName!);
        logger.safeLog('ORDER BODY : ${body.toJson()}');
        orderPayment.doOrderPayment(
          body: body,
          orderNo: orderNo,
          paymentCategory: mstPayment.pymntCategory,
        );
      }
      // if (selectedPaymentType.value.id == PaymentMethod.QRIS) {
      //   orderController.doPaymentQris(
      //     body: getBodyOrder(),
      //     orderNo: orderNo,
      //   );
      // } else if (selectedPaymentType.value.id == PaymentMethod.EDC) {
      //   OrderModel body = getBodyOrder();
      //   body.orderPaidBy = PaymentMethod.EDC;
      //   orderPayment.doOrderPayment(
      //     body: body,
      //     orderNo: orderNo,
      //   );
      // } else if (selectedPaymentType.value.id == PaymentMethod.TRAVELOKA) {
      //   OrderModel body = getBodyOrder();
      //   body.orderPaidBy = PaymentMethod.TRAVELOKA;
      //   orderPayment.doOrderPayment(
      //     body: body,
      //     orderNo: orderNo,
      //   );
      // } else if (selectedPaymentType.value.id == PaymentMethod.TICKET) {
      //   OrderModel body = getBodyOrder();
      //   body.orderPaidBy = PaymentMethod.TICKET;
      //   orderPayment.doOrderPayment(
      //     body: body,
      //     orderNo: orderNo,
      //   );
      // } else {
      //   alert.error('Error', 'Please please select payment method');
      // }
    }
  }

  OrderModel getBodyOrder(String? paymentMethod, String? paymentMethodName) {
    List<OrderTicketModel> listTicket = [];
    List<OrderAddonModel> listProduct = [];
    List<OrderPotonganModel> listPotongan = [];
    List<OrderVoucherModel> listVoucher = [];
    List<OrderDepositModel> listDeposit = [];
    List<OrderBookedModel> listBooked = [];
    // Baris lapangan HANYA untuk cetak struk (tidak dikirim ke backend),
    // diformat sama seperti sewa item.
    List<OrderAddonModel> listBookedPrint = [];
    // Baris kelas HANYA untuk cetak struk; bookingnya lewat listBooked.
    List<OrderAddonModel> listKelasPrint = [];

    double totalPrice = 0;
    int countTotal = 0;

    if (ticketList.isNotEmpty) {
      listTicket.addAll(
        ticketList.map(
          (element) {
            totalPrice += element.totalPrice!;
            countTotal += element.qtyOrder ?? 0;
            return OrderTicketModel(
              ticket: element.ticket,
              ordtcTicketId: element.ticket?.ticketId,
              totalTicket: element.qtyOrder!,
              totalAmount: element.totalPrice!,
            );
          },
        ),
      );
    }
    if (addonList.isNotEmpty) {
      for (final element in addonList) {
        totalPrice += element.totalPrice!;
        countTotal += element.qtyOrder ?? 0;

        // Booking lapangan (tiket, productType 'L') dikirim sebagai
        // trnOrderBookeds — 1 elemen per jam — bukan sebagai produk/addon.
        // Backend menghitung harga otoritatif, memvalidasi anti dobel-booking,
        // dan menerbitkan e-tiket (QR). Lihat BOOKING_LAPANGAN_CEK_BACKEND.md §2.2.
        final bool isLapanganBooking =
            element.rentModel != null && element.addon?.productType == 'L';

        // Kelas: 1 baris = 1 sesi pada 1 tanggal untuk qtyOrder anak.
        // Backend memeriksa kuota, mengambil harga dari master sesi, dan
        // menerbitkan 1 QR per anak.
        if (element.isKelas) {
          final DateTime? tgl = element.kelasDate;
          listBooked.add(
            OrderBookedModel(
              bookTicketid: element.kelasTicketId,
              bookSessionid: element.kelasSessionId,
              bookQty: element.qtyOrder ?? 0,
              bookDate:
                  tgl != null ? DateTime(tgl.year, tgl.month, tgl.day) : null,
            ),
          );
          listKelasPrint.add(
            OrderAddonModel(
              addOn: element.addon,
              ordadAddonId: element.addon?.productId,
              ordadTotalAddon: element.qtyOrder ?? 0,
              ordadTotalAmount: element.totalPrice ?? 0,
            ),
          );
          continue;
        }

        if (isLapanganBooking) {
          final int? ticketId = element.addon?.productId;
          final DateTime? start = element.rentModel!.startDate;
          final int hours = element.rentModel!.totalHours ?? 0;
          if (ticketId != null && start != null) {
            for (int i = 0; i < hours; i++) {
              final DateTime slot = start.add(Duration(hours: i));
              listBooked.add(
                OrderBookedModel(
                  bookTicketid: ticketId,
                  bookHour: slot.hour,
                  bookDate: DateTime(slot.year, slot.month, slot.day),
                ),
              );
            }
          }
          // Baris cetak lapangan: diformat seperti sewa item (nama + rentang jam
          // + durasi + harga) lewat buildListRentalPayment yang sama.
          listBookedPrint.add(
            OrderAddonModel(
              addOn: element.addon,
              ordadAddonId: ticketId,
              ordadTotalAddon: hours,
              ordadTotalAmount: element.totalPrice!,
              rentHdrDtl: OrderRentalModel(
                hour: hours,
                amount: element.rentModel!.newBuyPrice,
                startDate: element.rentModel!.startDate,
                endDate: element.rentModel!.endDate,
              ),
            ),
          );
          continue;
        }

        listProduct.add(
          OrderAddonModel(
            addOn: element.addon,
            ordadAddonId: element.addon?.productId,
            ordadTotalAddon: element.qtyOrder!,
            ordadTotalAmount: element.totalPrice!,
            rentHdrDtl: element.rentModel == null
                ? null
                : OrderRentalModel(
                    hour: element.rentModel!.totalHours!,
                    amount: element.rentModel!.newBuyPrice,
                    startDate: element.rentModel!.startDate,
                    endDate: element.rentModel!.endDate,
                    orderNumberExtra:
                        element.rentModel!.transactionExtra?.orderNumber,
                  ),
          ),
        );
      }
    }
    // Merchandise bundling dikirim sebagai item order biasa, lengkap dengan
    // ordadBundleId. Penanda itu membuat backend TIDAK menyisipkannya lagi —
    // tanpa penanda, item yang sudah ditagih kasir akan dihitung dua kali.
    if (bundleList.isNotEmpty) {
      for (final element in bundleList) {
        totalPrice += element.totalPrice ?? 0;
        countTotal += element.qtyOrder ?? 0;
        listProduct.add(
          OrderAddonModel(
            addOn: element.addon,
            ordadAddonId: element.addon?.productId,
            ordadTotalAddon: element.qtyOrder ?? 0,
            ordadTotalAmount: element.totalPrice ?? 0,
            ordadBundleId: element.bundleId,
          ),
        );
      }
    }

    // if (voucherList.isNotEmpty) {
    //   int count = 0;
    //   listVoucher.addAll(
    //     voucherList.map(
    //       (element) {
    //         int countRemaining = 0;
    //         CartTicket ticket = ticketList[count];
    //         ticket.qtyOrder ;

    //         // double total = element.totalPrice!;
    //         // if (element.entity != null &&
    //         //     element.entity?.vpUnitType == UnitType.PERCENT) {
    //         //   total = (totalTicketProduct * (element.totalPrice ?? 0) / 100);
    //         // }

    //         return OrderVoucherModel(
    //           entity: element.entity,
    //           ovpVoucherId: element.entity?.vpId,
    //           ovpTotalAmount: total,
    //           ovpTotalVoucher: element.qtyOrder ?? 0,
    //         );
    //       },
    //     ),
    //   );
    // }

    // if (voucherList.isNotEmpty) {
    //   // double discountAmount = 0;
    //   double totalDiscountAmount = 0;

    //   for (var element in voucherList) {
    //     int remainingVoucherQty = element.qtyOrder ?? 0;
    //     double voucherDiscountAmount = 0;

    //     if (remainingVoucherQty > 0) {
    //       for (var ticket in ticketList) {
    //         if (remainingVoucherQty == 0) break;

    //         int applicableQty = ticket.qtyOrder! < remainingVoucherQty
    //             ? ticket.qtyOrder!
    //             : remainingVoucherQty;
    //         remainingVoucherQty -= applicableQty;

    //         // logger.safeLog('applicableQty : $applicableQty');
    //         // logger.safeLog('remainingVoucherQty : $remainingVoucherQty');

    //         double discountPerUnit = 0;
    //         if (element.entity!.vpUnitType == UnitType.PERCENT) {
    //           // logger.safeLog('ticket.totalPrice : ${ticket.totalPrice}');
    //           // logger.safeLog(
    //           //     'ticket.ticket.ticketPrice : ${ticket.ticket?.ticketPrice}');
    //           // logger.safeLog('ticket.qtyOrder : ${ticket.qtyOrder}');
    //           // logger.safeLog(
    //           //     'element.entity!.vpUnitValue : ${element.entity!.vpUnitValue}');

    //           // discountAmount = applicableQty *
    //           //     (ticket.ticket?.ticketPrice ?? 0) *
    //           //     (element.entity!.vpUnitValue ?? 0) /
    //           //     100;

    //           discountPerUnit = (ticket.ticket?.ticketPrice ?? 0) *
    //               (element.entity!.vpUnitValue ?? 0) /
    //               100;
    //         } else {
    //           // discountAmount =
    //           //     applicableQty * (element.entity!.vpUnitValue ?? 0);
    //           discountPerUnit = element.entity!.vpUnitValue ?? 0;
    //         }

    //         double discountAmount = applicableQty * discountPerUnit;
    //         voucherDiscountAmount += discountAmount;
    //         totalPrice -= discountAmount;
    //       }

    //       totalDiscountAmount += voucherDiscountAmount;

    //       // totalDiscountAmount += discountAmount;
    //       // totalPrice -= discountAmount;
    //       listVoucher.add(OrderVoucherModel(
    //         entity: element.entity,
    //         ovpVoucherId: element.entity?.vpId,
    //         // ovpTotalAmount: totalDiscountAmount,
    //         ovpTotalAmount: voucherDiscountAmount,
    //         ovpTotalVoucher: element.qtyOrder ?? 0,
    //       ));
    //     }
    //   }
    //   logger.safeLog('VOUCHER AMOUNT : $totalDiscountAmount ');
    // }
    if (voucherList.isNotEmpty) {
      double totalDiscountAmount = 0;
      // Basis unit voucher = tiket + jam booking lapangan (1 voucher = 1 unit).
      // Harus konsisten dengan calculateTotalOrder di SaleCartPageController agar
      // ovpTotalAmount (nominal diskon yang disimpan) cocok dengan orderTotalAmt.
      final List<VoucherUnit> voucherUnits = buildVoucherUnits(
        ticketList: ticketList,
        addonList: addonList,
      );

      for (var element in voucherList) {
        int remainingVoucherQty = element.qtyOrder ?? 0;
        double voucherDiscountAmount = 0;

        for (var unit in voucherUnits) {
          if (remainingVoucherQty == 0) break;
          if (unit.remaining == 0) continue;

          int applicableQty = unit.remaining < remainingVoucherQty
              ? unit.remaining
              : remainingVoucherQty;
          unit.remaining -= applicableQty;
          remainingVoucherQty -= applicableQty;

          double discountPerUnit;
          if (element.entity!.vpUnitType == UnitType.PERCENT) {
            discountPerUnit =
                unit.unitPrice * (element.entity!.vpUnitValue ?? 0) / 100;
          } else {
            discountPerUnit = element.entity!.vpUnitValue ?? 0;
          }
          double discountAmount = applicableQty * discountPerUnit;
          voucherDiscountAmount += discountAmount;
          totalPrice -= discountAmount;
        }

        totalDiscountAmount += voucherDiscountAmount;

        listVoucher.add(OrderVoucherModel(
          entity: element.entity,
          ovpVoucherId: element.entity?.vpId,
          ovpTotalAmount: voucherDiscountAmount,
          ovpTotalVoucher: element.qtyOrder ?? 0,
          ovpCodes: element.kodeList.isEmpty ? null : element.kodeList,
        ));
      }
      logger.safeLog('VOUCHER AMOUNT : $totalDiscountAmount ');
    }
    if (potonganList.isNotEmpty) {
      listPotongan.addAll(
        potonganList.map(
          (element) {
            double totalPotongan = element.totalPrice!;
            if (element.potongan != null &&
                element.potongan?.voucherUnitType == UnitType.PERCENT) {
              totalPotongan = (totalPrice * (element.totalPrice ?? 0) / 100);
            }
            return OrderPotonganModel(
              voucher: element.potongan,
              ordvcVoucherId: element.potongan?.voucherId,
              ordvcTotalVoucher: element.qtyOrder!,
              ordvcTotalAmount: totalPotongan,
            );
          },
        ),
      );
    }
    if (depositList.isNotEmpty) {
      listDeposit.addAll(
        depositList.map(
          (element) {
            // double total = element.totalPrice!;
            return OrderDepositModel(
              entity: element.deposit,
              odpOrderNumber: '',
              odpDpId: element.deposit!.dpId!,
              odpTotalAmount: element.deposit!.dpAmount!,
            );
          },
        ),
      );
    }

    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();

    return OrderModel(
      orderName:
          orderNameController.text.isEmpty ? ' ' : orderNameController.text,
      // Sudah dipastikan terisi oleh doVerifyRequest; spasi hanya pengaman
      // untuk pemanggil lain yang belum lewat pemeriksaan itu.
      orderPhoneNumber: noWaController.text.trim().isEmpty
          ? ' '
          : nomorTelpBersih(noWaController.text),
      orderEmail: emailController.text.isEmpty ? ' ' : emailController.text,
      orderReffno: null,
      orderMemberNo: memberNo.text,
      orderTotalItem: countTotal,
      // Saat kotaknya diganti no gelang pendamping, sisa ketikan alamat yang
      // sudah tersembunyi tidak ikut terkirim.
      custAddres: saleCartPageController.pakaiNoGelangPendamping ||
              alamatController.text.isEmpty
          ? ' '
          : alamatController.text,
      companionWristbandNos: saleCartPageController.pakaiNoGelangPendamping
          ? saleCartPageController.companionWristbandNos
          : null,
      orderVoucherDesc:
          keteranganVoucher.text.isEmpty ? ' ' : keteranganVoucher.text,
      // orderTotalItem: totalOrderQty.value,
      orderTotalAmt: totalOrderAmnt.value,
      adminFeeAmt: saleCartPageController.getPricePayemntFee(),
      orderUnitId: sessionUtil.getUnitId()!,
      orderLoacationId: 1,
      orderPaidBy: paymentMethod ?? '',
      orderPaidByName: paymentMethodName ?? '',
      orderStatus: 'N',
      listTicket: listTicket,
      listProduct: listProduct,
      listVoucher: listPotongan,
      listVoucherPrice: listVoucher,
      listDepositUse: listDeposit,
      // Playground: kirim nama anak per tiket playground (urut). Selain itu null.
      childNames: saleCartPageController.needChildNames
          ? saleCartPageController.childNames
          : null,
      // Tanggal lahir anak (opsional) — urut & sepanjang childNames.
      childDobs: saleCartPageController.needChildNames &&
              !saleCartPageController.pakaiNoGelang
          ? saleCartPageController.childDobs
          : null,
      childWristbandNos: saleCartPageController.needChildNames &&
              saleCartPageController.pakaiNoGelang
          ? saleCartPageController.childWristbandNos
          : null,
      trnOrderBookeds: listBooked,
      lapanganPrintLines: listBookedPrint,
      kelasPrintLines: listKelasPrint,
      checkIn: memberCheckIn,
      checkOut: memberCheckOut,
    );
  }

  /// Sama seperti [getBodyOrder], tapi orderPaidBy diisi "MX" (dibaca backend
  /// sebagai split payment) dan [OrderModel.splitPayments] diisi 2 leg. Tunai
  /// otomatis diisi reffno '-' (sama konvensi jalur tunggal); metode lain pakai
  /// yang diketik kasir.
  OrderModel getBodyOrderSplit() {
    OrderModel body = getBodyOrder('MX', 'Campuran (Split Payment)');
    body.splitPayments = [
      SplitPaymentLegModel(
        paymentCode: splitPayment1.value!.pymntCode,
        paymentName: splitPayment1.value!.pymntName,
        amount: splitAmount1,
        reffno: splitPayment1.value!.pymntCategory == PaymentMethod.CASH
            ? '-'
            : splitReffno1Controller.text.trim(),
      ),
      SplitPaymentLegModel(
        paymentCode: splitPayment2.value!.pymntCode,
        paymentName: splitPayment2.value!.pymntName,
        amount: splitAmount2,
        reffno: splitPayment2.value!.pymntCategory == PaymentMethod.CASH
            ? '-'
            : splitReffno2Controller.text.trim(),
      ),
    ];
    body.adaTunai = splitPayment1.value!.pymntCategory == PaymentMethod.CASH ||
        splitPayment2.value!.pymntCategory == PaymentMethod.CASH;
    return body;
  }

  Future<bool> validationPraCreateOrder() async {
    final OrderPaymentController orderPayment =
        Get.put(OrderPaymentController());
    final body = getBodyOrder(null, null);
    // validation on create order service
    bool isSuccess = await orderPayment.doPreCreateOrderPayment(
      body: body,
      check: 'Y',
    );
    return isSuccess;
  }

  onCheckMember() async {
    if (memberNo.text.isEmpty) {
      alert.warning('Warning', 'Harap isi No Member terlebih dahulu!');
      return;
    }

    bool isSuccess = await validationPraCreateOrder();
    if (!isSuccess) return;

    try {
      var result;
      result = await _service.member.memberValid(
        authToken: _authToken,
        cardNo: memberNo.text,
      );
      result.fold(
        (l) {
          logger.safeLog(l);
          alert.warning('Warning', l);
          // alert.warning('Warning', 'No Member tidak valid!');
        },
        (r) async {
          logger.safeLog('> Exists Member');
          MemberValid memberValid = r.data;
          if (memberValid.mstMembership?.membKuota == 0) {
            alert.warning('Warning', 'Kuota sudah habis');
            return;
          }

          final effTo = memberValid.memberDetail?.regEffTo;
          logger.safeLog('EXPIRED AT : $effTo');
          if (effTo != null) {
            final now = DateTime.now();
            logger.safeLog('CURR AT : $now');
            if (now.isAfter(effTo)) {
              alert.warning('Warning',
                  'Member Expired. Masa berlaku Member telah berakhir pada ${dateTimeUtil.dateFormat(effTo, 'yyyy-MM-dd')}.');
              return;
            }
          }

          logger.safeLog('DATA : ${memberValid.toJson()}');

          // Kunci voucher member ke kategorinya: member kolam renang (KLMRG)
          // tak boleh dipakai untuk transaksi lapangan, begitu pula sebaliknya.
          // Kategori transaksi diambil dari isi keranjang (tiket = ticketCategory,
          // booking lapangan = LPNGN). Bila kategori member tidak ada pada
          // keranjang, voucher member tidak dimunculkan.
          final SaleCartPageController cartCtrl =
              Get.find<SaleCartPageController>();
          final String? membCategory =
              memberValid.mstMembership?.membCategory;
          final Set<String> cartCategories = _cartCategories(cartCtrl);
          if (membCategory != null &&
              membCategory.isNotEmpty &&
              cartCategories.isNotEmpty &&
              !cartCategories.contains(membCategory)) {
            alert.warning(
              'Warning',
              'Voucher member ${_categoryLabel(membCategory)} tidak bisa dipakai '
              'untuk transaksi ${cartCategories.map(_categoryLabel).join(' / ')}.',
            );
            return;
          }

          await dialog.paymentMember(
            onNext: (selectedMemberAnggotas, checkIn, checkOut) async {
              String memberNoStr = memberNo.text;
              // Simpan jadwal les yang dipilih kasir agar ikut terkirim di
              // body order (getBodyOrder) → backend update enrollment member.
              memberCheckIn = checkIn;
              memberCheckOut = checkOut;
              // logger.safeLog(
              //   'qtyVoucher ==========================================================> $qtyVoucher',
              // );
              if (memberValid.mstMembership != null &&
                  memberValid.mstMembership!.membVpId != null) {
                VoucherEntity? vpEntity = await getVoucherEntity(
                  memberValid.mstMembership!.membVpId!,
                );
                if (vpEntity != null) {
                  logger.safeLog(
                    'DATA MEMBERSHIP: ${memberValid.mstMembership?.toJson()}',
                  );

                  int qtyVoucher =
                      memberValid.mstMembership?.membCheckName == 'Y'
                          ? qtyVoucherMemberCheckName(
                              memberValid,
                              selectedMemberAnggotas.length,
                            )
                          : qtyVoucherMember(memberValid);

                  int maxQty = (memberValid.mstMembership?.membKuota ?? 0) <
                          (memberValid.mstMembership?.membMaxKuota ?? 0)
                      ? (memberValid.mstMembership?.membKuota ?? 0)
                      : (memberValid.mstMembership?.membMaxKuota ?? 0);

                  logger.safeLog('qtyVoucher: $qtyVoucher');
                  logger.safeLog('maxQty: $maxQty');
                  if (qtyVoucher > maxQty) {
                    alert.warning(
                      'Warning',
                      'Tidak bisa melebihi kuota tersedia',
                    );
                    return;
                  }

                  await clearVoucherToCart(vpEntity);
                  // logger.safeLog('ADD VOUCHER MEMBER NO 1 : ${memberNo.text}');
                  // logger.safeLog('ADD VOUCHER MEMBER NO 1 : $memberNoStr');
                  await addVoucherToCart(
                    vpEntity,
                    qtyVoucher,
                    memberNoStr,
                    selectedMemberAnggotas,
                  );

                  final SaleCartPageController saleCartPageController =
                      Get.find<SaleCartPageController>();
                  saleCartPageController.memberValid.value = memberValid;
                  saleCartPageController.calculateTotalOrder();
                }
              }
              memberNo.text = memberNoStr;
            },
            authToken: _authToken,
            memberValid: memberValid,
            memberNo: memberNo.text,
          );
        },
      );
    } catch (e) {
      logger.safeLog(e);
    }
  }

  /// Kumpulan kategori yang ada di keranjang saat ini (mis. {KLMRG}, {LPNGN}).
  /// Tiket → [TicketEntity.ticketCategory]; booking lapangan (addon dengan
  /// rentModel & productType 'L') → 'LPNGN'. Dipakai gate voucher member.
  Set<String> _cartCategories(SaleCartPageController cart) {
    final Set<String> cats = {};
    for (final t in cart.ticketList) {
      final String? c = t.ticket?.ticketCategory;
      if (c != null && c.isNotEmpty) cats.add(c);
    }
    for (final a in cart.addonList) {
      final bool isLapangan =
          a.rentModel != null && a.addon?.productType == 'L';
      if (isLapangan) cats.add('LPNGN');
      if (a.isKelas) cats.add('KELAS');
    }
    return cats;
  }

  /// Label kategori yang ramah dibaca untuk pesan peringatan.
  String _categoryLabel(String? code) {
    switch (code) {
      case 'KLMRG':
        return 'Kolam Renang';
      case 'LPNGN':
        return 'Lapangan';
      case 'WC':
        return 'WC';
      case 'KELAS':
        return 'Kelas';
      case 'PLGRD':
        return 'Playground';
      default:
        return code ?? '-';
    }
  }

  int qtyVoucherMember(MemberValid memberValid) {
    int qty = 1;

    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();
    int totalQtyTiket = 0;
    for (var tiket in saleCartPageController.ticketList) {
      totalQtyTiket += tiket.qtyOrder ?? 0;
    }

    int maxKuota = (memberValid.mstMembership?.membKuota ?? 0) <
            (memberValid.mstMembership?.membMaxKuota ?? 0)
        ? (memberValid.mstMembership?.membKuota ?? 0)
        : (memberValid.mstMembership?.membMaxKuota ?? 0);

    if (totalQtyTiket <= maxKuota) {
      qty = totalQtyTiket;
    } else {
      qty = maxKuota;
    }
    return qty;
  }

  int qtyVoucherMemberCheckName(
      MemberValid memberValid, int qtySelectedMember) {
    int qty = 1;

    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();

    int totalQtyTiket = 0;
    for (var tiket in saleCartPageController.ticketList) {
      totalQtyTiket += tiket.qtyOrder ?? 0;
    }

    if (totalQtyTiket <= qtySelectedMember) {
      qty = totalQtyTiket;
    } else {
      qty = qtySelectedMember;
    }
    return qty;
  }

  Future<VoucherEntity?> getVoucherEntity(int vpId) async {
    VoucherEntity? vpEntity;
    try {
      var result;
      result = await _service.sale.voucherService
          .getVoucherById(authToken: _authToken, vpId: vpId);

      result.fold((l) {
        logger.safeLog(l);
      }, (r) {
        vpEntity = r.data;
      });
    } catch (e) {
      logger.safeLog(e);
    }
    return vpEntity;
  }

  addVoucherToCart(
    VoucherEntity entity,
    int qtyVoucher,
    String? memberNo,
    List<MemberListResponse>? selectedMemberAnggota,
  ) async {
    // logger.safeLog('Member addVoucherToCart : $qtyVoucher');
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();

    saleCartPageController.potonganList.clear();
    saleCartPageController.voucherList.clear();
    saleCartPageController.depositList.clear();

    logger.safeLog('ADD VOUCHER MEMBER NO 2 : $memberNo');

    // Batas tiket per transaksi berlaku juga untuk voucher member.
    final int maxTicket = entity.vpMaxTicket ?? 0;
    if (maxTicket > 0 && qtyVoucher > maxTicket) {
      qtyVoucher = maxTicket;
    }

    final cartVoucher = CartVoucher(
      qtyOrder: qtyVoucher,
      totalPrice: qtyVoucher * entity.vpUnitValue!,
      entity: entity,
      memberNo: memberNo,
      selectedMemberAnggota: selectedMemberAnggota,
    );
    saleCartPageController.voucherList.add(cartVoucher);
    saleCartPageController.memberVoucher.value = true;
    saleCartPageController.update();
    update();
  }

  clearVoucherToCart(VoucherEntity entity) async {
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();

    if (saleCartPageController.voucherList.isNotEmpty) {
      CartVoucher? existingTicket = saleCartPageController.voucherList
          .firstWhereOrNull((e) => e.entity!.vpId == entity.vpId);
      if (existingTicket != null) {
        await saleCartPageController.removeListvoucher(existingTicket);
      }
    }
    saleCartPageController.memberVoucher.value = false;
    saleCartPageController.update();
    update();
  }

  clearAllVoucherToCart() async {
    final SaleCartPageController saleCartPageController =
        Get.find<SaleCartPageController>();

    if (saleCartPageController.voucherList.isNotEmpty) {
      saleCartPageController.voucherList.clear();
    }
    saleCartPageController.memberVoucher.value = false;
    saleCartPageController.update();
    update();
  }
}

/// Tab halaman jual. Urutan di sini = urutan tampil.
enum SaleTab {
  ticket('Ticket'),
  lapangan('Lapangan'),
  kelas('Kelas'),
  potongan('Potongan'),
  item('Item');

  final String label;
  const SaleTab(this.label);
}
