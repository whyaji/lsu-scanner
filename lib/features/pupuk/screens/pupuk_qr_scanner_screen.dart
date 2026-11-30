import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/models/data_sampel_pupuk.dart';
import '../../../widgets/feedback/app_dialog.dart';
import '../../../widgets/scanner/qr_camera_error_view.dart';
import '../../../widgets/scanner/qr_camera_guard.dart';
import '../../../widgets/scanner/qr_camera_session.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pupuk_lab/providers/pupuk_lab_providers.dart';
import '../../scanner/utils/qr_parser.dart';
import '../constants/pupuk_activity_types.dart';
import '../constants/pupuk_sample_rules.dart';
import '../models/pupuk_sampel_entry.dart';
import 'kirim_sampel_collection_screen.dart';
import 'sampel_pupuk_detail_screen.dart';

class PupukQRScannerScreen extends ConsumerStatefulWidget {
  const PupukQRScannerScreen({
    super.key,
    required this.activityType,
    this.addToCollection = false,
    this.existingSampleCodes = const {},
  });

  final String activityType;

  /// When true, pops with [PupukSampelEntry] instead of opening a new screen.
  final bool addToCollection;

  /// Sample codes already in the batch (duplicate check).
  final Set<String> existingSampleCodes;

  @override
  ConsumerState<PupukQRScannerScreen> createState() =>
      _PupukQRScannerScreenState();
}

class _PupukQRScannerScreenState extends ConsumerState<PupukQRScannerScreen>
    with WidgetsBindingObserver, QrCameraGuard<PupukQRScannerScreen> {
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

  String _activityAlreadyRecordedMessage() {
    switch (widget.activityType) {
      case kKirimDariEstate:
        return 'Kirim dari Estate untuk sampel ini sudah dicatat.';
      case kKirimDariSubStation:
        return 'Kirim dari Sub Station untuk sampel ini sudah dicatat.';
      case kKirimLab:
        return 'Kirim Lab untuk sampel ini sudah dicatat.';
      case kArsipGudangNt:
        return 'Sampel ini sudah diarsipkan di Gudang NT atau sudah dikirim ke lab internal.';
      case kKeluarGudangNt:
        return 'Sampel ini belum diarsipkan di Gudang NT, atau sudah dicatat keluar gudang.';
      case kKirimLabExternal:
        return 'Kirim Lab External untuk sampel ini sudah dicatat atau sampel sudah dikirim ke lab internal.';
      default:
        return 'Aktivitas ini sudah dicatat untuk sampel tersebut.';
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

    final qrData = QRParser.parsePupuk(rawValue);
    if (qrData == null) {
      if (mounted) {
        await _showErrorAndStop(
          'QR Tidak Valid',
          'Format QR Sampel Pupuk tidak valid.',
        );
      }
      return;
    }

    if (widget.existingSampleCodes.contains(qrData.kodeSampel)) {
      if (mounted) {
        await _showErrorAndStop(
          'Sampel Sudah Ada',
          'Sampel ini sudah ada dalam daftar.',
        );
      }
      return;
    }

    final pendingDuplicate = switch (widget.activityType) {
      kKirimDariEstate =>
        (await ref.read(kirimDariEstateDaoProvider).getPending()).any(
          (row) =>
              row.dataSampelPupukId == qrData.id &&
              row.kodeSampel == qrData.kodeSampel,
        ),
      kKirimDariSubStation =>
        (await ref.read(kirimDariSubStationDaoProvider).getPending()).any(
          (row) =>
              row.dataSampelPupukId == qrData.id &&
              row.kodeSampel == qrData.kodeSampel,
        ),
      kKirimLab => (await ref.read(kirimLabDaoProvider).getPending()).any(
        (row) =>
            row.dataSampelPupukId == qrData.id &&
            row.kodeSampel == qrData.kodeSampel,
      ),
      kKirimSertifikatEstate =>
        (await ref.read(kirimSertifikatEstateDaoProvider).getPending()).any(
          (row) =>
              row.dataSampelPupukId == qrData.id &&
              row.kodeSampel == qrData.kodeSampel,
        ),
      final type when kSampleDispositionTypes.contains(type) =>
        (await ref.read(sampleDispositionDaoProvider(type)).getPending()).any(
          (row) =>
              row.dataSampelPupukId == qrData.id &&
              row.kodeSampel == qrData.kodeSampel,
        ),
      _ => false,
    };
    if (pendingDuplicate) {
      await _showErrorAndStop(
        'Data Belum Diunggah',
        'Sampel ini sudah tersimpan di perangkat untuk aktivitas ini dan belum diunggah. Untuk memindai ulang, hapus data tersebut di Menunggu terlebih dahulu.',
      );
      return;
    }
    if (!mounted) return;

    final permissions = ref.read(authProvider).user?.permissions;
    final reservedPupukLabKodes =
        ref.read(reservedPupukLabKodeProvider).value ?? const <String>{};
    final dataSampelPupukDao = ref.read(dataSampelPupukDaoProvider);
    final DataSampelPupuk? synced = await dataSampelPupukDao.getById(qrData.id);
    final aktivitas = synced != null
        ? await dataSampelPupukDao.getAktivitas(
            qrData.id,
            individualKodeSampel: qrData.kodeSampel,
          )
        : null;

    // Wrong sample letter for this activity: say so before anything else.
    final wrongSample = sampleActivityBlockedReason(
      synced?.kodeSampel,
      qrData.kodeSampel,
      widget.activityType,
    );
    if (wrongSample != null) {
      if (mounted) {
        await _showErrorAndStop('Aktivitas Tidak Bisa Dipakai', wrongSample);
      }
      return;
    }

    final allowed = allowedPupukActivityTypes(
      permissions,
      aktivitas,
      dataSampelPupukFallback: synced,
      individualKodeSampel: qrData.kodeSampel,
      pendingPupukLabKodes: reservedPupukLabKodes,
    );

    if (!allowed.contains(widget.activityType)) {
      if (mounted) {
        await _showErrorAndStop(
          'Aktivitas Tidak Tersedia',
          _activityAlreadyRecordedMessage(),
        );
      }
      return;
    }

    final entry = PupukSampelEntry.fromScan(
      qrPupukData: qrData,
      dataSampelPupuk: synced,
    );

    if (!await runCameraOperation(_camera.stop)) return;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

    if (widget.addToCollection) {
      Navigator.of(context).pop(entry);
      return;
    }

    if (widget.activityType == kKirimLab ||
        widget.activityType == kKirimDariEstate ||
        widget.activityType == kKirimDariSubStation) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => KirimSampelCollectionScreen(
            activityType: widget.activityType,
            initialSamples: [entry],
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => SampelPupukDetailScreen(
          entry: entry,
          selectedActivityType: widget.activityType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activityLabel = labelForPupukActivityType(widget.activityType);
    final title = widget.addToCollection
        ? 'Tambah Sampel – $activityLabel'
        : 'Pindai QR – $activityLabel';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _camera.controller,
            errorBuilder: (context, error) =>
                QrCameraErrorView(error: error, onRetry: _retryCamera),
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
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
