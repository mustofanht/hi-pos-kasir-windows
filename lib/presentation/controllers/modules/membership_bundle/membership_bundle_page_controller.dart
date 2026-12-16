import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jaya_propertiy/app/utils/common/logger_util.dart';
import 'package:jaya_propertiy/app/utils/common/session_util.dart';
import 'package:jaya_propertiy/app/utils/constant/string_constant.dart';
import 'package:jaya_propertiy/data/services/main_service.dart';
import 'package:jaya_propertiy/domain/entities/common/pagination.dart';
import 'package:jaya_propertiy/domain/entities/member/membership_bundle.dart';
import 'package:jaya_propertiy/presentation/components/custom_alert.dart';

/// Halaman di dalam menu Membership Bundle, mengikuti pola menu Member:
/// daftar kartu -> tombol Add -> pilih paket (dengan cart di kanan).
enum HalamanBundle { daftar, pilihPaket }

/// Menu sidebar "Membership Bundle" (terpisah dari menu Member).
///
/// Tahap ini sampai cart: kasir melihat kartu bundle yang berlaku di lokasinya,
/// memilih paket, dan melihat totalnya. Pembayaran menyusul (tombol Bayar belum
/// aktif) — kartu bundle baru akan dihubungkan ke kartu member lewat No HP.
class MembershipBundlePageController extends GetxController {
  final _service = MainService();
  final _authToken = Get.arguments[argConstant.authToken];

  final halaman = HalamanBundle.daftar.obs;

  // ---------------------------------------------------------------- daftar kartu
  final searchController = TextEditingController();
  final scrollController = ScrollController();
  final kartuList = <MembershipBundleCard>[].obs;
  final pagination = Pagination().obs;
  final isLoadingKartu = false.obs;

  // ---------------------------------------------------------------- pilih paket
  final paketList = <MembershipBundle>[].obs;
  final isLoadingPaket = false.obs;

  // ---------------------------------------------------------------- cart
  /// Satu transaksi = satu paket; memilih paket lain menggantikan isi cart.
  final cart = Rxn<MembershipBundle>();

  double get total => cart.value?.mbPrice ?? 0;

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    muatKartu();
  }

  @override
  void onClose() {
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    searchController.dispose();
    super.onClose();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    if (scrollController.position.pixels <
        scrollController.position.maxScrollExtent) return;
    final hal = pagination.value.currentPage ?? 0;
    final totalHal = pagination.value.totalPage ?? 0;
    if (!isLoadingKartu.value && hal + 1 < totalHal) {
      muatKartu(page: hal + 1);
    }
  }

  Future<void> muatKartu({int page = 0}) async {
    isLoadingKartu.value = true;
    try {
      final hasil = await _service.member.getMembershipBundleCardInq(
        authToken: _authToken,
        page: page,
        search: searchController.text.trim(),
        locationId: sessionUtil.getLocationIdsQueryParam(),
      );
      hasil.fold(
        (l) {
          logger.safeLog(l);
          if (page == 0) alert.warning('Perhatian', l.toString());
        },
        (r) {
          final data = r.data ?? <MembershipBundleCard>[];
          if (page == 0) {
            kartuList.assignAll(data);
          } else {
            kartuList.addAll(data);
          }
          if (r.pagination != null) pagination.value = r.pagination!;
        },
      );
    } catch (e) {
      logger.safeLog(e);
    }
    isLoadingKartu.value = false;
    update();
  }

  Future<void> cari() => muatKartu();

  /// Tombol Add di daftar kartu: buka pilihan paket, cart dikosongkan.
  void tambah() {
    cart.value = null;
    halaman.value = HalamanBundle.pilihPaket;
    update();
    muatPaket();
  }

  void kembali() {
    cart.value = null;
    halaman.value = HalamanBundle.daftar;
    update();
  }

  /// Paket per lokasi hak akses kasir; backend mengembalikan kosong untuk
  /// lokasi yang flag-nya mati. Paket yang sama bisa datang dari dua lokasi
  /// (benefit Playground + Kolam Renang), jadi digabung per mbId.
  Future<void> muatPaket() async {
    isLoadingPaket.value = true;
    final Map<int, MembershipBundle> paket = {};
    String? pesanGagal;
    try {
      for (final locId in sessionUtil.getLocationIdListForQuery()) {
        final hasil = await _service.member.getMembershipBundleKasir(
          authToken: _authToken,
          locationId: locId,
        );
        hasil.fold(
          (l) {
            logger.safeLog('Paket bundle lokasi $locId gagal dimuat : $l');
            pesanGagal = l;
          },
          (r) {
            for (final p in r) {
              if (p.mbId != null) paket.putIfAbsent(p.mbId!, () => p);
            }
          },
        );
      }
    } catch (e) {
      logger.safeLog(e);
      pesanGagal = 'Terjadi kesalahan saat memuat paket.';
    }
    final daftar = paket.values.toList()
      ..sort((a, b) => (a.mbPrice ?? 0).compareTo(b.mbPrice ?? 0));
    paketList.assignAll(daftar);
    isLoadingPaket.value = false;
    if (daftar.isEmpty && pesanGagal != null) {
      alert.warning('Membership Bundle', pesanGagal!);
    }
    update();
  }

  void pilihPaket(MembershipBundle paket) {
    cart.value = paket;
    update();
  }

  void hapusDariCart() {
    cart.value = null;
    update();
  }

  void batal() {
    kembali();
  }

  void bayar() {
    alert.warning(
      'Membership Bundle',
      'Pembayaran Membership Bundle dari kasir belum tersedia.',
    );
  }
}
