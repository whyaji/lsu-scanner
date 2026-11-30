import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/database/database_providers.dart';
import '../../../widgets/feedback/app_dialog.dart';
import '../../../widgets/scanner/qr_camera_error_view.dart';
import '../../../widgets/scanner/qr_camera_guard.dart';
import '../../../widgets/scanner/qr_camera_session.dart';
import '../../sample/screens/sample_detail_screen.dart';
import '../utils/qr_parser.dart';

class QRScannerScreen extends ConsumerStatefulWidget {
  /// When true, flow saves to completed_sample (tanggal_selesai/waktu_selesai).
  final bool isCompleteSample;

  const QRScannerScreen({super.key, this.isCompleteSample = false});

  @override
  ConsumerState<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends ConsumerState<QRScannerScreen>
    with WidgetsBindingObserver, QrCameraGuard<QRScannerScreen> {
  final QrCameraSession _camera = QrCameraSession();
  bool _isProcessing = false;
  bool _isShowingDialog = false;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    _appActive =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _appActive) unawaited(runCameraOperation(_camera.start));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    if (_appActive) {
      if (!_isProcessing && !_isShowingDialog && !cameraOperationFailed) {
        unawaited(runCameraOperation(_camera.start));
      }
    } else {
      unawaited(runCameraOperation(_camera.stop));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(runCameraOperation(_camera.dispose));
    super.dispose();
  }

  void _resumeScanning() {
    if (!mounted || (!_isProcessing && !_isShowingDialog)) return;
    setState(() {
      _isShowingDialog = false;
      _isProcessing = false;
    });
    if (_appActive) unawaited(runCameraOperation(_camera.start));
  }

  void _retryCamera() {
    clearCameraOperationFailure();
    setState(() {
      _isShowingDialog = false;
      _isProcessing = false;
    });
    if (_appActive) unawaited(runCameraOperation(_camera.start));
  }

  Future<void> _showErrorAndStop(String title, String message) async {
    if (!mounted ||
        _isShowingDialog ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _isShowingDialog = true;
    if (!await runCameraOperation(_camera.stop)) return;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    var retry = false;
    await AppDialog.error(
      context,
      title: title,
      message: message,
      onRetry: () => retry = true,
    );
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      if (retry) {
        _resumeScanning();
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _handleQRCode(String rawValue) async {
    if (!mounted ||
        _isProcessing ||
        _isShowingDialog ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    setState(() => _isProcessing = true);

    final qrData = QRParser.parse(rawValue);
    if (qrData == null) {
      if (mounted) {
        await _showErrorAndStop(
          'QR Tidak Valid',
          'Format QR code tidak valid. Pastikan memindai kode LSU yang benar.',
        );
      }
      return;
    }

    final masterLsu = await ref
        .read(lsuDaoProvider)
        .getMasterLsuById(qrData.masterLsuId);

    if (masterLsu == null) {
      if (mounted) {
        await _showErrorAndStop(
          'Data Tidak Ditemukan',
          'Data Master LSU tidak ditemukan. Sinkronkan data terlebih dahulu.',
        );
      }
      return;
    }

    if (!await runCameraOperation(_camera.stop)) return;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => SampleDetailScreen(
            dataLsuId: qrData.id,
            masterLsuId: qrData.masterLsuId,
            kode: qrData.kode,
            masterLsu: masterLsu,
            isCompleteSample: widget.isCompleteSample,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isCompleteSample ? 'Pindai QR Selesai' : 'Pindai QR Code',
        ),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _camera.controller,
            errorBuilder: (context, error) =>
                QrCameraErrorView(error: error, onRetry: _retryCamera),
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  _handleQRCode(barcode.rawValue!);
                  break;
                }
              }
            },
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
          if (cameraOperationFailed) QrCameraErrorView(onRetry: _retryCamera),
        ],
      ),
    );
  }
}
