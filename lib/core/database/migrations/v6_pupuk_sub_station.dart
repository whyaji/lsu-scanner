import 'package:sqflite/sqflite.dart';

import 'migration.dart';
import 'schema.dart';

/// Optional Pupuk Sub Station step: columns on `data_sampel_pupuk` and local
/// `kirim_dari_sub_station` activity rows for upload.
class MigrationV6PupukSubStation implements Migration {
  const MigrationV6PupukSubStation();

  @override
  int get version => 6;

  @override
  Future<void> up(DatabaseExecutor db) async {
    for (final entry in Schema.dataSampelPupukV6Columns.entries) {
      await addColumnIfMissing(
        db,
        'data_sampel_pupuk',
        entry.key,
        entry.value,
      );
    }
    await db.execute(Schema.kirimDariSubStation);
  }
}
