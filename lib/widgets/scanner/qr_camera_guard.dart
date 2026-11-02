import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';

mixin QrCameraGuard<T extends StatefulWidget> on State<T> {
  bool cameraOperationFailed = false;

  Future<bool> runCameraOperation(Future<void> Function() operation) async {
    try {
      await operation();
      return true;
    } catch (error, stackTrace) {
      developer.log(
        'QR camera operation failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) setState(() => cameraOperationFailed = true);
      return false;
    }
  }

  void clearCameraOperationFailure() {
    if (mounted && cameraOperationFailed) {
      setState(() => cameraOperationFailed = false);
    }
  }
}
