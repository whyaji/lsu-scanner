import 'package:sqflite/sqflite.dart';

import 'migration.dart';
import 'schema.dart';

/// Legacy databases upgraded only via ALTER TABLE were missing columns that a
/// fresh install gets from [Schema.dataSampelPupuk] (e.g. `check_*` fields).
class MigrationV7DataSampelPupukSyncColumns implements Migration {
  const MigrationV7DataSampelPupukSyncColumns();

  @override
  int get version => 7;

  @override
  Future<void> up(DatabaseExecutor db) async {
    for (final entry in Schema.dataSampelPupukEnsureColumns.entries) {
      await addColumnIfMissing(
        db,
        'data_sampel_pupuk',
        entry.key,
        entry.value,
      );
    }
  }
}
