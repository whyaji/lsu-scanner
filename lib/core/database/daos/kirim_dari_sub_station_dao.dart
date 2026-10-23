import '../models/kirim_dari_sub_station.dart';
import 'status_table.dart';

class KirimDariSubStationDao extends SampelActivityTable<KirimDariSubStation> {
  KirimDariSubStationDao(super.appDatabase)
    : super(
        table: 'kirim_dari_sub_station',
        fromJson: KirimDariSubStation.fromJson,
        toJson: (row) => row.toJson(),
      );
}
