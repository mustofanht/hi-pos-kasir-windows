// import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jaya_propertiy/app/utils/common/app_common.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/common/ribuan_input_formatter.dart';
import 'package:jaya_propertiy/app/utils/constant/assets_constant.dart';
import 'package:jaya_propertiy/app/utils/styles/theme_style.dart';
import 'package:jaya_propertiy/domain/entities/common/custom_id_name_entity.dart';
import 'package:jaya_propertiy/domain/entities/masterdata/mst_payment.dart';
import 'package:jaya_propertiy/presentation/components/custom_button.dart';
import 'package:jaya_propertiy/presentation/components/custom_dropdown_button.dart';
import 'package:jaya_propertiy/presentation/components/custom_loading.dart';
import 'package:jaya_propertiy/presentation/components/custom_date_time_picker.dart';
import 'package:jaya_propertiy/presentation/components/custom_text_box.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale_page_controller.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/sale/sale_cart_page_controller.dart';

class SalePaymentPage extends StatefulWidget {
  const SalePaymentPage({
    super.key,
    required this.controller,
  });
  final SalePageController controller;

  @override
  State<SalePaymentPage> createState() => _SalePaymentPageState();
}

class _SalePaymentPageState extends State<SalePaymentPage> {
  late final SalePageController controller;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    controller = widget.controller;
  }

  @override
  Widget build(BuildContext context) {
    final saleCart = Get.find<SaleCartPageController>();

    // Nama cuma wajib untuk item sewa (sewa barang maupun booking lapangan,
    // dua-duanya baris addonList dengan rentModel terisi). No WA wajib untuk
    // item sewa MAUPUN tiket (ticketList). Label "*" mengikuti validasi
    // sesungguhnya di SalePageController.doVerifyRequest, supaya kasir tidak
    // melihat tanda wajib padahal boleh dikosongkan.
    bool adaItemSewa() => saleCart.addonList.any((e) => e.rentModel != null);
    bool adaTiket() => saleCart.ticketList.isNotEmpty;

    // Tanggal lahir anak: opsional, jadi tidak diberi tanda "*" dan tidak pernah
    // menghalangi pembayaran. Mode ketik dipakai supaya kasir tidak perlu
    // menelusuri kalender mundur bertahun-tahun saat ada antrian.
    Widget kotakTanggalLahir({
      required String label,
      required DateTime? nilai,
      required void Function(DateTime) onPilih,
    }) {
      return CustomDateTimePicker(
        firstState: nilai == null,
        newDate: nilai,
        placeholder: 'Pilih Tgl Lahir',
        useInputEntryMode: true,
        firstDate: DateTime(1920),
        // Tidak ada anak yang lahir besok; batas atas hari ini membuat salah ketik
        // tahun (mis. 2062) ditolak pemilihnya, bukan tersimpan diam-diam.
        lastDate: DateTime.now(),
        dateFormat: 'dd-MM-yyyy',
        onDateChanged: onPilih,
        padding: EdgeInsets.symmetric(
          horizontal: layoutStyle.defaultMargin,
          vertical: layoutStyle.defaultMargin / 4,
        ),
        borderRadius: BorderRadius.circular(
          layoutStyle.defaultMargin / 2,
        ),
        border: Border.all(
          color: colorStyle.grey,
          width: 1,
        ),
        label: Text(
          label,
          style: textStyle.greyText.copyWith(
            fontSize: fontSize.small,
          ),
        ),
      );
    }

    // Lokasi RFID/MIFARE. Reader kartu mengetik nomornya lalu menekan Enter,
    // jadi Enter diarahkan ke kotak berikutnya.
    Widget kotakGelang(String label, TextEditingController isian) {
      return CustomTextBox(
        height: layoutStyle.blockVertical * 6.5,
        margin: EdgeInsets.symmetric(
          horizontal: layoutStyle.defaultMargin,
          vertical: layoutStyle.defaultMargin / 4,
        ),
        obscureText: false,
        border: Border.all(
          color: colorStyle.grey,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(
          layoutStyle.defaultMargin / 2,
        ),
        label: Text(
          label,
          style: textStyle.greyText.copyWith(
            fontSize: fontSize.small,
          ),
        ),
        controller: isian,
        decoration: InputDecoration(
          hintText: 'Tap / tulis no gelang',
          hintStyle: textStyle.greyText,
          border: InputBorder.none,
        ),
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        maxLength: 50,
      );
    }

    Widget kotakNoGelang(SaleCartPageController cart, int i) => kotakGelang(
          'No Gelang Anak ${i + 1}',
          cart.childWristbandControllerAt(i),
        );

    Widget cardPayment(CustomIdNameEntity element) {
      if (element.id == null) {
        return Container();
      }
      MstPayment mstPayment = controller.mstPayments.firstWhere(
        (e) => e.pymntCode == element.id,
      );
      String img = mstPayment.pymntImgPath ?? '';
      String label = mstPayment.pymntName ?? '-';
      // logger.safeLog('IMG : $img');
      return GestureDetector(
        onTap: () {
          controller.doSelectPaymentType(element);
        },
        child: Container(
          height: layoutStyle.blockVertical * 8,
          // margin: EdgeInsets.symmetric(
          //   horizontal: layoutStyle.defaultMargin,
          // ),
          padding: EdgeInsets.symmetric(
            horizontal: layoutStyle.defaultMargin / 2,
            vertical: layoutStyle.defaultMargin / 5,
          ),
          decoration: BoxDecoration(
            border: Border.all(
              color: colorStyle.grey,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(
              layoutStyle.defaultMargin / 2,
            ),
            color: controller.selectedPaymentType.value.id == element.id
                ? colorStyle.primary
                : colorStyle.white,
          ),
          child: Row(
            children: [
              img.isNotEmpty
                  ? Image.network(
                      img,
                      width: layoutStyle.blockHorizontal * 3,
                      height: layoutStyle.blockVertical * 3,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        assetsConstant.icPaymentEdc,
                      ),
                    )
                  : Image.asset(
                      assetsConstant.icPaymentEdc,
                    ),
              if (label.isNotEmpty) ...[
                SizedBox(
                  width: layoutStyle.defaultMargin / 2,
                ),
                Expanded(
                  child: Text(
                    label,
                    style: textStyle.blackText.copyWith(
                      color:
                          controller.selectedPaymentType.value.id == element.id
                              ? colorStyle.white
                              : colorStyle.black,
                    ),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ]
            ],
          ),
        ),
      );
    }

    Widget splitAmountDanReffno({
      required MstPayment? mstPayment,
      required bool isLegKedua,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isLegKedua)
            CustomTextBox(
              height: layoutStyle.blockVertical * 6.5,
              margin: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
                vertical: layoutStyle.defaultMargin / 4,
              ),
              obscureText: false,
              border: Border.all(color: colorStyle.grey, width: 1),
              borderRadius:
                  BorderRadius.circular(layoutStyle.defaultMargin / 2),
              label: Text(
                'Nominal Metode 1',
                style:
                    textStyle.greyText.copyWith(fontSize: fontSize.small),
              ),
              controller: controller.splitAmount1Controller,
              decoration: InputDecoration(
                hintText: 'mis. 50.000',
                hintStyle: textStyle.greyText,
                border: InputBorder.none,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [RibuanInputFormatter()],
              onChanged: (_) => controller.update(),
            )
          else
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
                vertical: layoutStyle.defaultMargin / 2,
              ),
              child: Text(
                'Sisa Metode 2 : ${common.currencyFormat(controller.splitAmount2)}',
                style: textStyle.blackText.copyWith(
                  fontSize: fontSize.small,
                  fontWeight: fontWeight.bold,
                ),
              ),
            ),
          if (controller.splitLegNeedsReffno(mstPayment))
            CustomTextBox(
              height: layoutStyle.blockVertical * 6.5,
              margin: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
                vertical: layoutStyle.defaultMargin / 4,
              ),
              obscureText: false,
              border: Border.all(color: colorStyle.grey, width: 1),
              borderRadius:
                  BorderRadius.circular(layoutStyle.defaultMargin / 2),
              label: Text(
                isLegKedua ? 'No. Reference Metode 2' : 'No. Reference Metode 1',
                style:
                    textStyle.greyText.copyWith(fontSize: fontSize.small),
              ),
              controller: isLegKedua
                  ? controller.splitReffno2Controller
                  : controller.splitReffno1Controller,
              decoration: InputDecoration(
                hintText: 'Tulis No Reference',
                hintStyle: textStyle.greyText,
                border: InputBorder.none,
              ),
              keyboardType: TextInputType.text,
            ),
        ],
      );
    }

    Widget splitPaymentSection() {
      return Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
              ),
              child: CustomDropdownButton<MstPayment>(
                height: layoutStyle.blockVertical * 6.5,
                label: Text(
                  'Metode 1',
                  style:
                      textStyle.greyText.copyWith(fontSize: fontSize.small),
                ),
                value: controller.mstPayments.any(
                        (e) => e.pymntCode == controller.splitPayment1.value?.pymntCode)
                    ? controller.splitPayment1.value
                    : null,
                items: controller.mstPayments
                    .where((e) =>
                        e.pymntCode != controller.splitPayment2.value?.pymntCode)
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e.pymntName ?? '-'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) controller.doSelectSplitPayment1(val);
                },
              ),
            ),
            splitAmountDanReffno(
              mstPayment: controller.splitPayment1.value,
              isLegKedua: false,
            ),
            SizedBox(height: layoutStyle.defaultMargin / 2),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
              ),
              child: CustomDropdownButton<MstPayment>(
                height: layoutStyle.blockVertical * 6.5,
                label: Text(
                  'Metode 2',
                  style:
                      textStyle.greyText.copyWith(fontSize: fontSize.small),
                ),
                value: controller.mstPayments.any(
                        (e) => e.pymntCode == controller.splitPayment2.value?.pymntCode)
                    ? controller.splitPayment2.value
                    : null,
                items: controller.mstPayments
                    .where((e) =>
                        e.pymntCode != controller.splitPayment1.value?.pymntCode)
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e.pymntName ?? '-'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) controller.doSelectSplitPayment2(val);
                },
              ),
            ),
            splitAmountDanReffno(
              mstPayment: controller.splitPayment2.value,
              isLegKedua: true,
            ),
            SizedBox(height: layoutStyle.defaultMargin / 2),
          ],
        ),
      );
    }

    return Expanded(
      child: Container(
        alignment: Alignment.topCenter,
        padding: EdgeInsets.symmetric(
          vertical: layoutStyle.defaultMargin / 4,
          horizontal: layoutStyle.defaultMargin,
        ),
        height: layoutStyle.screenHeight,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin,
                vertical: layoutStyle.defaultMargin / 2,
              ),
              child: Align(
                alignment: Alignment.topLeft,
                child: Row(
                  children: [
                    SizedBox(
                      width: layoutStyle.blockHorizontal * 4,
                      height: layoutStyle.blockVertical * 5,
                      child: CustomButton(
                        onPressed: () {
                          controller.doBackPayment();
                        },
                        style: ButtonStyle(
                          backgroundColor: MaterialStateProperty.all<Color>(
                              colorStyle.white),
                          foregroundColor: MaterialStateProperty.all<Color>(
                              colorStyle.primary),
                          overlayColor: MaterialStateProperty.all<Color>(
                              colorStyle.primary.withOpacity(0.1)),
                          side: MaterialStateProperty.all<BorderSide>(
                              BorderSide(color: colorStyle.primary, width: 1)),
                          padding:
                              MaterialStateProperty.all<EdgeInsetsGeometry>(
                                  EdgeInsets.symmetric(
                                      vertical: layoutStyle.defaultMargin / 5,
                                      horizontal:
                                          layoutStyle.defaultMargin / 5)),
                          elevation: MaterialStateProperty.all<double>(0),
                          alignment: Alignment.center,
                        ),
                        label: const Icon(
                          Icons.arrow_back,
                        ),
                        height: double.infinity,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Total Pembayaran',
                          style: TextStyle(
                            fontSize: fontSize.title,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: layoutStyle.screenWidth,
                margin: EdgeInsets.all(layoutStyle.defaultMargin),
                padding: EdgeInsets.all(layoutStyle.defaultMargin / 2),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colorStyle.primary,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(
                    layoutStyle.defaultMargin / 2,
                  ),
                  color: colorStyle.white,
                ),
                child: SingleChildScrollView(
                  // Beri ruang ekstra setinggi keyboard supaya field paling
                  // bawah (mis. No Member) bisa di-scroll naik di atas keyboard.
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          common.currencyFormat(
                            controller.totalOrderAmnt.value,
                          ),
                          style: TextStyle(
                            fontSize: fontSize.header * 2,
                            fontWeight: fontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: layoutStyle.defaultMargin / 2,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Obx(
                                  () => CustomTextBox(
                                    height: layoutStyle.blockVertical * 6.5,
                                    margin: EdgeInsets.symmetric(
                                      horizontal: layoutStyle.defaultMargin,
                                      vertical: layoutStyle.defaultMargin / 4,
                                    ),
                                    obscureText: false,
                                    border: Border.all(
                                      color: colorStyle.grey,
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      layoutStyle.defaultMargin / 2,
                                    ),
                                    label: Text(
                                      adaItemSewa()
                                          ? 'Nama Pemesan *'
                                          : 'Nama Pemesan',
                                      style: textStyle.greyText.copyWith(
                                        fontSize: fontSize.small,
                                      ),
                                    ),
                                    controller: controller.orderNameController,
                                    decoration: InputDecoration(
                                      hintText: 'Tulis Nama',
                                      hintStyle: textStyle.greyText,
                                      border: InputBorder.none,
                                    ),
                                    onChanged: (val) {
                                      logger.safeLog(val);
                                    },
                                  ),
                                ),
                                CustomTextBox(
                                  height: layoutStyle.blockVertical * 6.5,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: layoutStyle.defaultMargin,
                                    vertical: layoutStyle.defaultMargin / 4,
                                  ),
                                  obscureText: false,
                                  border: Border.all(
                                    color: colorStyle.grey,
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    layoutStyle.defaultMargin / 2,
                                  ),
                                  label: Text(
                                    'Email',
                                    style: textStyle.greyText.copyWith(
                                      fontSize: fontSize.small,
                                    ),
                                  ),
                                  controller: controller.emailController,
                                  decoration: InputDecoration(
                                    hintText: 'Tulis Email',
                                    hintStyle: textStyle.greyText,
                                    border: InputBorder.none,
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                Obx(
                                  () => CustomTextBox(
                                    height: layoutStyle.blockVertical * 6.5,
                                    margin: EdgeInsets.symmetric(
                                      horizontal: layoutStyle.defaultMargin,
                                      vertical: layoutStyle.defaultMargin / 4,
                                    ),
                                    obscureText: false,
                                    border: Border.all(
                                      color: colorStyle.grey,
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      layoutStyle.defaultMargin / 2,
                                    ),
                                    label: Text(
                                      (adaItemSewa() || adaTiket())
                                          ? 'No WA *'
                                          : 'No WA',
                                      style: textStyle.greyText.copyWith(
                                        fontSize: fontSize.small,
                                      ),
                                    ),
                                    controller: controller.noWaController,
                                    decoration: InputDecoration(
                                      hintText: 'mis. 081234567890',
                                      hintStyle: textStyle.greyText,
                                      border: InputBorder.none,
                                    ),
                                    keyboardType: TextInputType.phone,
                                    // 15 angka menampung nomor berawalan +62
                                    // yang panjang; batas 13 dulu menolak
                                    // nomor sah.
                                    maxLength: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                // Playground + "Sama untuk semua": satu tanggal lahir untuk
                                // seluruh tiket, diletakkan bersebelahan dengan Nama Pemesan
                                // karena di mode itu satu nama & satu tanggal itulah yang
                                // dipakai semua gelang. Mode "Isi per anak" tidak memakai
                                // kotak ini - tanggalnya menempel pada tiap nama anak.
                                //
                                // autoRemove: false - GetBuilder bawaannya MENGHAPUS
                                // controller dari GetX saat dilepas, dan keranjang masih
                                // dipakai layar lain sesudah pembayaran ditutup.
                                GetBuilder<SaleCartPageController>(
                                  autoRemove: false,
                                  builder: (cart) {
                                    if (!cart.needChildNames ||
                                        !cart.applyNameForAll.value ||
                                        cart.pakaiNoGelang) {
                                      return const SizedBox.shrink();
                                    }
                                    return kotakTanggalLahir(
                                      label:
                                          'Tgl Lahir (berlaku untuk ${cart.playgroundTicketQty} tiket)',
                                      nilai: cart.childDobAt(0),
                                      onPilih: (nilai) =>
                                          cart.setChildDob(0, nilai),
                                    );
                                  },
                                ),
                                // Playground di lokasi RFID/MIFARE: Alamat/Lokasi diganti
                                // no gelang pendamping. Selain itu tetap Alamat/Lokasi.
                                GetBuilder<SaleCartPageController>(
                                  autoRemove: false,
                                  builder: (cart) {
                                    if (cart.pakaiNoGelangPendamping) {
                                      return Column(
                                        children: [
                                          // Nomornya mengikuti "Nama Anak N" yang
                                          // didampingi.
                                          for (final i in cart.posisiPendamping)
                                            kotakGelang(
                                              cart.playgroundTicketQty == 1
                                                  ? 'No Gelang Pendamping'
                                                  : 'No Gelang Pendamping ${i + 1}',
                                              cart.companionWristbandControllerAt(
                                                  i),
                                            ),
                                        ],
                                      );
                                    }
                                    return CustomTextBox(
                                      height: layoutStyle.blockVertical * 6.5,
                                      margin: EdgeInsets.symmetric(
                                        horizontal: layoutStyle.defaultMargin,
                                        vertical: layoutStyle.defaultMargin / 4,
                                      ),
                                      obscureText: false,
                                      border: Border.all(
                                        color: colorStyle.grey,
                                        width: 1,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        layoutStyle.defaultMargin / 2,
                                      ),
                                      label: Text(
                                        'Alamat/Lokasi',
                                        style: textStyle.greyText.copyWith(
                                          fontSize: fontSize.small,
                                        ),
                                      ),
                                      controller: controller.alamatController,
                                      decoration: InputDecoration(
                                        hintText: 'Tulis Alamat/Lokasi',
                                        hintStyle: textStyle.greyText,
                                        border: InputBorder.none,
                                      ),
                                      onChanged: (val) {
                                        logger.safeLog(val);
                                      },
                                      keyboardType: TextInputType.text,
                                    );
                                  },
                                ),
                                CustomTextBox(
                                  height: layoutStyle.blockVertical * 6.5,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: layoutStyle.defaultMargin,
                                    vertical: layoutStyle.defaultMargin / 4,
                                  ),
                                  obscureText: false,
                                  border: Border.all(
                                    color: colorStyle.grey,
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    layoutStyle.defaultMargin / 2,
                                  ),
                                  label: Text(
                                    'Keterangan Voucher ',
                                    style: textStyle.greyText.copyWith(
                                      fontSize: fontSize.small,
                                    ),
                                  ),
                                  controller: controller.keteranganVoucher,
                                  decoration: InputDecoration(
                                    hintText: 'Tulis Keterangan Voucher',
                                    hintStyle: textStyle.greyText,
                                    border: InputBorder.none,
                                  ),
                                  keyboardType: TextInputType.text,
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: CustomTextBox(
                                        height: layoutStyle.blockVertical * 6.5,
                                        margin: EdgeInsets.symmetric(
                                          horizontal: layoutStyle.defaultMargin,
                                          vertical:
                                              layoutStyle.defaultMargin / 4,
                                        ),
                                        obscureText: false,
                                        border: Border.all(
                                          color: colorStyle.grey,
                                          width: 1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          layoutStyle.defaultMargin / 2,
                                        ),
                                        label: Text(
                                          'No Member',
                                          style: textStyle.greyText.copyWith(
                                            fontSize: fontSize.small,
                                          ),
                                        ),
                                        controller: controller.memberNo,
                                        decoration: InputDecoration(
                                          hintText: 'Tulis No Member',
                                          hintStyle: textStyle.greyText,
                                          border: InputBorder.none,
                                        ),
                                        keyboardType: TextInputType.text,
                                        onChanged: (text) {
                                          if (text.isEmpty) {
                                            controller.clearAllVoucherToCart();
                                          }
                                        },
                                      ),
                                    ),
                                    CustomButton(
                                      width:
                                          layoutStyle.safeBlockHorizontal * 8,
                                      height: layoutStyle.blockVertical * 6.5,
                                      margin: EdgeInsets.symmetric(
                                        vertical: layoutStyle.defaultMargin / 2,
                                        // horizontal: layoutStyle.defaultMargin,
                                      ),
                                      onPressed: () async {
                                        controller.onCheckMember();
                                      },
                                      style: ButtonStyle(
                                        // Padding default ElevatedButton (~16px/sisi)
                                        // menyisakan ruang teks terlalu sempit pada
                                        // tombol kecil ini, membuat "Cek" turun baris.
                                        padding: MaterialStateProperty.all(
                                          EdgeInsets.symmetric(
                                            horizontal:
                                                layoutStyle.defaultMargin / 4,
                                          ),
                                        ),
                                        backgroundColor:
                                            MaterialStateProperty.resolveWith(
                                          (states) => colorStyle.blue,
                                        ),
                                        minimumSize:
                                            MaterialStateProperty.all<Size>(
                                          Size.zero,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        overlayColor:
                                            MaterialStateProperty.resolveWith(
                                          (states) =>
                                              colorStyle.black.withOpacity(0.1),
                                        ),
                                        shape:
                                            MaterialStateProperty.resolveWith(
                                          (states) => RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              layoutStyle.defaultMargin / 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                      label: Text(
                                        'Cek',
                                        maxLines: 1,
                                        textAlign: TextAlign.center,
                                        style: textStyle.whiteText.copyWith(
                                          fontSize: fontSize.small,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                      // Playground: input nama anak per tiket (hanya tiket PLGRD, tiap unit).
                      GetBuilder<SaleCartPageController>(
                        init: Get.find<SaleCartPageController>(),
                        builder: (cart) {
                          if (!cart.needChildNames) {
                            return const SizedBox.shrink();
                          }
                          final bool banyakTiket = cart.playgroundTicketQty > 1;
                          final bool samaSemua = cart.applyNameForAll.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: layoutStyle.defaultMargin,
                                ),
                                child: Text(
                                  'Nama Anak',
                                  style: textStyle.greyText.copyWith(
                                    fontSize: fontSize.small,
                                  ),
                                ),
                              ),
                              // Pilihan ini cuma relevan kalau tiketnya lebih dari 1 —
                              // qty 1 selalu satu nama saja, tidak perlu pilihan apa pun.
                              if (banyakTiket)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal:
                                        layoutStyle.defaultMargin - 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: RadioListTile<bool>(
                                          value: false,
                                          groupValue: samaSemua,
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          visualDensity: VisualDensity.compact,
                                          title: Text(
                                            'Isi per anak',
                                            style: textStyle.blackText
                                                .copyWith(
                                              fontSize: fontSize.small,
                                            ),
                                          ),
                                          onChanged: (_) =>
                                              cart.setApplyNameForAll(false),
                                        ),
                                      ),
                                      Expanded(
                                        child: RadioListTile<bool>(
                                          value: true,
                                          groupValue: samaSemua,
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          visualDensity: VisualDensity.compact,
                                          title: Text(
                                            'Sama untuk semua',
                                            style: textStyle.blackText
                                                .copyWith(
                                              fontSize: fontSize.small,
                                            ),
                                          ),
                                          onChanged: (_) =>
                                              cart.setApplyNameForAll(true),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (samaSemua)
                                CustomTextBox(
                                  height: layoutStyle.blockVertical * 6.5,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: layoutStyle.defaultMargin,
                                    vertical: layoutStyle.defaultMargin / 4,
                                  ),
                                  obscureText: false,
                                  border: Border.all(
                                    color: colorStyle.grey,
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    layoutStyle.defaultMargin / 2,
                                  ),
                                  label: Text(
                                    'Nama Anak (berlaku untuk ${cart.playgroundTicketQty} tiket)',
                                    style: textStyle.greyText.copyWith(
                                      fontSize: fontSize.small,
                                    ),
                                  ),
                                  controller: cart.childNameControllerAt(0),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan nama anak',
                                    hintStyle: textStyle.greyText,
                                    border: InputBorder.none,
                                  ),
                                  keyboardType: TextInputType.text,
                                )
                              else
                                ...List.generate(
                                  cart.playgroundTicketQty,
                                  // Tanggal lahir bersebelahan dengan namanya supaya pasangan
                                  // nama-tanggal tidak bisa tertukar antar anak.
                                  (i) => Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: CustomTextBox(
                                          height:
                                              layoutStyle.blockVertical * 6.5,
                                          margin: EdgeInsets.symmetric(
                                            horizontal:
                                                layoutStyle.defaultMargin,
                                            vertical:
                                                layoutStyle.defaultMargin / 4,
                                          ),
                                          obscureText: false,
                                          border: Border.all(
                                            color: colorStyle.grey,
                                            width: 1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            layoutStyle.defaultMargin / 2,
                                          ),
                                          label: Text(
                                            'Nama Anak ${i + 1}',
                                            style:
                                                textStyle.greyText.copyWith(
                                              fontSize: fontSize.small,
                                            ),
                                          ),
                                          controller:
                                              cart.childNameControllerAt(i),
                                          decoration: InputDecoration(
                                            hintText:
                                                'Masukkan nama anak ke-${i + 1}',
                                            hintStyle: textStyle.greyText,
                                            border: InputBorder.none,
                                          ),
                                          keyboardType: TextInputType.text,
                                        ),
                                      ),
                                      Expanded(
                                        child: cart.pakaiNoGelang
                                            ? kotakNoGelang(cart, i)
                                            : kotakTanggalLahir(
                                                label: 'Tgl Lahir ${i + 1}',
                                                nilai: cart.childDobAt(i),
                                                onPilih: (nilai) =>
                                                    cart.setChildDob(i, nilai),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              // "Sama untuk semua" hanya menyamakan nama; tiap
                              // anak tetap memakai gelangnya sendiri.
                              if (samaSemua && cart.pakaiNoGelang)
                                ...List.generate(
                                  cart.playgroundTicketQty,
                                  (i) => kotakNoGelang(cart, i),
                                ),
                              SizedBox(height: layoutStyle.defaultMargin / 2),
                            ],
                          );
                        },
                      ),
                      SizedBox(
                        height: layoutStyle.defaultMargin / 2,
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: layoutStyle.defaultMargin,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pilih Pembayaran',
                              style: textStyle.greyText.copyWith(
                                fontSize: fontSize.small,
                              ),
                              textAlign: TextAlign.start,
                            ),
                            Row(
                              children: [
                                Text(
                                  'Split Pembayaran',
                                  style: textStyle.greyText.copyWith(
                                    fontSize: fontSize.small,
                                  ),
                                ),
                                Obx(
                                  () => Switch(
                                    value: controller.isSplitPayment.value,
                                    activeColor: colorStyle.primary,
                                    onChanged: (val) =>
                                        controller.doToggleSplitPayment(val),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: layoutStyle.defaultMargin / 2,
                      ),
                      // Toggle Split Pembayaran AKTIF: tampilkan HANYA dropdown
                      // Metode 1/Metode 2 (splitPaymentSection) -- grid metode
                      // tunggal di bawah TIDAK dirender sama sekali, supaya
                      // kasir tidak dihadapkan 2 cara memilih metode bayar
                      // sekaligus. Sebelumnya grid-nya tetap muncul di bawah
                      // dropdown split karena kondisi if/else-nya hanya
                      // mengecek "!isSplitPayment && isLoading" -- begitu
                      // isSplitPayment true, baris itu otomatis false dan
                      // jatuh ke else (grid), bukan ikut tersembunyi.
                      Obx(
                        () => controller.isSplitPayment.value
                            ? splitPaymentSection()
                            : controller.isLoadingPayment.value
                                ? Container(
                                    margin: EdgeInsets.symmetric(
                                      vertical: layoutStyle.defaultMargin / 2,
                                    ),
                                    alignment: Alignment.centerLeft,
                                    width: layoutStyle.blockHorizontal * 3,
                                    height: layoutStyle.blockVertical * 5,
                                    child: loading.simpleLoading(),
                                  )
                                : Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: layoutStyle.defaultMargin,
                                    ),
                                    child: GridView.builder(
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisSpacing:
                                            layoutStyle.defaultMargin / 2,
                                        mainAxisSpacing:
                                            layoutStyle.defaultMargin / 2,
                                        crossAxisCount: 3,
                                        childAspectRatio: 2,
                                      ),
                                      itemCount: controller.paymentType.length,
                                      itemBuilder: (context, index) {
                                        return SizedBox(
                                          height: layoutStyle.blockVertical * 2,
                                          child: cardPayment(
                                            controller.paymentType[index],
                                          ),
                                        );
                                      },
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                    ),
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
