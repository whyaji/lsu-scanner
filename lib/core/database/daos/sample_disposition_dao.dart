import '../models/sample_disposition.dart';
import 'status_table.dart';

/// Local rows of one B/C activity. [type] is its upload key.
class SampleDispositionDao extends SampelActivityTable<SampleDisposition> {
  SampleDispositionDao(super.appDatabase, this.type)
    : super(
        table: tableByType[type]!,
        fromJson: SampleDisposition.fromJson,
        toJson: (row) => row.toJson(),
      );

  /// Keys match `kArsipGudangNt`, `kKeluarGudangNt` and `kKirimLabExternal`.
  static const Map<String, String> tableByType = {
    'arsipGudangNt': 'arsip_gudang_nt',
    'keluarGudangNt': 'keluar_gudang_nt',
    'kirimLabExternal': 'kirim_lab_external',
  };

  final String type;
}
