import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../display/app_error_state.dart';

class QrCameraErrorView extends StatelessWidget {
  const QrCameraErrorView({
    super.key,
    this.error,
    required this.onRetry,
    this.openSettings = openAppSettings,
  });

  final MobileScannerException? error;
  final VoidCallback onRetry;
  final Future<bool> Function() openSettings;

  @override
  Widget build(BuildContext context) {
    final denied = error?.errorCode == MobileScannerErrorCode.permissionDenied;
    final unsupported = error?.errorCode == MobileScannerErrorCode.unsupported;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: AppErrorState(
        title: denied
            ? 'Izin kamera ditolak'
            : unsupported
            ? 'Perangkat tidak mendukung pemindaian'
            : 'Kamera tidak dapat dibuka',
        message: denied
            ? 'Aktifkan izin kamera di pengaturan, lalu kembali ke sini untuk memindai label.'
            : unsupported
            ? 'Ketik kode sampel secara manual sebagai gantinya.'
            : 'Tutup aplikasi lain yang memakai kamera, lalu coba lagi.',
        retryLabel: denied ? 'Buka pengaturan' : 'Coba lagi',
        onRetry: unsupported
            ? null
            : denied
            ? openSettings
            : onRetry,
      ),
    );
  }
}
