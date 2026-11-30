import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sampletrack/widgets/scanner/qr_scan_view.dart';

class _ScannerPlatform extends MobileScannerPlatform {
  final captures = StreamController<BarcodeCapture?>.broadcast();
  Completer<void>? stopGate;
  int failuresRemaining = 0;
  int stopFailuresRemaining = 0;
  int attempts = 0;
  int stops = 0;
  int starts = 0;
  bool running = false;

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    attempts++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const MobileScannerException(
        errorCode: MobileScannerErrorCode.genericError,
      );
    }
    if (running) throw StateError('camera already running');
    running = true;
    starts++;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.unavailable,
      size: Size(640, 480),
    );
  }

  @override
  Future<void> stop() async {
    stops++;
    await stopGate?.future;
    if (stopFailuresRemaining > 0) {
      stopFailuresRemaining--;
      running = false;
      throw StateError('camera stop failed');
    }
    running = false;
  }

  @override
  Future<void> dispose() async {
    running = false;
  }

  @override
  Widget buildCameraView() => const SizedBox();
}

_ScannerPlatform _installScannerPlatform() {
  final original = MobileScannerPlatform.instance;
  final platform = _ScannerPlatform();
  MobileScannerPlatform.instance = platform;
  addTearDown(() async {
    MobileScannerPlatform.instance = original;
    await platform.captures.close();
  });
  return platform;
}

void main() {
  testWidgets('offers a retry when stopping the camera fails', (tester) async {
    final platform = _installScannerPlatform();
    final scanned = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QrScanView(onCode: (code) async => scanned.add(code)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    platform.stopFailuresRemaining = 1;
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'first')]),
    );
    await tester.pumpAndSettle();
    expect(scanned, isEmpty);
    expect(find.text('Kamera tidak dapat dibuka'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(platform.running, isTrue);
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'second')]),
    );
    await tester.pumpAndSettle();
    expect(scanned, ['second']);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'closes the camera before returning and opens it for the next scan',
    (tester) async {
      final original = MobileScannerPlatform.instance;
      final platform = _ScannerPlatform();
      MobileScannerPlatform.instance = platform;
      addTearDown(() async {
        MobileScannerPlatform.instance = original;
        await platform.captures.close();
      });

      final scanned = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (routeContext) => Scaffold(
                      body: QrScanView(
                        onCode: (code) async {
                          scanned.add(code);
                          Navigator.of(routeContext).pop();
                        },
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(platform.running, isTrue);
      platform.stopGate = Completer<void>();
      platform.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: 'first')]),
      );
      await tester.pump();
      expect(scanned, isEmpty);
      expect(platform.running, isTrue);

      platform.stopGate!.complete();
      await tester.pumpAndSettle();
      expect(scanned, ['first']);
      expect(platform.running, isFalse);

      platform.stopGate = null;
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(platform.running, isTrue);
      platform.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: 'second')]),
      );
      await tester.pumpAndSettle();
      expect(scanned, ['first', 'second']);
      expect(platform.running, isFalse);
      expect(platform.starts, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('waits for a background stop before resuming the camera', (
    tester,
  ) async {
    final platform = _installScannerPlatform();
    final paused = ValueNotifier(false);
    addTearDown(paused.dispose);
    final scanned = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: paused,
            builder: (context, isPaused, _) => QrScanView(
              paused: isPaused,
              onCode: (code) async => scanned.add(code),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(platform.starts, 1);

    platform.stopGate = Completer<void>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(platform.stops, 1);
    expect(platform.running, isTrue);
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'background')]),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(scanned, isEmpty);
    expect(platform.starts, 1);

    platform.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(platform.starts, 2);
    expect(platform.running, isTrue);

    paused.value = true;
    await tester.pumpAndSettle();
    expect(platform.running, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(platform.starts, 2);
    paused.value = false;
    await tester.pumpAndSettle();
    expect(platform.starts, 3);
    expect(platform.running, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(platform.running, isFalse);
  });

  testWidgets('drops a pending detection when the view becomes paused', (
    tester,
  ) async {
    final platform = _installScannerPlatform();
    final paused = ValueNotifier(false);
    addTearDown(paused.dispose);
    final scanned = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: paused,
            builder: (context, isPaused, _) => QrScanView(
              paused: isPaused,
              onCode: (code) async => scanned.add(code),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    platform.stopGate = Completer<void>();
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'stale')]),
    );
    await tester.pump();
    expect(platform.stops, 1);
    paused.value = true;
    await tester.pump();
    platform.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(scanned, isEmpty);
    expect(platform.running, isFalse);

    paused.value = false;
    await tester.pumpAndSettle();
    expect(platform.running, isTrue);
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'fresh')]),
    );
    await tester.pumpAndSettle();
    expect(scanned, ['fresh']);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('does not deliver a detection after its route is removed', (
    tester,
  ) async {
    final platform = _installScannerPlatform();
    final scanned = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QrScanView(onCode: (code) async => scanned.add(code)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    platform.stopGate = Completer<void>();
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'removed')]),
    );
    await tester.pump();
    expect(platform.stops, 1);
    await tester.pumpWidget(const SizedBox());
    platform.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(scanned, isEmpty);
    expect(platform.running, isFalse);
    expect(platform.starts, 1);
  });

  testWidgets('hands the camera to an overlapping route after stop completes', (
    tester,
  ) async {
    final platform = _installScannerPlatform();
    final navigatorKey = GlobalKey<NavigatorState>();
    final firstScans = <String>[];
    final secondScans = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('home')),
      ),
    );
    final firstRoute = MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: QrScanView(onCode: (code) async => firstScans.add(code)),
      ),
    );
    navigatorKey.currentState!.push(firstRoute);
    await tester.pumpAndSettle();
    expect(platform.starts, 1);

    platform.stopGate = Completer<void>();
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: QrScanView(onCode: (code) async => secondScans.add(code)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(platform.stops, 1);
    expect(platform.starts, 1);
    expect(platform.running, isTrue);

    platform.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(platform.starts, 2);
    expect(platform.running, isTrue);
    navigatorKey.currentState!.removeRoute(firstRoute);
    await tester.pumpAndSettle();
    expect(platform.running, isTrue);
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'second route')]),
    );
    await tester.pumpAndSettle();
    expect(firstScans, isEmpty);
    expect(secondScans, ['second route']);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(platform.running, isFalse);
  });

  testWidgets('retries a failed camera startup from the error view', (
    tester,
  ) async {
    final platform = _installScannerPlatform()..failuresRemaining = 1;
    final scanned = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QrScanView(onCode: (code) async => scanned.add(code)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(platform.attempts, 1);
    expect(platform.running, isFalse);
    expect(find.text('Kamera tidak dapat dibuka'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(platform.attempts, 2);
    expect(platform.running, isTrue);
    expect(find.text('Kamera tidak dapat dibuka'), findsNothing);
    platform.captures.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'recovered')]),
    );
    await tester.pumpAndSettle();
    expect(scanned, ['recovered']);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(platform.running, isFalse);
  });
}
