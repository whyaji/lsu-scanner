import 'package:sqflite/sqflite.dart';

import 'migration.dart';
import 'schema.dart';

/// Warehouse (sample B) and external lab (sample C) steps, plus the second
/// sertifikat of sample D.
class MigrationV8SampleDisposition implements Migration {
  const MigrationV8SampleDisposition();

  @override
  int get version => 8;

  @override
  Future<void> up(DatabaseExecutor db) async {
    for (final entry in Schema.dataSampelPupukV8Columns.entries) {
      await addColumnIfMissing(db, 'data_sampel_pupuk', entry.key, entry.value);
    }
    await addColumnIfMissing(
      db,
      'kirim_sertifikat_estate',
      'file_sertifikat_2',
      'TEXT',
    );
    await db.execute(Schema.arsipGudangNt);
    await db.execute(Schema.keluarGudangNt);
    await db.execute(Schema.kirimLabExternal);
  }
}
