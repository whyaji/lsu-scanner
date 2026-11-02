import 'dart:async';

import 'package:mobile_scanner/mobile_scanner.dart';

class QrCameraSession {
  QrCameraSession({MobileScannerController? controller})
    : controller = controller ?? MobileScannerController(autoStart: false),
      assert(controller == null || !controller.autoStart);

  final MobileScannerController controller;

  static Future<void>? _operations;
  static QrCameraSession? _owner;
  Future<void>? _disposal;

  static Future<void> _enqueue(Future<void> Function() operation) async {
    final previous = _operations;
    final completed = Completer<void>();
    _operations = completed.future;
    try {
      if (previous != null) await previous;
      await operation();
    } finally {
      completed.complete();
      if (identical(_operations, completed.future)) _operations = null;
    }
  }

  static Future<void> _stopOwner() async {
    final owner = _owner;
    if (owner == null) return;
    try {
      await owner.controller.stop();
    } finally {
      _owner = null;
    }
  }

  Future<void> start() => _enqueue(() async {
    if (_disposal != null) return;
    if (_owner != null && _owner != this) {
      await _stopOwner();
    }
    if (_disposal != null) return;
    _owner = this;
    await controller.start();
  });

  Future<void> stop() => _enqueue(() async {
    if (_owner != this) return;
    await _stopOwner();
  });

  Future<void> dispose() {
    return _disposal ??= _enqueue(() async {
      try {
        await controller.dispose();
      } finally {
        if (_owner == this) _owner = null;
      }
    });
  }
}
