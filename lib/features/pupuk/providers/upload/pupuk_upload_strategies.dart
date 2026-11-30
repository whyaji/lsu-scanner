import '../../../../core/database/models/kirim_dari_estate.dart';
import '../../../../core/database/models/kirim_dari_sub_station.dart';
import '../../../../core/database/models/kirim_lab.dart';
import '../../../../core/database/models/kirim_sertifikat_estate.dart';
import '../../../../core/database/models/sample_disposition.dart';
import '../../../../core/database/daos/sample_disposition_dao.dart';
import '../../../../core/database/daos/kirim_dari_estate_dao.dart';
import '../../../../core/database/daos/kirim_dari_sub_station_dao.dart';
import '../../../../core/database/daos/kirim_lab_dao.dart';
import '../../../../core/database/daos/kirim_sertifikat_estate_dao.dart';
import '../../../../core/network/models/pupuk_upload_models.dart';
import '../../constants/pupuk_activity_types.dart';
import 'status_table_strategy.dart';

class KirimDariEstateUploadStrategy
    extends StatusTableUploadStrategy<KirimDariEstate> {
  KirimDariEstateUploadStrategy(KirimDariEstateDao super.table, super.uploadApi);

  @override
  String get type => kKirimDariEstate;

  @override
  UploadTypeResult resultOf(SampelPupukUploadResponse response) =>
      response.kirimDariEstate;

  @override
  int idOf(KirimDariEstate row) => row.id!;

  @override
  int dataSampelPupukIdOf(KirimDariEstate row) => row.dataSampelPupukId;

  @override
  String kodeSampelOf(KirimDariEstate row) => row.kodeSampel;

  @override
  List<String> localFiles(List<KirimDariEstate> group) {
    final foto = group.first.fotoKirimDariEstate;
    return foto != null && foto.isNotEmpty ? [foto] : const [];
  }

  @override
  Map<String, dynamic> buildItem(KirimDariEstate row, List<String> serverFiles) =>
      KirimDariEstateItem(
        id: row.id!,
        dataSampelPupukId: row.dataSampelPupukId,
        kodeSampel: row.kodeSampel,
        tanggalKirimDariEstate: row.tanggalKirimDariEstate,
        fotoKirimDariEstate: serverFiles.firstOrNull ?? row.fotoKirimDariEstate,
        namaPengirim: row.namaPengirim,
      ).toJson();
}

/// Rows with the same no. surat and local photo share one photo upload.
class KirimDariSubStationUploadStrategy
    extends StatusTableUploadStrategy<KirimDariSubStation> {
  KirimDariSubStationUploadStrategy(
    KirimDariSubStationDao super.table,
    super.uploadApi,
  );

  @override
  String get type => kKirimDariSubStation;

  @override
  UploadTypeResult resultOf(SampelPupukUploadResponse response) =>
      response.kirimDariSubStation;

  @override
  int idOf(KirimDariSubStation row) => row.id!;

  @override
  int dataSampelPupukIdOf(KirimDariSubStation row) => row.dataSampelPupukId;

  @override
  String kodeSampelOf(KirimDariSubStation row) => row.kodeSampel;

  @override
  List<String> localFiles(List<KirimDariSubStation> group) {
    final foto = group.first.fotoKirimDariSubStation;
    return foto != null && foto.isNotEmpty ? [foto] : const [];
  }

  @override
  Map<String, dynamic> buildItem(
    KirimDariSubStation row,
    List<String> serverFiles,
  ) =>
      KirimDariSubStationItem(
        id: row.id!,
        dataSampelPupukId: row.dataSampelPupukId,
        kodeSampel: row.kodeSampel,
        tanggalKirimDariSubStation: row.tanggalKirimDariSubStation,
        fotoKirimDariSubStation:
            serverFiles.firstOrNull ?? row.fotoKirimDariSubStation,
        namaPengirimSubStation: row.namaPengirimSubStation,
      ).toJson();
}

class KirimLabUploadStrategy extends StatusTableUploadStrategy<KirimLab> {
  KirimLabUploadStrategy(KirimLabDao super.table, super.uploadApi);

  @override
  String get type => kKirimLab;

  @override
  UploadTypeResult resultOf(SampelPupukUploadResponse response) =>
      response.kirimLab;

  @override
  int idOf(KirimLab row) => row.id!;

  @override
  int dataSampelPupukIdOf(KirimLab row) => row.dataSampelPupukId;

  @override
  String kodeSampelOf(KirimLab row) => row.kodeSampel;

  String _groupKey(KirimLab row) {
    final noSurat = row.noSurat?.trim() ?? '';
    final foto = row.fotoKirimLab?.trim() ?? '';
    if (foto.isEmpty) return 'no-foto:${row.id}';
    if (noSurat.isNotEmpty) return 'batch:$noSurat|$foto';
    return 'foto:$foto';
  }

  @override
  List<List<KirimLab>> groupRows(List<KirimLab> rows) {
    final groups = <String, List<KirimLab>>{};
    for (final row in rows) {
      groups.putIfAbsent(_groupKey(row), () => []).add(row);
    }
    return groups.values.toList();
  }

  @override
  List<String> localFiles(List<KirimLab> group) {
    final foto = group.first.fotoKirimLab?.trim() ?? '';
    return foto.isNotEmpty ? [foto] : const [];
  }

  @override
  Map<String, dynamic> buildItem(KirimLab row, List<String> serverFiles) =>
      KirimLabItem(
        id: row.id!,
        dataSampelPupukId: row.dataSampelPupukId,
        kodeSampel: row.kodeSampel,
        noSurat: row.noSurat,
        tanggalKirimLab: row.tanggalKirimLab,
        fotoKirimLab: serverFiles.firstOrNull ?? row.fotoKirimLab,
      ).toJson();
}

/// Rows with the same local PDF share one upload.
class KirimSertifikatEstateUploadStrategy
    extends StatusTableUploadStrategy<KirimSertifikatEstate> {
  KirimSertifikatEstateUploadStrategy(
    KirimSertifikatEstateDao super.table,
    super.uploadApi,
  );

  @override
  String get type => kKirimSertifikatEstate;

  @override
  String get photoFailureMessage => 'Gagal mengunggah file sertifikat';

  @override
  UploadTypeResult resultOf(SampelPupukUploadResponse response) =>
      response.kirimSertifikatEstate;

  @override
  int idOf(KirimSertifikatEstate row) => row.id!;

  @override
  int dataSampelPupukIdOf(KirimSertifikatEstate row) => row.dataSampelPupukId;

  @override
  String kodeSampelOf(KirimSertifikatEstate row) => row.kodeSampel;

  String _groupKey(KirimSertifikatEstate row) {
    final file = row.fileSertifikat.trim();
    return file.isEmpty ? 'no-file:${row.id}' : 'batch:$file';
  }

  @override
  List<List<KirimSertifikatEstate>> groupRows(
    List<KirimSertifikatEstate> rows,
  ) {
    final groups = <String, List<KirimSertifikatEstate>>{};
    for (final row in rows) {
      groups.putIfAbsent(_groupKey(row), () => []).add(row);
    }
    return groups.values.toList();
  }

  /// Rows of the group that carry the sample D PDF.
  KirimSertifikatEstate? _leadWithSecond(List<KirimSertifikatEstate> group) =>
      group
          .where((row) => (row.fileSertifikat2?.trim() ?? '').isNotEmpty)
          .firstOrNull;

  @override
  List<String> localFiles(List<KirimSertifikatEstate> group) {
    final file = group.first.fileSertifikat.trim();
    if (file.isEmpty) return const [];
    final second = _leadWithSecond(group)?.fileSertifikat2?.trim();
    return [file, ?second];
  }

  @override
  Future<String?> uploadFileAt(
    List<KirimSertifikatEstate> group,
    String path,
    int index,
  ) async {
    if (index == 0) return uploadFile(group, path);
    final lead = _leadWithSecond(group)!;
    final res = await uploadApi.uploadPhotoPupuk(
      filePath: path,
      dataSampelPupukId: lead.dataSampelPupukId,
      kodeSampel: lead.kodeSampel,
      type: '${type}2',
    );
    return res.success ? res.data?.filePath : null;
  }

  @override
  Map<String, dynamic> buildItem(
    KirimSertifikatEstate row,
    List<String> serverFiles,
  ) => KirimSertifikatEstateItem(
    id: row.id!,
    dataSampelPupukId: row.dataSampelPupukId,
    kodeSampel: row.kodeSampel,
    tanggalKirimSertifikatEstate: row.tanggalKirimSertifikatEstate,
    rekomendasi: row.rekomendasi,
    fileSertifikat: serverFiles.firstOrNull ?? row.fileSertifikat,
    fileSertifikat2: (row.fileSertifikat2?.trim() ?? '').isEmpty
        ? null
        : serverFiles.elementAtOrNull(1) ?? row.fileSertifikat2,
  ).toJson();
}

/// Arsip Gudang NT, Keluar Gudang NT and Kirim Lab External.
class SampleDispositionUploadStrategy
    extends StatusTableUploadStrategy<SampleDisposition> {
  SampleDispositionUploadStrategy(
    SampleDispositionDao super.table,
    super.uploadApi,
  );

  @override
  String get type => (table as SampleDispositionDao).type;

  @override
  UploadTypeResult resultOf(SampelPupukUploadResponse response) =>
      response.dispositions[type] ?? UploadTypeResult(success: [], failed: []);

  @override
  int idOf(SampleDisposition row) => row.id!;

  @override
  int dataSampelPupukIdOf(SampleDisposition row) => row.dataSampelPupukId;

  @override
  String kodeSampelOf(SampleDisposition row) => row.kodeSampel;

  @override
  List<String> localFiles(List<SampleDisposition> group) {
    final foto = group.first.foto.trim();
    return foto.isNotEmpty ? [foto] : const [];
  }

  @override
  Map<String, dynamic> buildItem(
    SampleDisposition row,
    List<String> serverFiles,
  ) {
    // `arsipGudangNt` -> `tanggalArsipGudangNt` and `fotoArsipGudangNt`.
    final suffix = '${type[0].toUpperCase()}${type.substring(1)}';
    return {
      'id': row.id!,
      'dataSampelPupukId': row.dataSampelPupukId,
      'kodeSampel': row.kodeSampel,
      'tanggal$suffix': row.tanggal,
      'foto$suffix': serverFiles.firstOrNull ?? row.foto,
      if (row.catatan != null) 'catatan': row.catatan,
    };
  }
}
