import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jaya_propertiy/app/utils/common/app_common.dart';
import 'package:jaya_propertiy/app/utils/constant/assets_constant.dart';
import 'package:jaya_propertiy/app/utils/styles/theme_style.dart';
import 'package:jaya_propertiy/domain/entities/member/membership_bundle.dart';
import 'package:jaya_propertiy/presentation/components/custom_button.dart';
import 'package:jaya_propertiy/presentation/components/custom_dialog.dart';
import 'package:jaya_propertiy/presentation/components/custom_empty_data.dart';
import 'package:jaya_propertiy/presentation/components/custom_loading.dart';
import 'package:jaya_propertiy/presentation/components/custom_text_box.dart';
import 'package:jaya_propertiy/presentation/controllers/modules/membership_bundle/membership_bundle_page_controller.dart';

/// Menu Membership Bundle di kasir. Polanya sama dengan menu Member:
/// daftar kartu (dengan tombol Add) -> pilih paket + cart di kanan.
/// Daftar kartu sengaja TANPA kolom lokasi.
class MembershipBundlePage extends GetView<MembershipBundlePageController> {
  const MembershipBundlePage({super.key});

  @override
  Widget build(BuildContext context) {
    layoutStyle.init(context);
    return Obx(
      () => controller.halaman.value == HalamanBundle.daftar
          ? _DaftarKartu(controller: controller)
          : _PilihPaket(controller: controller),
    );
  }
}

ButtonStyle _gayaTombolIkon(Color warna) => ButtonStyle(
      minimumSize: MaterialStateProperty.all(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: MaterialStateProperty.all(EdgeInsets.zero),
      backgroundColor: MaterialStateProperty.all(warna),
      overlayColor:
          MaterialStateProperty.all(colorStyle.black.withOpacity(0.1)),
      shape: MaterialStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(layoutStyle.defaultMargin / 2),
        ),
      ),
    );

// =============================================================== daftar kartu

class _Kolom {
  final String judul;
  final int flex;
  final Alignment align;
  const _Kolom(this.judul, this.flex, [this.align = Alignment.centerLeft]);
}

const _kolom = [
  _Kolom('Nomer', 3),
  _Kolom('Nama', 3),
  _Kolom('No HP', 2),
  _Kolom('Paket', 3),
  _Kolom('Masa Berlaku', 2, Alignment.center),
  _Kolom('Status', 2, Alignment.center),
  _Kolom('Sisa Kuota', 3),
];

class _DaftarKartu extends StatelessWidget {
  final MembershipBundlePageController controller;
  const _DaftarKartu({required this.controller});

  Widget _header() {
    final tinggi = layoutStyle.blockVertical * 6.5;
    return Row(
      children: [
        Expanded(
          child: CustomTextBox(
            height: tinggi,
            margin:
                EdgeInsets.symmetric(vertical: layoutStyle.defaultMargin / 4),
            obscureText: false,
            border: Border.all(color: colorStyle.grey, width: 1),
            borderRadius: BorderRadius.circular(layoutStyle.defaultMargin / 2),
            controller: controller.searchController,
            onChanged: (val) {},
            decoration: InputDecoration(
              hintText: 'Cari nomor kartu, nama, atau No HP',
              hintStyle: textStyle.greyText,
              border: InputBorder.none,
            ),
            keyboardType: TextInputType.text,
          ),
        ),
        SizedBox(width: layoutStyle.defaultMargin),
        CustomButton(
          width: tinggi,
          height: tinggi,
          margin: EdgeInsets.symmetric(vertical: layoutStyle.defaultMargin / 2),
          onPressed: () => controller.cari(),
          style: _gayaTombolIkon(colorStyle.blue),
          label: Icon(Icons.search, color: colorStyle.white),
        ),
        CustomButton(
          width: tinggi,
          height: tinggi,
          margin: EdgeInsets.symmetric(
            vertical: layoutStyle.defaultMargin / 2,
            horizontal: layoutStyle.defaultMargin,
          ),
          onPressed: () => controller.tambah(),
          style: _gayaTombolIkon(colorStyle.blue),
          label: Icon(Icons.add, color: colorStyle.white),
        ),
      ],
    );
  }

  Widget _status(String? state) {
    final warna = switch (state) {
      'AKTIF' => colorStyle.green,
      'BEKU' => Colors.orange,
      _ => colorStyle.grey,
    };
    final label = switch (state) {
      'AKTIF' => 'Aktif',
      'BEKU' => 'Beku',
      'HANGUS' => 'Hangus',
      'BATAL' => 'Batal',
      _ => state ?? '-',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: colorStyle.white)),
    );
  }

  Widget _baris(MembershipBundleCard e) {
    final nilai = <Widget>[
      Text(e.mbcCardNo ?? '-'),
      Text(e.mbcCustName ?? '-'),
      Text(e.mbcCustPhone ?? '-'),
      Text(e.mbName ?? '-'),
      Text(e.mbcEndDate ?? '-'),
      _status(e.mbcState),
      Text(e.ringkasanKuota.isEmpty ? '-' : e.ringkasanKuota),
    ];
    return Container(
      padding: EdgeInsets.symmetric(vertical: layoutStyle.defaultMargin / 2),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colorStyle.lightGrey, width: 1),
        ),
      ),
      child: Row(
        children: List.generate(
          _kolom.length,
          (i) => Expanded(
            flex: _kolom[i].flex,
            child: Container(
              alignment: _kolom[i].align,
              padding: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin / 2,
                vertical: layoutStyle.defaultMargin / 4,
              ),
              child: nilai[i],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabel() {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(layoutStyle.defaultMargin),
          color: colorStyle.lightGrey,
          child: Row(
            children: _kolom
                .map((k) => Expanded(
                      flex: k.flex,
                      child: Container(
                        alignment: k.align,
                        margin: EdgeInsets.symmetric(
                          horizontal: layoutStyle.defaultMargin / 3,
                        ),
                        child: Text(
                          k.judul,
                          style: textStyle.blackText
                              .copyWith(fontWeight: fontWeight.bold),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ),
        Expanded(
          child: Obx(
            () => controller.isLoadingKartu.value &&
                    controller.kartuList.isEmpty
                ? Center(child: loading.simpleLoading())
                : RefreshIndicator(
                    onRefresh: controller.muatKartu,
                    child: controller.kartuList.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(height: layoutStyle.defaultMargin * 4),
                              const CustomEmptyData(),
                            ],
                          )
                        : ListView(
                            controller: controller.scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.symmetric(
                              horizontal: layoutStyle.defaultMargin,
                            ),
                            children: controller.kartuList.map(_baris).toList(),
                          ),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(layoutStyle.defaultMargin / 2),
      child: Column(
        children: [
          _header(),
          SizedBox(height: layoutStyle.defaultMargin),
          Expanded(
            child: Container(
              width: layoutStyle.screenWidth,
              padding: EdgeInsets.all(layoutStyle.defaultMargin),
              decoration: BoxDecoration(
                border: Border.all(width: 1, color: colorStyle.black),
                borderRadius: BorderRadius.all(
                  Radius.circular(layoutStyle.defaultMargin / 5),
                ),
                color: colorStyle.white,
              ),
              child: _tabel(),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================== pilih paket

class _PilihPaket extends StatelessWidget {
  final MembershipBundlePageController controller;
  const _PilihPaket({required this.controller});

  Widget _header() {
    return Row(
      children: [
        SizedBox(
          width: layoutStyle.blockHorizontal * 4,
          height: layoutStyle.blockVertical * 6.5,
          child: CustomButton(
            onPressed: () => controller.kembali(),
            style: ButtonStyle(
              backgroundColor: MaterialStateProperty.all(colorStyle.white),
              foregroundColor: MaterialStateProperty.all(colorStyle.primary),
              overlayColor: MaterialStateProperty.all(
                  colorStyle.primary.withOpacity(0.1)),
              side: MaterialStateProperty.all(
                  BorderSide(color: colorStyle.primary, width: 1)),
              padding: MaterialStateProperty.all(
                  EdgeInsets.all(layoutStyle.defaultMargin / 5)),
              elevation: MaterialStateProperty.all(0),
            ),
            label: const Icon(Icons.arrow_back),
            height: double.infinity,
          ),
        ),
        Expanded(
          child: Center(
            child: Text(
              'Membership Apps',
              style: textStyle.blackText.copyWith(
                fontSize: fontSize.title,
                fontWeight: fontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartuPaket(MembershipBundle p) {
    final dipilih = controller.cart.value?.mbId == p.mbId;
    final adaDiskon = p.mbNormalPrice != null &&
        p.mbPrice != null &&
        p.mbNormalPrice! > p.mbPrice!;
    return InkWell(
      onTap: () => controller.pilihPaket(p),
      child: Container(
        padding: EdgeInsets.all(layoutStyle.defaultMargin / 1.5),
        decoration: BoxDecoration(
          color: colorStyle.white,
          border: Border.all(
            color: dipilih
                ? colorStyle.primary
                : colorStyle.primary.withOpacity(0.3),
            width: dipilih ? 2 : 1,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.mbName ?? '-',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize.body,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: layoutStyle.defaultMargin / 3),
            if (adaDiskon)
              Text(
                'Rp ${common.currencyFormat(p.mbNormalPrice!)}',
                style: TextStyle(
                  fontSize: fontSize.small,
                  color: Colors.grey,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            Text(
              'Rp ${common.currencyFormat(p.mbPrice ?? 0)}',
              style: TextStyle(
                fontSize: fontSize.title,
                fontWeight: FontWeight.bold,
                color: colorStyle.primary,
              ),
            ),
            Text(
              'Berlaku ${p.mbValidDays ?? '-'} hari',
              style: TextStyle(fontSize: fontSize.small),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: p.benefits
                    .map((b) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${b.quota ?? 0}x ${b.locName ?? '-'}'
                            '${(b.ticketName ?? '').isNotEmpty ? ' (${b.ticketName})' : ''}',
                            style: TextStyle(fontSize: fontSize.small),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _daftarPaket() {
    if (controller.isLoadingPaket.value) return loading.simpleLoading();
    if (controller.paketList.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: layoutStyle.defaultMargin * 4),
        child: const CustomEmptyData(),
      );
    }
    // Selalu 3 kartu per baris. Lebar area ini hanya dua pertiga layar (sisanya
    // cart), jadi batas lebar layar sebelumnya membuat kebanyakan perangkat
    // hanya mendapat 2 kartu. Tinggi dibuat tetap agar kartu tidak ikut
    // memendek saat lebarnya menyempit.
    return GridView.builder(
      padding: EdgeInsets.all(layoutStyle.defaultMargin),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 260,
      ),
      itemCount: controller.paketList.length,
      itemBuilder: (_, i) => _kartuPaket(controller.paketList[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colorStyle.white,
      padding: EdgeInsets.symmetric(horizontal: layoutStyle.defaultMargin / 2),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: layoutStyle.defaultMargin / 2,
              ),
              child: Column(
                children: [
                  _header(),
                  Expanded(child: Obx(() => _daftarPaket())),
                ],
              ),
            ),
          ),
          _CartBundle(controller: controller),
        ],
      ),
    );
  }
}

// =============================================================== cart

class _CartBundle extends StatelessWidget {
  final MembershipBundlePageController controller;
  const _CartBundle({required this.controller});

  Widget _kosong() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            assetsConstant.imgEmptyBox,
            width: layoutStyle.safeBlockHorizontal * 12,
            height: layoutStyle.safeBlockVertical * 12,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text('Img Not Found'),
          ),
          SizedBox(height: layoutStyle.defaultMargin),
          Text(
            'Belum Ada Pesanan',
            style: TextStyle(
              fontSize: fontSize.title,
              fontWeight: fontWeight.bold,
            ),
          ),
          SizedBox(height: layoutStyle.defaultMargin),
          Text(
            'Pilih paket Membership Apps',
            style: TextStyle(fontSize: fontSize.subtitle),
          ),
        ],
      ),
    );
  }

  Widget _isi(MembershipBundle p) {
    return ListView(
      padding: EdgeInsets.all(layoutStyle.defaultMargin),
      children: [
        Container(
          padding: EdgeInsets.all(layoutStyle.defaultMargin / 2),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colorStyle.lightGrey, width: 1),
            ),
          ),
          child: Text(
            'Membership Apps',
            style: TextStyle(fontSize: fontSize.subtitle),
          ),
        ),
        SizedBox(height: layoutStyle.defaultMargin),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(p.mbName ?? '-', softWrap: true)),
            Text(
              'Rp.${common.currencyFormat(p.mbPrice ?? 0)}',
              style: textStyle.blackText,
            ),
            // Ikon trash yang sama dengan cart tiket biasa. Tidak ada tombol
            // tambah: satu transaksi hanya untuk satu pendaftar.
            CustomButton(
              onPressed: controller.hapusDariCart,
              margin: EdgeInsets.symmetric(
                horizontal: layoutStyle.defaultMargin / 10,
              ),
              style: ButtonStyle(
                backgroundColor:
                    MaterialStateProperty.all<Color>(colorStyle.transparent),
                foregroundColor:
                    MaterialStateProperty.all<Color>(colorStyle.transparent),
                overlayColor:
                    MaterialStateProperty.all<Color>(colorStyle.transparent),
                side: MaterialStateProperty.all<BorderSide>(
                  BorderSide(color: colorStyle.transparent, width: 1),
                ),
                padding: MaterialStateProperty.all<EdgeInsetsGeometry>(
                  const EdgeInsets.all(0),
                ),
                elevation: MaterialStateProperty.all<double>(0),
              ),
              label: Image.asset(
                assetsConstant.icDelete,
                fit: BoxFit.contain,
              ),
              width: layoutStyle.blockHorizontal * 3,
              height: layoutStyle.blockVertical * 5,
            ),
          ],
        ),
        ...p.benefits.map((b) => Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${b.quota ?? 0}x ${b.locName ?? '-'}'
                '${(b.ticketName ?? '').isNotEmpty ? ' (${b.ticketName})' : ''}',
                style: TextStyle(fontSize: fontSize.small, color: Colors.grey),
              ),
            )),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    final tinggi = layoutStyle.blockVertical * 6.5;
    final adaIsi = controller.cart.value != null;
    return Container(
      padding: EdgeInsets.all(layoutStyle.defaultMargin),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(width: 1, color: colorStyle.lightGrey)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: colorStyle.black,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize.header * 1.5,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Rp.${common.currencyFormat(controller.total)}',
                  style: TextStyle(
                    color: colorStyle.black,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize.header * 1.5,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: layoutStyle.defaultMargin),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  onPressed: () {
                    dialog.dialogDelete(
                      title: 'Warning',
                      msg:
                          'Apakah anda yakin akan membatalkan proses order di atas?',
                      onYes: () {
                        Get.back();
                        controller.batal();
                      },
                    );
                  },
                  style: ButtonStyle(
                    backgroundColor:
                        MaterialStateProperty.all(colorStyle.white),
                    foregroundColor: MaterialStateProperty.all(colorStyle.red),
                    overlayColor: MaterialStateProperty.all(
                        colorStyle.red.withOpacity(0.1)),
                    side: MaterialStateProperty.all(
                        BorderSide(color: colorStyle.red, width: 1)),
                    elevation: MaterialStateProperty.all(0),
                  ),
                  label: const Text('Batal'),
                  height: tinggi,
                ),
              ),
              SizedBox(width: layoutStyle.defaultMargin),
              Expanded(
                child: CustomButton(
                  // Pembayaran bundle dari kasir belum tersedia di tahap ini.
                  onPressed: adaIsi
                      ? () {
                          FocusScope.of(context).unfocus();
                          controller.bayar();
                        }
                      : () {},
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.all(
                        adaIsi ? colorStyle.primary : colorStyle.grey),
                    foregroundColor:
                        MaterialStateProperty.all(colorStyle.white),
                    elevation: MaterialStateProperty.all(0),
                  ),
                  label: const Text('Bayar'),
                  height: tinggi,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        width: layoutStyle.screenWidth / 3,
        height: layoutStyle.screenHeight,
        color: colorStyle.white,
        child: Column(
          children: [
            Container(
              height: 50,
              padding:
                  EdgeInsets.symmetric(horizontal: layoutStyle.defaultMargin),
              alignment: Alignment.centerLeft,
              child: Text(
                'PENDAFTARAN',
                style: TextStyle(
                  color: colorStyle.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize.header,
                ),
              ),
            ),
            Expanded(
              child: controller.cart.value == null
                  ? _kosong()
                  : _isi(controller.cart.value!),
            ),
            _footer(context),
          ],
        ),
      ),
    );
  }
}
