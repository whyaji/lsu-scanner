import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/models/data_sampel_pupuk.dart';
import '../../../widgets/feedback/app_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pupuk_lab/providers/pupuk_lab_providers.dart';
import '../../scanner/utils/qr_parser.dart';
import '../constants/pupuk_activity_types.dart';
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

class _PupukQRScannerScreenState extends ConsumerState<PupukQRScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  bool _isShowingDialog = false;

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  void _resumeScanning() {
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _isShowingDialog = false;
    });
    _controller.start();
  }

  Future<void> _showErrorAndStop(String title, String message) async {
    if (!mounted || _isShowingDialog) return;
    _isShowingDialog = true;
    _controller.stop();
    await AppDialog.error(
      context,
      title: title,
      message: message,
      onRetry: _resumeScanning,
    );
    if (mounted) setState(() => _isShowingDialog = false);
  }

  String _activityAlreadyRecordedMessage() {
    switch (widget.activityType) {
      case kKirimDariEstate:
        return 'Kirim dari Estate untuk sampel ini sudah dicatat.';
      case kKirimDariSubStation:
        return 'Kirim dari Sub Station untuk sampel ini sudah dicatat.';
      case kKirimLab:
        return 'Kirim Lab untuk sampel ini sudah dicatat.';
      default:
        return 'Aktivitas ini sudah dicatat untuk sampel tersebut.';
    }
  }

  Future<void> _handleQRCode(String rawValue) async {
    if (_isProcessing || _isShowingDialog) return;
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

    if (!mounted) return;
    _controller.stop();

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
            controller: _controller,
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
        ],
      ),
    );
  }
}
