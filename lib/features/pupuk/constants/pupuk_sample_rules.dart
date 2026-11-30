import 'dart:convert';

import '../../../core/database/models/data_sampel_pupuk.dart';
import 'pupuk_activity_types.dart';

/// Which individual sample (A to D of an `ABCD` record) may do which activity.
/// Mirrors `sample-activity.util.ts` in the API, which enforces the same rules.
const Map<String, List<String>> kSampleActivityLetters = {
  kKirimLab: ['A', 'D'],
  kArsipGudangNt: ['B'],
  kKeluarGudangNt: ['B'],
  kKirimLabExternal: ['C'],
};

/// Activity label with the samples it accepts, e.g. `Kirim Lab (A, D)`.
/// Types open to every sample keep the plain label.
String pupukActivityLabelWithSamples(String type) {
  final label = labelForPupukActivityType(type);
  final letters = kSampleActivityLetters[type];
  return letters == null ? label : '$label (${letters.join(', ')})';
}

String _kodeFor(String parentKode, String letter) =>
    parentKode.replaceFirst('ABCD', letter);

/// A to D, or null when the record is not an `ABCD` record or the code is not
/// one of its four samples.
String? individualSampleLetter(String? parentKode, String individualKode) {
  if (parentKode == null || !parentKode.contains('ABCD')) return null;
  for (final letter in const ['A', 'B', 'C', 'D']) {
    if (_kodeFor(parentKode, letter) == individualKode) return letter;
  }
  return null;
}

/// Why the sample cannot use [activityType], or null when it can. Records
/// without `ABCD` are a single sample and keep the Kirim Lab only flow.
String? sampleActivityBlockedReason(
  String? parentKode,
  String individualKode,
  String activityType,
) {
  final letters = kSampleActivityLetters[activityType];
  if (letters == null || parentKode == null) return null;
  final message =
      'Sampel $individualKode tidak dapat memakai aktivitas '
      '${labelForPupukActivityType(activityType)}. Aktivitas ini hanya untuk '
      'sampel ${letters.join(' atau ')}.';
  if (!parentKode.contains('ABCD')) {
    return activityType == kKirimLab ? null : message;
  }
  final letter = individualSampleLetter(parentKode, individualKode);
  return letter != null && letters.contains(letter) ? null : message;
}

List<dynamic>? _tupleFor(DataSampelPupuk data, String kode) {
  final raw = data.trackingSampelPupuk;
  if (raw == null) return null;
  try {
    for (final item in jsonDecode(raw) as List<dynamic>) {
      if (item is List && item.isNotEmpty && item[0] == kode) return item;
    }
  } on FormatException {
    return null;
  }
  return null;
}

String? _tupleValue(List<dynamic>? tuple, int index) {
  if (tuple == null || tuple.length <= index) return null;
  final value = tuple[index];
  return value is String && value.trim().isNotEmpty ? value : null;
}

bool _isSet(String? value) => value != null && value.trim().isNotEmpty;

/// True when this individual code already went to the internal lab.
bool sampleSentToInternalLab(DataSampelPupuk data, String kode) =>
    _tupleValue(_tupleFor(data, kode), 3) != null;

/// A record carries two sertifikat when both A and D were sent to the lab.
bool requiresSecondSertifikat(DataSampelPupuk data) {
  final parent = data.kodeSampel;
  if (parent == null || !parent.contains('ABCD')) return false;
  return sampleSentToInternalLab(data, _kodeFor(parent, 'A')) &&
      sampleSentToInternalLab(data, _kodeFor(parent, 'D'));
}

/// Every sertifikat number the record needs has been released.
bool sertifikatComplete(DataSampelPupuk data) =>
    _isSet(data.noSertifikat) &&
    (!requiresSecondSertifikat(data) || _isSet(data.noSertifikat2));

/// Latest step of each sample of an `ABCD` record, for the detail screen.
/// Empty for single sample records.
List<({String letter, String kode, String status})> individualSampleStatuses(
  DataSampelPupuk data,
) {
  final parent = data.kodeSampel;
  if (parent == null || !parent.contains('ABCD')) return const [];

  return [
    for (final letter in const ['A', 'B', 'C', 'D'])
      (
        letter: letter,
        kode: _kodeFor(parent, letter),
        status: _statusFor(data, letter, _kodeFor(parent, letter)),
      ),
  ];
}

String _statusFor(DataSampelPupuk data, String letter, String kode) {
  final tuple = _tupleFor(data, kode);

  // Old data may hold a B or C that already went to the internal lab.
  if (_tupleValue(tuple, 3) != null) {
    if (_tupleValue(tuple, 7) != null ||
        _isSet(data.tanggalKirimSertifikatEstate)) {
      return 'Sertifikat Terkirim';
    }
    if (_tupleValue(tuple, 6) != null) return 'Sertifikat Lab Rilis';
    if (_tupleValue(tuple, 5) != null) return 'Estimasi KUPA';
    if (_tupleValue(tuple, 4) != null) return 'Terima Lab';
    return 'Kirim Lab';
  }
  if (letter == 'B') {
    if (_isSet(data.tanggalKeluarGudangNt)) return 'Keluar Gudang NT';
    if (_isSet(data.tanggalArsipGudangNt)) return 'Arsip Gudang NT';
  }
  if (letter == 'C' && _isSet(data.tanggalKirimLabExternal)) {
    return 'Kirim Lab External';
  }
  if (_tupleValue(tuple, 8) != null) return 'Kirim dari Sub Station';
  if (_tupleValue(tuple, 2) != null) return 'Kirim dari Estate';
  return letter == 'D' ? 'Gudang (opsional ke lab)' : 'Gudang';
}
