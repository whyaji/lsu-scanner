import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/app_constants.dart';
import '../../../widgets/inline_pdf_preview_panel.dart';
import '../../../core/database/daos/kirim_dari_estate_dao.dart';
import '../../../core/database/daos/kirim_dari_sub_station_dao.dart';
import '../../../core/database/daos/kirim_lab_dao.dart';
import '../../../core/database/daos/kirim_sertifikat_estate_dao.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/models/kirim_dari_estate.dart';
import '../../../core/database/models/kirim_dari_sub_station.dart';
import '../../../core/database/models/kirim_lab.dart';
import '../../../core/database/models/sample_disposition.dart';
import '../../../core/database/models/kirim_sertifikat_estate.dart';
import '../../sample/screens/full_screen_image_preview_screen.dart';
import '../constants/pupuk_activity_types.dart';
import '../../../core/utils/date_utils.dart' as app_date_utils;
import '../../../widgets/feedback/app_dialog.dart';
import '../../home/providers/home_counts_refresh_provider.dart';
import '../../../widgets/feedback/app_notice_type.dart';

class SampelPupukActivityDetailScreen extends ConsumerStatefulWidget {
  final String activityType;
  final int id;

  const SampelPupukActivityDetailScreen({
    super.key,
    required this.activityType,
    required this.id,
  });

  @override
  ConsumerState<SampelPupukActivityDetailScreen> createState() =>
      _SampelPupukActivityDetailScreenState();
}

class _SampelPupukActivityDetailScreenState
    extends ConsumerState<SampelPupukActivityDetailScreen> {
  KirimDariEstateDao get _kirimDariEstateDao =>
      ref.read(kirimDariEstateDaoProvider);
  KirimDariSubStationDao get _kirimDariSubStationDao =>
      ref.read(kirimDariSubStationDaoProvider);
  KirimLabDao get _kirimLabDao => ref.read(kirimLabDaoProvider);
  KirimSertifikatEstateDao get _kirimSertifikatEstateDao =>
      ref.read(kirimSertifikatEstateDaoProvider);
  final GlobalKey<InlinePdfPreviewPanelState> _sertifikatPdfPanelKey =
      GlobalKey<InlinePdfPreviewPanelState>();
  bool _loading = true;
  KirimDariEstate? _kirimEstate;
  KirimDariSubStation? _kirimSubStation;
  KirimLab? _kirimLab;
  KirimSertifikatEstate? _kirimSertifikat;
  SampleDisposition? _disposition;

  Future<void> _load() async {
    setState(() => _loading = true);
    switch (widget.activityType) {
      case kKirimDariEstate:
        final row = await _kirimDariEstateDao.getById(widget.id);
        if (mounted) {
          setState(() {
            _kirimEstate = row;
            _loading = false;
          });
        }
        break;
      case kKirimDariSubStation:
        final row = await _kirimDariSubStationDao.getById(widget.id);
        if (mounted) {
          setState(() {
            _kirimSubStation = row;
            _loading = false;
          });
        }
        break;
      case kKirimLab:
        final row = await _kirimLabDao.getById(widget.id);
        if (mounted) {
          setState(() {
            _kirimLab = row;
            _loading = false;
          });
        }
        break;
      case kKirimSertifikatEstate:
        final row = await _kirimSertifikatEstateDao.getById(widget.id);
        if (mounted) {
          setState(() {
            _kirimSertifikat = row;
            _loading = false;
          });
        }
        break;
      case kArsipGudangNt:
      case kKeluarGudangNt:
      case kKirimLabExternal:
        final row = await ref
            .read(sampleDispositionDaoProvider(widget.activityType))
            .getById(widget.id);
        if (mounted) {
          setState(() {
            _disposition = row;
            _loading = false;
          });
        }
        break;
      default:
        if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Color _statusColor(BuildContext context, String status) {
    final scheme = Theme.of(context).colorScheme;
    switch (status) {
      case AppConstants.statusUploaded:
        return AppNoticeType.success.resolve(context).accent;
      case AppConstants.statusError:
        return scheme.error;
      default:
        return AppNoticeType.warning.resolve(context).accent;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case AppConstants.statusUploaded:
        return 'Terunggah';
      case AppConstants.statusError:
        return 'Gagal';
      default:
        return 'Menunggu';
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Hapus data?',
      message:
          'Data aktivitas akan dihapus dari perangkat dan tidak dapat '
          'dipulihkan. Data yang sudah diunggah tetap ada di server.',
      confirmLabel: 'Hapus',
      tone: AppDialogTone.destructive,
    );
    if (confirmed != true || !mounted) return;
    switch (widget.activityType) {
      case kKirimDariEstate:
        await _kirimDariEstateDao.delete(widget.id);
        break;
      case kKirimDariSubStation:
        await _kirimDariSubStationDao.delete(widget.id);
        break;
      case kKirimLab:
        await _kirimLabDao.delete(widget.id);
        break;
      case kKirimSertifikatEstate:
        await _kirimSertifikatEstateDao.delete(widget.id);
        break;
      case kArsipGudangNt:
      case kKeluarGudangNt:
      case kKirimLabExternal:
        await ref
            .read(sampleDispositionDaoProvider(widget.activityType))
            .delete(widget.id);
        break;
    }
    ref.read(fertilizerCountsRefreshProvider.notifier).state++;
    if (!mounted) return;
    await _popRoute(true);
  }

  Future<void> _popRoute([Object? result]) async {
    await _sertifikatPdfPanelKey.currentState?.prepareForRoutePop();
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  Future<void> _onBackPressed() async {
    await _popRoute();
  }

  bool get _hasSertifikatPdf {
    final path = _kirimSertifikat?.fileSertifikat.trim() ?? '';
    return path.isNotEmpty && File(path).existsSync();
  }

  bool get _hasData =>
      _kirimEstate != null ||
      _kirimSubStation != null ||
      _kirimLab != null ||
      _kirimSertifikat != null ||
      _disposition != null;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail'),
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (!_hasData) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail'),
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
        ),
        body: const Center(child: Text('Data tidak ditemukan')),
      );
    }

    final title = labelForPupukActivityType(widget.activityType);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _onBackPressed();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _onBackPressed,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete),
              color: Theme.of(context).colorScheme.onSurface,
              onPressed: _confirmAndDelete,
              tooltip: 'Hapus',
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_hasSertifikatPdf)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: InlinePdfPreviewPanel(
                    key: _sertifikatPdfPanelKey,
                    filePath: _kirimSertifikat!.fileSertifikat.trim(),
                    wrapInCard: true,
                    titleStyle: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_kirimEstate != null)
                        _buildKirimEstateContent(_kirimEstate!),
                      if (_kirimSubStation != null)
                        _buildKirimSubStationContent(_kirimSubStation!),
                      if (_kirimLab != null) _buildKirimLabContent(_kirimLab!),
                      if (_kirimSertifikat != null)
                        _buildKirimSertifikatInfo(_kirimSertifikat!),
                      if (_disposition != null)
                        _buildDispositionContent(_disposition!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(String? fotoPath, String subtitle) {
    final colorScheme = Theme.of(context).colorScheme;
    final path = fotoPath != null && fotoPath.isNotEmpty ? fotoPath : null;
    final exists = path != null && File(path).existsSync();
    final pathValue = path; // promote for closure
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: exists && pathValue != null
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => FullScreenImagePreviewScreen(
                      imagePath: pathValue,
                      title: subtitle,
                      details: const {},
                    ),
                  ),
                );
              }
            : null,
        borderRadius: BorderRadius.circular(8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: exists && pathValue != null
              ? Image.file(
                  File(pathValue),
                  height: 260,
                  width: double.infinity,
                  fit: BoxFit.cover,
                )
              : Container(
                  height: 200,
                  color: colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.image_not_supported,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tidak ada foto',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: valueColor ?? colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKirimSubStationContent(KirimDariSubStation r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPhotoSection(
          r.fotoKirimDariSubStation,
          'Kirim dari Sub Station - ${r.kodeSampel}',
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Kode Sampel', r.kodeSampel),
                _buildInfoRow(
                  'Tanggal Kirim dari Sub Station',
                  app_date_utils.DateUtils.formatDateTimeFromIso(
                    r.tanggalKirimDariSubStation,
                  ),
                ),
                if (r.namaPengirimSubStation != null &&
                    r.namaPengirimSubStation!.isNotEmpty)
                  _buildInfoRow('Nama Pengirim', r.namaPengirimSubStation!),
                _buildInfoRow(
                  'Status',
                  _statusLabel(r.status),
                  valueColor: _statusColor(context, r.status),
                ),
                if (r.errorMessage != null && r.errorMessage!.isNotEmpty)
                  _buildInfoRow(
                    'Kesalahan',
                    r.errorMessage!,
                    valueColor: Theme.of(context).colorScheme.error,
                  ),
                _buildInfoRow(
                  'Dibuat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.createdAt),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKirimEstateContent(KirimDariEstate r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPhotoSection(
          r.fotoKirimDariEstate,
          'Kirim dari Estate - ${r.kodeSampel}',
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Kode Sampel', r.kodeSampel),
                _buildInfoRow(
                  'Tanggal Kirim dari Estate',
                  app_date_utils.DateUtils.formatDateTimeFromIso(
                    r.tanggalKirimDariEstate,
                  ),
                ),
                if (r.namaPengirim != null && r.namaPengirim!.isNotEmpty)
                  _buildInfoRow('Nama Pengirim', r.namaPengirim!),
                _buildInfoRow(
                  'Status',
                  _statusLabel(r.status),
                  valueColor: _statusColor(context, r.status),
                ),
                if (r.errorMessage != null && r.errorMessage!.isNotEmpty)
                  _buildInfoRow(
                    'Kesalahan',
                    r.errorMessage!,
                    valueColor: Theme.of(context).colorScheme.error,
                  ),
                _buildInfoRow(
                  'Dibuat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.createdAt),
                ),
                if (r.updatedAt != null)
                  _buildInfoRow(
                    'Diperbarui',
                    app_date_utils.DateUtils.formatDateTimeFromIso(
                      r.updatedAt!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDispositionContent(SampleDisposition r) {
    final label = labelForPupukActivityType(widget.activityType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPhotoSection(r.foto, '$label - ${r.kodeSampel}'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Kode Sampel', r.kodeSampel),
                _buildInfoRow(
                  'Tanggal $label',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.tanggal),
                ),
                if (r.catatan != null) _buildInfoRow('Catatan', r.catatan!),
                _buildInfoRow(
                  'Status',
                  _statusLabel(r.status),
                  valueColor: _statusColor(context, r.status),
                ),
                if (r.errorMessage != null && r.errorMessage!.isNotEmpty)
                  _buildInfoRow(
                    'Kesalahan',
                    r.errorMessage!,
                    valueColor: Theme.of(context).colorScheme.error,
                  ),
                _buildInfoRow(
                  'Dibuat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.createdAt),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKirimLabContent(KirimLab r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPhotoSection(r.fotoKirimLab, 'Kirim Lab - ${r.kodeSampel}'),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Kode Sampel', r.kodeSampel),
                if (r.noSurat != null && r.noSurat!.isNotEmpty)
                  _buildInfoRow('No. Surat', r.noSurat!),
                _buildInfoRow(
                  'Tanggal Kirim Lab',
                  app_date_utils.DateUtils.formatDateTimeFromIso(
                    r.tanggalKirimLab,
                  ),
                ),
                _buildInfoRow(
                  'Status',
                  _statusLabel(r.status),
                  valueColor: _statusColor(context, r.status),
                ),
                if (r.errorMessage != null && r.errorMessage!.isNotEmpty)
                  _buildInfoRow(
                    'Kesalahan',
                    r.errorMessage!,
                    valueColor: Theme.of(context).colorScheme.error,
                  ),
                _buildInfoRow(
                  'Dibuat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.createdAt),
                ),
                if (r.updatedAt != null)
                  _buildInfoRow(
                    'Diperbarui',
                    app_date_utils.DateUtils.formatDateTimeFromIso(
                      r.updatedAt!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKirimSertifikatInfo(KirimSertifikatEstate r) {
    final pdfPath = r.fileSertifikat.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_hasSertifikatPdf && pdfPath.isNotEmpty) ...[
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: AppNoticeType.warning.resolve(context).accent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'File sertifikat tidak ditemukan di perangkat:\n${p.basename(pdfPath)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Kode Sampel', r.kodeSampel),
                _buildInfoRow(
                  'Tanggal Kirim Sertifikat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(
                    r.tanggalKirimSertifikatEstate,
                  ),
                ),
                _buildInfoRow('Rekomendasi', r.rekomendasi),
                if (pdfPath.isNotEmpty)
                  _buildInfoRow('File Sertifikat', p.basename(pdfPath)),
                if (r.fileSertifikat2 != null)
                  _buildInfoRow(
                    'File Sertifikat D',
                    p.basename(r.fileSertifikat2!),
                  ),
                _buildInfoRow(
                  'Status',
                  _statusLabel(r.status),
                  valueColor: _statusColor(context, r.status),
                ),
                if (r.errorMessage != null && r.errorMessage!.isNotEmpty)
                  _buildInfoRow(
                    'Kesalahan',
                    r.errorMessage!,
                    valueColor: Theme.of(context).colorScheme.error,
                  ),
                _buildInfoRow(
                  'Dibuat',
                  app_date_utils.DateUtils.formatDateTimeFromIso(r.createdAt),
                ),
                if (r.updatedAt != null)
                  _buildInfoRow(
                    'Diperbarui',
                    app_date_utils.DateUtils.formatDateTimeFromIso(
                      r.updatedAt!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
