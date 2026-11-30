import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sampletrack/core/constants/permission_constants.dart';
import 'package:sampletrack/core/database/daos/data_sampel_pupuk_dao.dart';
import 'package:sampletrack/core/database/daos/kirim_dari_estate_dao.dart';
import 'package:sampletrack/core/database/database_providers.dart';
import 'package:sampletrack/core/database/models/data_sampel_pupuk.dart';
import 'package:sampletrack/core/database/models/kirim_dari_estate.dart';
import 'package:sampletrack/features/auth/providers/auth_provider.dart';
import 'package:sampletrack/features/pupuk/constants/pupuk_activity_types.dart';
import 'package:sampletrack/features/pupuk/screens/sampel_pupuk_activity_detail_screen.dart';
import 'package:sampletrack/features/pupuk/screens/pupuk_qr_scanner_screen.dart';
import 'package:sampletrack/features/scanner/screens/qr_scanner_screen.dart';

import '../../helpers/stub_auth.dart';
import '../../helpers/test_database.dart';
import '../../helpers/test_user.dart';
import '../../helpers/test_app.dart';

class _Camera extends MobileScannerPlatform {
  final captures = StreamController<BarcodeCapture?>.broadcast();
  bool running = false;

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    running = true;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.unavailable,
      size: Size(640, 480),
    );
  }

  @override
  Future<void> stop() async => running = false;
  @override
  Future<void> dispose() async => running = false;
  @override
  Widget buildCameraView() => const SizedBox();
}

void main() {
  for (final scanner in <String, Widget>{
    'LSU': const QRScannerScreen(),
    'Pupuk': const PupukQRScannerScreen(activityType: kKirimLab),
  }.entries) {
    testWidgets('${scanner.key} scanner closes or retries after a scan error', (
      tester,
    ) async {
      final original = MobileScannerPlatform.instance;
      final camera = _Camera();
      MobileScannerPlatform.instance = camera;
      addTearDown(() async {
        MobileScannerPlatform.instance = original;
        await camera.captures.close();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: testApp(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => scanner.value)),
                child: const Text('open'),
              ),
            ),
            scaffold: false,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(camera.running, isTrue);
      camera.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: 'invalid')]),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('QR Tidak Valid'), findsOneWidget);
      expect(camera.running, isFalse);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(camera.running, isFalse);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(camera.running, isTrue);
      camera.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: 'invalid-again')]),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('QR Tidak Valid'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(camera.running, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  testWidgets('closing an unavailable fertilizer activity leaves the scanner', (
    tester,
  ) async {
    final original = MobileScannerPlatform.instance;
    final camera = _Camera();
    MobileScannerPlatform.instance = camera;
    final database = newTestDatabase();
    addTearDown(() async {
      MobileScannerPlatform.instance = original;
      await camera.captures.close();
      await database.close();
    });
    await tester.runAsync(() async {
      await DataSampelPupukDao(database).replaceSnapshot([
        DataSampelPupuk(
          id: 1,
          kodeSampel: 'CODE',
          trackingSampelPupuk: '[["CODE",null,"2026-01-01"]]',
        ),
      ]);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authProvider.overrideWith(
            (ref) => StubAuthNotifier(
              testUser([PermissionConstants.pupukMobileKirimEstate]),
            ),
          ),
        ],
        child: testApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PupukQRScannerScreen(
                    activityType: kKirimDariEstate,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          scaffold: false,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    camera.captures.add(
      const BarcodeCapture(
        barcodes: [Barcode(rawValue: '1^supplier^CODE^pupuk^1')],
      ),
    );
    for (
      var i = 0;
      i < 20 && find.text('Aktivitas Tidak Tersedia').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('Aktivitas Tidak Tersedia'), findsOneWidget);
    expect(camera.running, isFalse);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(camera.running, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('pending activity blocks rescanning until it is deleted', (
    tester,
  ) async {
    final original = MobileScannerPlatform.instance;
    final camera = _Camera();
    MobileScannerPlatform.instance = camera;
    final database = newTestDatabase();
    final dao = KirimDariEstateDao(database);
    addTearDown(() async {
      MobileScannerPlatform.instance = original;
      await camera.captures.close();
      await database.close();
    });
    late int id;
    await tester.runAsync(() async {
      await DataSampelPupukDao(database)
          .replaceSnapshot([DataSampelPupuk(id: 1, kodeSampel: 'CODE')]);
      id = await dao.insert(
        KirimDariEstate(
          dataSampelPupukId: 1,
          kodeSampel: 'CODE',
          tanggalKirimDariEstate: '2026-01-01',
          status: 'error',
          createdAt: '2026-01-01',
        ),
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authProvider.overrideWith(
            (ref) => StubAuthNotifier(
              testUser([PermissionConstants.pupukMobileKirimEstate]),
            ),
          ),
        ],
        child: testApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PupukQRScannerScreen(
                    activityType: kKirimDariEstate,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          scaffold: false,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    camera.captures.add(
      const BarcodeCapture(
        barcodes: [Barcode(rawValue: '1^supplier^CODE^pupuk^1')],
      ),
    );
    for (
      var i = 0;
      i < 30 && find.text('Data Belum Diunggah').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('Data Belum Diunggah'), findsOneWidget);
    expect(
      find.textContaining('hapus data tersebut di Menunggu'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => dao.delete(id));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    camera.captures.add(
      const BarcodeCapture(
        barcodes: [Barcode(rawValue: '1^supplier^CODE^pupuk^1')],
      ),
    );
    for (
      var i = 0;
      i < 30 && find.byType(PupukQRScannerScreen).evaluate().isNotEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('Data Belum Diunggah'), findsNothing);
    expect(find.byType(PupukQRScannerScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('activity detail deletes its pending record', (tester) async {
    final database = newTestDatabase();
    final dao = KirimDariEstateDao(database);
    addTearDown(database.close);
    late int id;
    await tester.runAsync(() async {
      id = await dao.insert(
        KirimDariEstate(
          dataSampelPupukId: 1,
          kodeSampel: 'CODE',
          tanggalKirimDariEstate: '2026-01-01',
          createdAt: '2026-01-01',
        ),
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: testApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SampelPupukActivityDetailScreen(
                    activityType: kKirimDariEstate,
                    id: id,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          scaffold: false,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 30 && find.byTooltip('Hapus').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    for (var i = 0; i < 30 && find.text('open').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
    final row = await tester.runAsync(() => dao.getById(id));
    expect(row, isNull);
    expect(find.text('open'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
