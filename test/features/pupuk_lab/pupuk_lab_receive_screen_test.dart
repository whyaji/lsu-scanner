import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sampletrack/core/database/app_database.dart';
import 'package:sampletrack/core/database/database_providers.dart';
import 'package:sampletrack/features/pupuk_lab/data/pupuk_lab_dao.dart';
import 'package:sampletrack/features/pupuk_lab/providers/pupuk_lab_providers.dart';
import 'package:sampletrack/features/pupuk_lab/screens/pupuk_lab_receive_screen.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

Future<void> pumpFor(WidgetTester tester) async {
  for (var i = 0; i < 14; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  late AppDatabase db;
  setUp(() async { db = newTestDatabase(); await db.database; });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      pupukLabMasterProvider.overrideWith((ref) async => null),
    ], child: testApp(Builder(builder: (context) => ElevatedButton(
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PupukLabReceiveScreen())),
      child: const Text('Buka'),
    )))));
    await tester.tap(find.text('Buka'));
    await pumpFor(tester);
  }

  testWidgets('opens without master data and requires a code', (tester) async {
    await open(tester);
    expect(find.text('Ketik kode'), findsOneWidget);
    expect(find.text('No. surat'), findsNothing);
    await tester.tap(find.text('Simpan penerimaan'));
    await tester.pump();
    expect(find.text('Tambahkan setidaknya satu sampel.'), findsOneWidget);
  });

  testWidgets('saves a manual code offline', (tester) async {
    await open(tester);
    await tester.tap(find.text('Ketik kode'));
    await pumpFor(tester);
    await tester.enterText(find.byType(TextField).last, 'MANUAL-77');
    await tester.tap(find.text('Tambahkan sampel'));
    await pumpFor(tester);
    expect(find.text('MANUAL-77'), findsOneWidget);
    await tester.tap(find.text('Simpan penerimaan'));
    await pumpFor(tester);
    final rows = await tester.runAsync(() => PupukLabDao(db).getPending());
    expect(rows!.single.samples.single.kodeSampel, 'MANUAL-77');
    expect(rows.single.samples.single.isManual, isTrue);
    expect(find.text('Penerimaan tersimpan'), findsOneWidget);
  });
}
