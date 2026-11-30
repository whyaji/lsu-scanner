import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart' as app_date_utils;
import '../../../core/database/daos/kirim_dari_estate_dao.dart';
import '../../../core/database/daos/kirim_dari_sub_station_dao.dart';
import '../../../core/database/daos/kirim_lab_dao.dart';
import '../../../core/database/daos/kirim_sertifikat_estate_dao.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_footer.dart';
import '../../../widgets/display/app_stat_card.dart';
import '../../../widgets/layout/app_card.dart';
import '../../../widgets/app_section_header.dart';
import '../../../widgets/sync_progress_modal.dart';
import '../providers/home_counts_refresh_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pupuk/constants/pupuk_activity_types.dart';
import '../../pupuk/constants/pupuk_sample_rules.dart';
import '../../pupuk/providers/sync_sampel_pupuk_provider.dart';
import '../../pupuk/screens/pupuk_qr_scanner_screen.dart';
import '../../pupuk/widgets/pupuk_activity_tile.dart';
import '../../pupuk/screens/data_sampel_pupuk_list_screen.dart';
import '../../pupuk/screens/sampel_pupuk_list_screen.dart';
import '../../pupuk/screens/upload_sampel_pupuk_screen.dart';
import '../../pupuk/screens/kirim_sertifikat_form_screen.dart';
import '../../pupuk_lab/providers/pupuk_lab_providers.dart';
import '../../pupuk_lab/screens/pupuk_lab_receive_screen.dart';
import '../../regional/providers/regional_provider.dart';
import '../../settings/screens/settings_screen.dart';

import '../../notifications/providers/notification_provider.dart';

class FertilizerHomeScreen extends ConsumerStatefulWidget {
  const FertilizerHomeScreen({
    super.key,
    this.showBackButton = true,
    this.showSettingsInAppBar = true,
  });

  final bool showBackButton;
  final bool showSettingsInAppBar;

  @override
  ConsumerState<FertilizerHomeScreen> createState() =>
      _FertilizerHomeScreenState();
}

class _FertilizerHomeScreenState extends ConsumerState<FertilizerHomeScreen> {
  KirimDariEstateDao get _kirimDariEstateDao =>
      ref.read(kirimDariEstateDaoProvider);
  KirimDariSubStationDao get _kirimDariSubStationDao =>
      ref.read(kirimDariSubStationDaoProvider);
  KirimLabDao get _kirimLabDao => ref.read(kirimLabDaoProvider);
  KirimSertifikatEstateDao get _kirimSertifikatEstateDao =>
      ref.read(kirimSertifikatEstateDaoProvider);
  int _pendingCount = 0;
  int _uploadedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
    ref.read(syncSampelPupukProvider.notifier).loadLastSyncTime();
  }

  Future<void> _loadCounts() async {
    final t2Pending = await _kirimDariEstateDao.getPending();
    final tSubPending = await _kirimDariSubStationDao.getPending();
    final t4Pending = await _kirimLabDao.getPending();
    final t5Pending = await _kirimSertifikatEstateDao.getPending();
    final pupukLabDao = ref.read(pupukLabDaoProvider);
    final labPending = await pupukLabDao.getPending();
    final labAll = await pupukLabDao.getAll();
    final t1All = await _kirimDariEstateDao.getAll();
    final tSubAll = await _kirimDariSubStationDao.getAll();
    final t2All = await _kirimLabDao.getAll();
    final t3All = await _kirimSertifikatEstateDao.getAll();
    var dispositionPending = 0;
    var dispositionUploaded = 0;
    for (final type in kSampleDispositionTypes) {
      final dao = ref.read(sampleDispositionDaoProvider(type));
      dispositionPending += (await dao.getPending()).length;
      dispositionUploaded += (await dao.getAll())
          .where((row) => row.status == AppConstants.statusUploaded)
          .length;
    }
    final pending =
        dispositionPending +
        t2Pending.length +
        tSubPending.length +
        t4Pending.length +
        t5Pending.length +
        labPending.length;
    int uploaded = dispositionUploaded;
    for (final row in t1All) {
      if (row.status == AppConstants.statusUploaded) uploaded++;
    }
    for (final row in tSubAll) {
      if (row.status == AppConstants.statusUploaded) uploaded++;
    }
    for (final row in t2All) {
      if (row.status == AppConstants.statusUploaded) uploaded++;
    }
    for (final row in t3All) {
      if (row.status == AppConstants.statusUploaded) uploaded++;
    }
    for (final row in labAll) {
      if (row.isUploaded) uploaded++;
    }
    if (mounted) {
      setState(() {
        _pendingCount = pending;
        _uploadedCount = uploaded;
      });
    }
  }

  Future<void> _sync() async {
    if (!mounted) return;
    final regional = ref.read(regionalProvider).selectedRegional ?? 1;
    final syncFuture = ref
        .read(syncSampelPupukProvider.notifier)
        .sync(regional);
    if (!mounted) return;
    showSyncProgressDialog<SyncSampelPupukState>(
      context: context,
      provider: syncSampelPupukProvider,
      isInProgress: (s) => s.isSyncing,
      errorMessage: (s) => s.error,
    );
    await syncFuture;
    if (mounted) _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final notificationState = ref.watch(notificationProvider);
    final unreadCount = notificationState.unreadCount;
    final user = authState.user;
    final hasAccess = user?.hasAnyPupukMobileAccess ?? false;
    final syncState = ref.watch(syncSampelPupukProvider);
    final regionalState = ref.watch(regionalProvider);
    final homeActivities = homePupukActivityTypes(user?.permissions);
    ref.listen<int>(fertilizerCountsRefreshProvider, (prev, next) {
      if (prev != null && next != prev && mounted) _loadCounts();
    });

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (!hasAccess) {
      return Scaffold(
        appBar: AppBar(
          leading: widget.showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null,
          title: const Text('Sampel Pupuk'),
          actions: [
            if (widget.showSettingsInAppBar) ...[
              IconButton(
                icon: Badge(
                  label: unreadCount > 0 ? Text('$unreadCount') : null,
                  isLabelVisible: unreadCount > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  Navigator.of(context).pushNamed('/notifications');
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Padding(
                    padding: AppSpacing.paddingXl,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 64,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        AppSpacing.gapLg,
                        Text(
                          'Anda tidak memiliki akses Sampel Pupuk.',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        AppSpacing.gapSm,
                        Text(
                          'Hubungi admin untuk mendapatkan izin mobile Pupuk (kirim estate/lab/sertifikat).',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: AppFooter(),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: widget.showBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: const Text('Sampel Pupuk'),
        actions: [
          if (widget.showSettingsInAppBar) ...[
            IconButton(
              icon: Badge(
                label: unreadCount > 0 ? Text('$unreadCount') : null,
                isLabelVisible: unreadCount > 0,
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () {
                Navigator.of(context).pushNamed('/notifications');
              },
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await _sync();
            await _loadCounts();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.paddingScreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selamat datang, ${authState.user?.nama ?? "Pengguna"}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      AppSpacing.gapSm,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (regionalState.selectedRegional != null)
                                  Text(
                                    'Regional ${regionalState.selectedRegional}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                Text(
                                  _formatDateTimeSync(
                                    syncState.lastSyncTime != null
                                        ? DateTime.parse(
                                            syncState.lastSyncTime!,
                                          )
                                        : null,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          TextButton.icon(
                            onPressed: syncState.isSyncing ? null : _sync,
                            style: TextButton.styleFrom(
                              backgroundColor: !syncState.isSyncing
                                  ? colorScheme.primary
                                  : colorScheme.surface,
                              foregroundColor: !syncState.isSyncing
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurface,
                            ),
                            icon: syncState.isSyncing
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.primary,
                                    ),
                                  )
                                : const Icon(Icons.sync, size: 18),
                            label: const Text('Sync'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapMd,

                Row(
                  children: [
                    Expanded(
                      child: AppStatCard(
                        label: 'Menunggu',
                        value: _pendingCount.toString(),
                        icon: Icons.pending,
                        onTap: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => const SampelPupukListScreen(
                                    isPending: true,
                                  ),
                                ),
                              )
                              .then((_) => _loadCounts());
                        },
                      ),
                    ),
                    AppSpacing.gapMd,
                    Expanded(
                      child: AppStatCard(
                        label: 'Terunggah',
                        value: _uploadedCount.toString(),
                        icon: Icons.cloud_done,
                        onTap: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => const SampelPupukListScreen(
                                    isPending: false,
                                  ),
                                ),
                              )
                              .then((_) => _loadCounts());
                        },
                      ),
                    ),
                  ],
                ),
                if (homeActivities.isNotEmpty) ...[
                  AppSectionHeader(title: 'Aktivitas'),
                  AppSpacing.gapSm,
                  ...homeActivities.map(
                    (type) => PupukActivityTile(
                      label: pupukActivityLabelWithSamples(type),
                      icon: Icons.qr_code_scanner,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => type == kPupukLab
                                ? const PupukLabReceiveScreen()
                                : PupukQRScannerScreen(activityType: type),
                          ),
                        );
                      },
                    ),
                  ),
                  AppSpacing.gapSm,
                ],
                AppSectionHeader(title: 'Aksi cepat'),
                AppSpacing.gapSm,
                if (user?.hasPupukMobileKirimSertifikat ?? false) ...[
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => const KirimSertifikatFormScreen(),
                            ),
                          )
                          .then((_) => _loadCounts());
                    },
                    icon: const Icon(Icons.send, size: 24),
                    label: const Text('Kirim Sertifikat'),
                  ),
                  AppSpacing.gapSm,
                ],
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (context) =>
                                const UploadSampelPupukScreen(),
                          ),
                        )
                        .then((_) => _loadCounts());
                  },
                  icon: const Icon(Icons.cloud_upload, size: 24),
                  label: Text(
                    _pendingCount > 0
                        ? 'Unggah Sampel ($_pendingCount)'
                        : 'Unggah Sampel',
                  ),
                ),
                AppSectionHeader(title: 'Data'),
                AppSpacing.gapSm,
                PupukActivityTile(
                  label: 'Data Sampel Pupuk',
                  icon: Icons.inventory_2_outlined,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DataSampelPupukListScreen(),
                      ),
                    );
                  },
                ),
                AppSpacing.gapLg,
                const Center(child: AppFooter()),
                AppSpacing.gapMd,
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDateTimeSync(DateTime? dateTime) {
    if (dateTime != null) {
      try {
        final localDt = dateTime.isUtc ? dateTime.toLocal() : dateTime;
        return 'Sinkron Terakhir: ${app_date_utils.DateUtils.formatDateTimeForDisplay(localDt)}';
      } catch (_) {
        return 'Sinkron Terakhir: ${dateTime.toIso8601String()}';
      }
    } else {
      return 'Belum pernah sinkronisasi';
    }
  }
}
