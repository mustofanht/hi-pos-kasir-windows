/// Paket Membership Bundle (Setup Transaction > Membership Bundle) seperti
/// dikirim `GET membership_bundle_package/kasir`. Satu paket bisa memberi kuota
/// di lebih dari satu lokasi (mis. Playground + Kolam Renang).
class MembershipBundle {
  int? mbId;
  String? mbCode;
  String? mbName;
  String? mbUnitName;
  String? mbDesc;
  String? mbImgPath;
  double? mbNormalPrice;
  double? mbPrice;
  int? mbValidDays;
  int? mbGraceDays;
  String? mbPromoStartDate;
  String? mbPromoEndDate;
  List<MembershipBundleBenefit> benefits;

  MembershipBundle({
    this.mbId,
    this.mbCode,
    this.mbName,
    this.mbUnitName,
    this.mbDesc,
    this.mbImgPath,
    this.mbNormalPrice,
    this.mbPrice,
    this.mbValidDays,
    this.mbGraceDays,
    this.mbPromoStartDate,
    this.mbPromoEndDate,
    this.benefits = const [],
  });

  factory MembershipBundle.fromJson(Map<String, dynamic> json) =>
      MembershipBundle(
        mbId: json['mbId'],
        mbCode: json['mbCode'],
        mbName: json['mbName'],
        mbUnitName: json['mbUnitName'],
        mbDesc: json['mbDesc'],
        mbImgPath: json['mbImgPath'],
        mbNormalPrice: (json['mbNormalPrice'] as num?)?.toDouble(),
        mbPrice: (json['mbPrice'] as num?)?.toDouble(),
        mbValidDays: json['mbValidDays'],
        mbGraceDays: json['mbGraceDays'],
        mbPromoStartDate: json['mbPromoStartDate']?.toString(),
        mbPromoEndDate: json['mbPromoEndDate']?.toString(),
        benefits: json['benefits'] is List
            ? (json['benefits'] as List)
                .map((e) => MembershipBundleBenefit.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );
}

/// Satu "dompet" kuota dalam paket: lokasi (+ opsional tiket tertentu) dan kuotanya.
class MembershipBundleBenefit {
  int? locId;
  String? locName;
  String? ticketName;
  int? quota;
  String? note;

  MembershipBundleBenefit({
    this.locId,
    this.locName,
    this.ticketName,
    this.quota,
    this.note,
  });

  factory MembershipBundleBenefit.fromJson(Map<String, dynamic> json) =>
      MembershipBundleBenefit(
        locId: json['locId'],
        locName: json['locName'],
        ticketName: json['ticketName'],
        quota: json['quota'],
        note: json['note'],
      );
}

/// Kartu Membership Bundle milik member (trn_membership_bundle_card), untuk
/// daftar di menu Membership Bundle kasir.
class MembershipBundleCard {
  int? mbcId;
  String? mbcCardNo;
  String? mbName;
  String? mbcCustName;
  String? mbcCustPhone;
  String? mbcStartDate;
  String? mbcEndDate;

  /// AKTIF, BEKU (masa pakai habis, masih dalam tenggang), HANGUS, atau BATAL.
  String? mbcState;
  List<MembershipBundleCardQuota> quotas;

  MembershipBundleCard({
    this.mbcId,
    this.mbcCardNo,
    this.mbName,
    this.mbcCustName,
    this.mbcCustPhone,
    this.mbcStartDate,
    this.mbcEndDate,
    this.mbcState,
    this.quotas = const [],
  });

  factory MembershipBundleCard.fromJson(Map<String, dynamic> json) =>
      MembershipBundleCard(
        mbcId: json['mbcId'],
        mbcCardNo: json['mbcCardNo'],
        mbName: json['mbName'],
        mbcCustName: json['mbcCustName'],
        mbcCustPhone: json['mbcCustPhone'],
        mbcStartDate: json['mbcStartDate']?.toString(),
        mbcEndDate: json['mbcEndDate']?.toString(),
        mbcState: json['mbcState'],
        quotas: json['quotas'] is List
            ? (json['quotas'] as List)
                .map((e) => MembershipBundleCardQuota.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );

  /// Ringkasan sisa kuota per dompet, mis. "Gogoplay 8/12, Aloha 12/12".
  String get ringkasanKuota => quotas
      .map((q) =>
          '${q.locName ?? '-'} ${q.remainingQuota ?? 0}/${q.totalQuota ?? 0}')
      .join(', ');
}

class MembershipBundleCardQuota {
  String? locName;
  int? totalQuota;
  int? remainingQuota;

  MembershipBundleCardQuota({this.locName, this.totalQuota, this.remainingQuota});

  factory MembershipBundleCardQuota.fromJson(Map<String, dynamic> json) =>
      MembershipBundleCardQuota(
        locName: json['locName'],
        totalQuota: json['totalQuota'],
        remainingQuota: json['remainingQuota'],
      );
}
