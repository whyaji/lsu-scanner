import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_spacing.dart';
import 'qr_camera_error_view.dart';
import 'qr_camera_guard.dart';
import 'qr_camera_session.dart';
import 'qr_scan_throttle.dart';

/// Builds the camera surface. The default is [MobileScanner]; tests pass a
/// fake because no camera exists there.
typedef QrScannerSurfaceBuilder = Widget Function(
  BuildContext context,
  MobileScannerController controller,
  ValueChanged<BarcodeCapture> onDetect,
  Widget Function(BuildContext, MobileScannerException) errorBuilder,
);

/// Camera preview that reports each QR code once.
///
/// Handles the parts every scanner screen needs: torch, a framing guide,
/// pause while a dialog is open, stop in the background, throttling of repeated
/// reads, a haptic tick on read, and a recoverable camera-permission state.
class QrScanView extends StatefulWidget {
  const QrScanView({
    super.key,
    required this.onCode,
    this.paused = false,
    this.hint,
    this.bottom,
    this.surfaceBuilder,
    this.openSettings = openAppSettings,
    this.throttle,
  });

  final Future<void> Function(String) onCode;

  /// While true the camera stops and reads are ignored (a dialog is open).
  final bool paused;

  /// One short line under the framing guide.
  final String? hint;

  /// Anything pinned to the bottom edge, such as a count of scanned samples.
  final Widget? bottom;

  final QrScannerSurfaceBuilder? surfaceBuilder;
  final Future<bool> Function() openSettings;
  final QrScanThrottle? throttle;

  @override
  State<QrScanView> createState() => _QrScanViewState();
}

class _QrScanViewState extends State<QrScanView>
    with WidgetsBindingObserver, QrCameraGuard<QrScanView> {
  late final QrCameraSession _camera = QrCameraSession(
    controller: MobileScannerController(
      autoStart: false,
      formats: const [BarcodeFormat.qrCode],
    ),
  );
  MobileScannerController get _controller => _camera.controller;
  late final QrScanThrottle _throttle = widget.throttle ?? QrScanThrottle();
  bool _inBackground = false;
  bool _handling = false;

  @override
  void initState() {
    super.initState();
    _inBackground =
        WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.paused && !_inBackground) {
        unawaited(runCameraOperation(_camera.start));
      }
    });
  }

  @override
  void didUpdateWidget(QrScanView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused) {
      if (widget.paused) {
        unawaited(runCameraOperation(_camera.stop));
      } else {
        _throttle.reset();
        if (!_inBackground && !_handling && !cameraOperationFailed) {
          unawaited(runCameraOperation(_camera.start));
        }
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_inBackground &&
          !widget.paused &&
          !_handling &&
          !cameraOperationFailed) {
        unawaited(runCameraOperation(_camera.start));
      }
      _inBackground = false;
    } else {
      _inBackground = true;
      unawaited(runCameraOperation(_camera.stop));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(runCameraOperation(_camera.dispose));
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (widget.paused || _handling || _inBackground) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code == null || code.isEmpty) continue;
      if (!_throttle.accept(code)) return;
      _handling = true;
      try {
        if (!await runCameraOperation(_camera.stop)) return;
        if (!mounted || widget.paused || _inBackground) return;
        HapticFeedback.mediumImpact();
        await widget.onCode(code);
      } finally {
        _handling = false;
        if (mounted &&
            !widget.paused &&
            !_inBackground &&
            !cameraOperationFailed &&
            ModalRoute.of(context)?.isCurrent != false) {
          unawaited(runCameraOperation(_camera.start));
        }
      }
      return;
    }
  }

  void _retryCamera() {
    clearCameraOperationFailure();
    if (!widget.paused && !_inBackground) {
      unawaited(runCameraOperation(_camera.start));
    }
  }

  Widget _buildError(BuildContext context, MobileScannerException error) {
    return QrCameraErrorView(
      error: error,
      onRetry: _retryCamera,
      openSettings: widget.openSettings,
    );
  }

  @override
  Widget build(BuildContext context) {
    final builder = widget.surfaceBuilder;
    final surface = builder != null
        ? builder(context, _controller, _onDetect, _buildError)
        : MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: _buildError,
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        surface,
        const IgnorePointer(child: _FramingGuide()),
        Positioned(
          top: AppSpacing.sm,
          right: AppSpacing.sm,
          child: _TorchButton(controller: _controller),
        ),
        if (widget.hint != null)
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: widget.bottom == null ? AppSpacing.md : 96,
            child: _HintPill(text: widget.hint!),
          ),
        if (widget.bottom != null)
          Positioned(left: 0, right: 0, bottom: 0, child: widget.bottom!),
        if (cameraOperationFailed)
          QrCameraErrorView(
            onRetry: _retryCamera,
            openSettings: widget.openSettings,
          ),
      ],
    );
  }
}

/// White frame over a dimmed camera feed. The feed can be any color, so the
/// frame does not follow the theme: white on a black scrim always reads.
class _FramingGuide extends StatelessWidget {
  const _FramingGuide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = (constraints.biggest.shortestSide * 0.7).clamp(
          180.0,
          320.0,
        );
        return Center(
          child: Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusCard),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0x73000000), spreadRadius: 1200),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TorchButton extends StatelessWidget {
  const _TorchButton({required this.controller});

  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) {
        if (state.torchState == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        final on = state.torchState == TorchState.on;
        return Material(
          color: on ? scheme.primary : scheme.surface,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: on ? 'Matikan senter' : 'Nyalakan senter',
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapTarget,
              minHeight: AppSizes.tapTarget,
            ),
            color: on ? scheme.onPrimary : scheme.onSurface,
            icon: Icon(on ? Icons.flash_on_rounded : Icons.flash_off_rounded),
            onPressed: controller.toggleTorch,
          ),
        );
      },
    );
  }
}

class _HintPill extends StatelessWidget {
  const _HintPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusChip),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}
