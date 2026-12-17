part of 'main_service.dart';

class AuthService {
  Future<Either<String, AuthToken>> signIn({
    required SignInModel requestData,
  }) async {
    var path = "users/login";

    final Uri uri = source.baseUri(path: path);

    final response = await http.post(
      uri,
      body: json.encode(requestData.toJson()),
      headers: common.generateHeader(contentType: 'application/json'),
    );

    logger.responseLog(uri, response);

    if (response.statusCode == 200) {
      final result = AuthToken.fromJson(
        json.decode(response.body),
      );

      return Right(result);
    } else {
      return Left(common.getMetadataMessages(response.body));
    }
  }

  Future<Either<String, String>> lastLogout({
    required AuthToken authToken,
    required String userId,
  }) async {
    var path = "users/last_logout/${userId}";

    final Uri uri = source.baseUri(path: path);

    final response = await http.patch(
      uri,
      headers: common.generateHeader(sessionToken: authToken),
    );

    logger.responseLog(uri, response);

    if (response.statusCode == 200) {
      return Right(common.getMetadataMessages(response.body));
    } else {
      return Left(common.getMetadataMessages(response.body));
    }
  }

  /// Keterangan satu lokasi dari master lokasi.
  ///
  /// Alamat, telepon, dan email dipakai kepala struk (termasuk struk
  /// settlement shift); `logoStruk` (`locLogoPath`) dipakai kepala struk
  /// cetak, berbeda dari `logoPelanggan` (`locCustLogoPath`) yang dipakai
  /// bilah atas layar pelanggan. Semuanya datang dari satu permintaan yang
  /// sama karena sumbernya memang satu baris lokasi.
  Future<Either<String, ({String? alamat, String? telepon, String? email, String? logoStruk, String? logoPelanggan, String? teksPelanggan, String? kodeTiket, String? kodeGelang})>>
      getKontakLokasi({
    required AuthToken authToken,
    required int locId,
  }) async {
    final uri = source.baseUri(path: "mst_location/$locId");

    final response = await http.get(
      uri,
      headers: common.generateHeader(sessionToken: authToken),
    );

    logger.responseLog(uri, response);

    if (response.statusCode == 200) {
      final data = json.decode(response.body)['data'];
      if (data is! Map) return const Left('Data lokasi kosong');
      return Right((
        alamat: data['locAddress']?.toString(),
        telepon: data['locPhone']?.toString(),
        email: data['locEmail']?.toString(),
        logoStruk: data['locLogoPath']?.toString(),
        logoPelanggan: data['locCustLogoPath']?.toString(),
        teksPelanggan: data['locCustWelcomeText']?.toString(),
        // QR | BARCODE. Kosong (server lama) = QR.
        kodeTiket: data['locTicketCodeType']?.toString(),
        kodeGelang: data['locWristbandCodeType']?.toString(),
      ));
    } else {
      return Left(common.getMetadataMessages(response.body));
    }
  }

  /// Kategori yang dilayani sebuah lokasi (mst_location_category), mis.
  /// `[PLGRD, KELAS]`. Dipakai menentukan tab yang tampil di halaman jual.
  Future<Either<String, List<String>>> getKategoriLokasi({
    required AuthToken authToken,
    required int locId,
  }) async {
    final hasil = await getInfoMenuLokasi(authToken: authToken, locId: locId);
    return hasil.isLeft ? Left(hasil.left) : Right(hasil.right.kategori);
  }

  /// Kategori lokasi + flag yang menentukan menu sidebar kasir, dari satu
  /// panggilan `mst_location/{locId}`. `bundleKasir` = Master Lokasi
  /// menyalakan "Tampilkan Membership Bundle di Kasir" (loc_is_bundle_kasir).
  Future<Either<String, ({List<String> kategori, bool bundleKasir})>>
      getInfoMenuLokasi({
    required AuthToken authToken,
    required int locId,
  }) async {
    final uri = source.baseUri(path: "mst_location/$locId");

    final response = await http.get(
      uri,
      headers: common.generateHeader(sessionToken: authToken),
    );

    logger.responseLog(uri, response);

    if (response.statusCode == 200) {
      final data = json.decode(response.body)['data'];
      if (data is! Map) return const Left('Data lokasi kosong');
      final List<String> kategori = [];
      final daftar = data['locCategories'];
      if (daftar is List) {
        for (final k in daftar) {
          final teks = '$k'.trim().toUpperCase();
          if (teks.isNotEmpty) kategori.add(teks);
        }
      }
      // Lokasi lama yang belum punya baris mst_location_category.
      final utama = data['locCategory']?.toString().trim().toUpperCase();
      if (kategori.isEmpty && utama != null && utama.isNotEmpty) {
        kategori.add(utama);
      }
      final bundleKasir =
          '${data['locIsBundleKasir'] ?? ''}'.trim().toUpperCase() == 'Y';
      return Right((kategori: kategori, bundleKasir: bundleKasir));
    } else {
      return Left(common.getMetadataMessages(response.body));
    }
  }

  Future<Either<String, BaseResponse<UserEntity>>> getUserInformation({
    required AuthToken authToken,
    required String userId,
  }) async {
    var path = "users/${userId}";

    final uri = source.baseUri(path: path);

    final response = await http.get(
      uri,
      headers: common.generateHeader(sessionToken: authToken),
    );

    logger.responseLog(uri, response);

    if (response.statusCode == 200) {
      BaseResponse<UserEntity> result = BaseResponse<UserEntity>.fromJson(
        json.decode(response.body),
        (data) => UserEntity.fromJson(data),
      );
      return Right(result);
    } else {
      return Left(common.getMetadataMessages(response.body));
    }
  }
}
