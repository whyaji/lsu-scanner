/// RBAC permission slugs — must match backend `permissions.enum.ts`.
abstract final class PermissionConstants {
  static const String dashboard = 'dashboard';

  static const String lsuMobileTerima = 'lsu:mobile-terima';
  static const String lsuMobileSelesai = 'lsu:mobile-selesai';

  static const String pupukMobileKirimEstate = 'pupuk:mobile-kirim-estate';
  static const String pupukMobileKirimSubStation =
      'pupuk:mobile-kirim-sub-station';
  static const String pupukMobileKirimLab = 'pupuk:mobile-kirim-lab';
  static const String pupukMobileKirimSertifikat =
      'pupuk:mobile-kirim-sertifikat';
  static const String pupukMobilePupukLab = 'pupuk:mobile-pupuk-lab';
  static const String pupukMobileArsipGudangNt = 'pupuk:mobile-arsip-gudang-nt';
  static const String pupukMobileKeluarGudangNt =
      'pupuk:mobile-keluar-gudang-nt';
  static const String pupukMobileKirimLabExternal =
      'pupuk:mobile-kirim-lab-external';
}
