import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sampletrack/core/constants/permission_constants.dart';
import 'package:sampletrack/core/database/models/data_sampel_pupuk.dart';
import 'package:sampletrack/features/pupuk/constants/pupuk_activity_types.dart';
import 'package:sampletrack/features/pupuk/constants/pupuk_sample_rules.dart';

const parent = 'NBE/NPK 15/ABCD/01';
String kode(String letter) => parent.replaceFirst('ABCD', letter);

const permissions = [
  PermissionConstants.pupukMobileKirimLab,
  PermissionConstants.pupukMobileArsipGudangNt,
  PermissionConstants.pupukMobileKeluarGudangNt,
  PermissionConstants.pupukMobileKirimLabExternal,
];

DataSampelPupuk record({
  Set<String> inLab = const {},
  String? arsip,
  String? noSertifikat,
  String? noSertifikat2,
}) => DataSampelPupuk(
  id: 1,
  kodeSampel: parent,
  tanggalArsipGudangNt: arsip,
  noSertifikat: noSertifikat,
  noSertifikat2: noSertifikat2,
  trackingSampelPupuk: jsonEncode([
    for (final l in ['A', 'B', 'C', 'D'])
      [kode(l), null, null, inLab.contains(l) ? '2026-11-01' : null],
  ]),
);

List<String> allowed(DataSampelPupuk data, String letter) =>
    allowedPupukActivityTypes(
      permissions,
      null,
      dataSampelPupukFallback: data,
      individualKodeSampel: kode(letter),
    );

void main() {
  test('each sample letter only gets its own activity', () {
    expect(allowed(record(), 'A'), [kKirimLab]);
    expect(allowed(record(), 'B'), [kArsipGudangNt]);
    expect(allowed(record(), 'C'), [kKirimLabExternal]);
    expect(allowed(record(), 'D'), [kKirimLab]);
  });

  test('labels activities with the samples they accept', () {
    expect(
      [
        for (final type in [
          kKirimLab,
          kArsipGudangNt,
          kKeluarGudangNt,
          kKirimLabExternal,
          kKirimDariEstate,
        ])
          pupukActivityLabelWithSamples(type),
      ],
      [
        'Kirim Lab (A, D)',
        'Arsip Gudang NT (B)',
        'Keluar Gudang NT (B)',
        'Kirim Lab External (C)',
        'Kirim dari Estate',
      ],
    );
  });

  test('keluar gudang follows arsip gudang', () {
    expect(allowed(record(arsip: '2026-11-02'), 'B'), [kKeluarGudangNt]);
  });

  test('a sample already in the internal lab cannot be archived', () {
    expect(allowed(record(inLab: {'B'}), 'B'), isNot(contains(kArsipGudangNt)));
  });

  test('explains why a sample cannot use an activity', () {
    expect(
      sampleActivityBlockedReason(parent, kode('B'), kKirimLab),
      contains('hanya untuk sampel A atau D'),
    );
    expect(sampleActivityBlockedReason(parent, kode('D'), kKirimLab), isNull);
    expect(sampleActivityBlockedReason('X/1', 'X/1', kKirimLab), isNull);
    expect(
      sampleActivityBlockedReason('X/1', 'X/1', kArsipGudangNt),
      isNotNull,
    );
  });

  test('two sertifikat are needed only when A and D are both in the lab', () {
    final onlyA = record(inLab: {'A'}, noSertifikat: 'S-A');
    expect(requiresSecondSertifikat(onlyA), isFalse);
    expect(sertifikatComplete(onlyA), isTrue);

    final both = record(inLab: {'A', 'D'}, noSertifikat: 'S-A');
    expect(requiresSecondSertifikat(both), isTrue);
    expect(sertifikatComplete(both), isFalse);
    expect(
      sertifikatComplete(
        record(inLab: {'A', 'D'}, noSertifikat: 'S-A', noSertifikat2: 'S-D'),
      ),
      isTrue,
    );
  });

  test('reports the latest step of each sample', () {
    final statuses = individualSampleStatuses(
      record(inLab: {'A'}, arsip: '2026-11-02'),
    );
    expect(
      [for (final s in statuses) s.status],
      ['Kirim Lab', 'Arsip Gudang NT', 'Gudang', 'Gudang (opsional ke lab)'],
    );
  });
}
