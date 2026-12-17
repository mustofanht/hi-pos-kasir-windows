import 'package:jaya_propertiy/data/models/order/order_addon_model.dart';
import 'package:jaya_propertiy/data/models/order/order_booked_model.dart';
import 'package:jaya_propertiy/data/models/order/order_deposit_model.dart';
import 'package:jaya_propertiy/data/models/order/order_ticket_model.dart';
import 'package:jaya_propertiy/data/models/order/order_potongan_model.dart';
import 'package:jaya_propertiy/data/models/order/order_voucher_model.dart';
import 'package:jaya_propertiy/data/models/order/split_payment_leg_model.dart';
import 'package:jaya_propertiy/domain/entities/order/response_create_ticket_no_entity.dart';

class OrderModel {
  String? orderName;
  String? orderPhoneNumber;
  String? orderEmail;
  String? orderNumber;
  String? orderReffno;
  String? orderMemberNo;
  String? qrCode;
  int orderTotalItem;
  double orderTotalAmt;
  double adminFeeAmt;
  int orderUnitId;
  int orderLoacationId;
  String orderPaidBy;
  String orderPaidByName;
  String orderStatus;
  DateTime? paymentDate;
  String? orderVoucherDesc;
  String? custAddres;
  List<OrderTicketModel> listTicket;
  List<OrderAddonModel> listProduct;
  List<OrderPotonganModel> listVoucher;
  List<OrderVoucherModel> listVoucherPrice;
  List<OrderDepositModel> listDepositUse;
  List<ResponseCreateTicketNoEntity>? listCreateTicket;
  // Playground: nama anak per tiket berbayar (urut). Null bila bukan playground / order 1 tiket.
  List<String>? childNames;

  /// Playground: tanggal lahir anak per tiket berbayar ("yyyy-MM-dd"), urut &
  /// sepanjang [childNames]. Elemen kosong = kasir tidak mengisinya; tanggal
  /// lahir memang opsional, jadi daftar ini boleh berisi string kosong.
  List<String>? childDobs;

  /// Playground di lokasi RFID/MIFARE: nomor gelang anak per tiket berbayar,
  /// urut & sepanjang [childNames]. Elemen kosong = tidak diisi.
  List<String>? childWristbandNos;

  /// Nomor gelang pendamping, urut & sepanjang [childNames]. Elemen kosong =
  /// tidak diisi atau tiketnya tanpa pendamping.
  List<String>? companionWristbandNos;

  /// Booking lapangan per jam. Kosong/null untuk order non-lapangan (blok
  /// aditif di backend — order biasa tidak terpengaruh).
  List<OrderBookedModel>? trnOrderBookeds;

  /// HANYA untuk cetak struk: baris booking lapangan yang sudah diformat seperti
  /// sewa item (nama court + rentang jam + durasi + harga). TIDAK dikirim ke
  /// backend (booking sebenarnya lewat [trnOrderBookeds]); diisi di getBodyOrder
  /// dan tidak masuk toJson.
  List<OrderAddonModel>? lapanganPrintLines;

  /// HANYA untuk cetak struk: baris kelas (nama kelas + sesi, harga x jumlah
  /// anak). Booking sebenarnya dikirim lewat [trnOrderBookeds]; tidak masuk
  /// toJson.
  List<OrderAddonModel>? kelasPrintLines;

  /// Jadwal les renang (opsional): jam check-in/out mingguan, format "HH:mm".
  /// Diisi saat kasir "cek member" bila jadwal diaktifkan; backend menyimpannya
  /// ke enrollment aktif member (reg_check_in/reg_check_out). Null untuk order
  /// non-member atau saat jadwal tidak diaktifkan.
  String? checkIn;
  String? checkOut;

  /// Split payment (kasir): tepat 2 metode berbeda, jumlah nominalnya = orderTotalAmt.
  /// Kalau diisi, orderPaidBy/orderReffno di atas DIABAIKAN backend (tiap leg
  /// punya kode & reffno sendiri). Null/kosong = jalur normal 1 metode.
  List<SplitPaymentLegModel>? splitPayments;

  /// Ada uang TUNAI (mst_payment.pymnt_category 'CS') di pembayaran ini --
  /// metode tunggal tunai, atau split yang salah satu leg-nya tunai. Dipakai
  /// untuk membuka laci kasir saat struk dicetak. Murni lokal, tidak masuk
  /// toJson. Diisi dari kategori, bukan dari reffno '-', karena kasir bisa
  /// saja mengetik '-' sebagai reference EDC.
  bool adaTunai = false;

  /// Uang tunai yang diterima kasir & kembaliannya -- HANYA untuk metode
  /// TUNAI tunggal (non-split), dicetak di struk (lihat
  /// GeneratePrintUtil.dataPaymentTiketPrint). Murni lokal: TIDAK dikirim ke
  /// backend (tidak masuk toJson) -- penyimpanan/pelaporannya masih didiskusikan.
  double? uangDiterima;
  double? kembalian;

  OrderModel({
    this.orderName,
    this.orderPhoneNumber,
    this.orderEmail,
    this.orderNumber,
    this.orderReffno,
    this.orderMemberNo,
    this.qrCode,
    this.paymentDate,
    this.orderVoucherDesc,
    this.custAddres,
    required this.orderTotalItem,
    required this.orderTotalAmt,
    required this.adminFeeAmt,
    required this.orderUnitId,
    required this.orderLoacationId,
    required this.orderPaidBy,
    required this.orderPaidByName,
    required this.orderStatus,
    required this.listTicket,
    required this.listProduct,
    required this.listVoucher,
    required this.listVoucherPrice,
    required this.listDepositUse,
    this.listCreateTicket,
    this.childNames,
    this.childDobs,
    this.childWristbandNos,
    this.companionWristbandNos,
    this.trnOrderBookeds,
    this.lapanganPrintLines,
    this.kelasPrintLines,
    this.checkIn,
    this.checkOut,
    this.splitPayments,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      orderName: json['orderName'],
      orderPhoneNumber: json['orderPhoneNumber'],
      orderEmail: json['orderEmail'],
      orderNumber: json['orderNumber'],
      orderReffno: json['orderReffno'],
      orderMemberNo: json['orderMemberNo'],
      qrCode: json['qrCode'],
      orderTotalItem: json['orderTotalItem'],
      orderTotalAmt: json['orderTotalAmt'],
      adminFeeAmt: json['adminFeeAmt'],
      orderUnitId: json['orderUnitId'],
      orderLoacationId: json['orderLoacationId'],
      orderPaidBy: json['orderPaidBy'],
      orderPaidByName: json['orderPaidByName'],
      orderStatus: json['orderStatus'],
      listTicket:
          json['listTicket'].map((e) => OrderTicketModel.fromJson(e)).toList(),
      listProduct:
          json['listProduct'].map((e) => OrderAddonModel.fromJson(e)).toList(),
      listVoucher: json['listVoucher']
          .map((e) => OrderPotonganModel.fromJson(e))
          .toList(),
      listVoucherPrice: json['listVoucherPrice']
          .map((e) => OrderVoucherModel.fromJson(e))
          .toList(),
      listDepositUse: json['listDepositUse']
          .map((e) => OrderDepositModel.fromJson(e))
          .toList(),
      listCreateTicket: json['listCreateTicket']
          .map((e) => ResponseCreateTicketNoEntity.fromJson(e))
          .toList(),
      trnOrderBookeds: json['trnOrderBookeds'] == null
          ? null
          : (json['trnOrderBookeds'] as List)
              .map((e) => OrderBookedModel.fromJson(e))
              .toList(),
      checkIn: json['checkIn'],
      checkOut: json['checkOut'],
      splitPayments: json['splitPayments'] == null
          ? null
          : (json['splitPayments'] as List)
              .map((e) => SplitPaymentLegModel.fromJson(e))
              .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "orderName": orderName,
      "orderPhoneNumber": orderPhoneNumber,
      "orderEmail": orderEmail,
      "orderNumber": orderNumber,
      "orderReffno": orderReffno,
      "orderMemberNo": orderMemberNo,
      "qrCode": qrCode,
      "orderTotalItem": orderTotalItem,
      "orderTotalAmt": orderTotalAmt,
      "adminFeeAmt": adminFeeAmt,
      "orderUnitId": orderUnitId,
      "orderLoacationId": orderLoacationId,
      "orderPaidBy": orderPaidBy,
      "orderPaidByName": orderPaidByName,
      "orderStatus": orderStatus,
      "orderVoucherDesc": orderVoucherDesc,
      "custAddres": custAddres,
      "listTicket": listTicket.map((e) => e.toJson()).toList(),
      "listProduct": listProduct.map((e) => e.toJson()).toList(),
      "listVoucher": listVoucher.map((e) => e.toJson()).toList(),
      "listVoucherPrice": listVoucherPrice.map((e) => e.toJson()).toList(),
      "listDepositUse": listDepositUse.map((e) => e.toJson()).toList(),
      "listCreateTicket": listCreateTicket == null
          ? []
          : listCreateTicket?.map((e) => e.toJson()).toList(),
      "childNames": childNames,
      "childDobs": childDobs,
      "childWristbandNos": childWristbandNos,
      "companionWristbandNos": companionWristbandNos,
      "trnOrderBookeds": trnOrderBookeds == null
          ? []
          : trnOrderBookeds!.map((e) => e.toJson()).toList(),
      "checkIn": checkIn,
      "checkOut": checkOut,
      "splitPayments": splitPayments?.map((e) => e.toJson()).toList(),
    };
  }
}
