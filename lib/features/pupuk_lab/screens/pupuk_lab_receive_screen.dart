import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/display/app_error_state.dart';
import '../../../widgets/display/app_loading_state.dart';
import '../../../widgets/feedback/app_dialog.dart';
import '../../../widgets/layout/app_page.dart';
import '../../../widgets/layout/app_sticky_action_bar.dart';
import '../../pupuk/screens/upload_sampel_pupuk_screen.dart';
import '../models/pupuk_lab.dart';
import '../models/pupuk_lab_draft.dart';
import '../providers/pupuk_lab_draft_notifier.dart';
import '../widgets/steps/pupuk_lab_samples_step.dart';

class PupukLabReceiveScreen extends ConsumerStatefulWidget {
  const PupukLabReceiveScreen({super.key, this.editing});
  final PupukLab? editing;

  @override
  ConsumerState<PupukLabReceiveScreen> createState() => _PupukLabReceiveScreenState();
}

class _PupukLabReceiveScreenState extends ConsumerState<PupukLabReceiveScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _showError = false;
  bool _allowPop = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      final editing = widget.editing;
      final draft = editing == null
          ? PupukLabDraft.empty()
          : PupukLabDraft.fromReceipt(
              receipt: editing,
              samples: await ref.read(pupukLabScanResolverProvider).describeSamples(editing.samples),
            );
      if (!mounted) return;
      ref.read(pupukLabDraftProvider.notifier).start(draft);
      setState(() { _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e; });
    }
  }

  Future<void> _save() async {
    if (ref.read(pupukLabDraftProvider).samples.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(pupukLabDraftProvider.notifier).save(null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await AppDialog.error(context, title: 'Penerimaan belum tersimpan', message: 'Data tidak dapat ditulis ke perangkat: $e');
      return;
    }
    if (!mounted) return;
    setState(() { _saving = false; _allowPop = true; });
    final upload = await AppDialog.choice<bool>(context,
      title: 'Penerimaan tersimpan',
      message: 'Data tersimpan di perangkat. Unggah saat jaringan tersedia.',
      choices: const [
        AppDialogChoice(label: 'Unggah sekarang', value: true),
        AppDialogChoice(label: 'Nanti saja', value: false),
      ],
    );
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (upload == true) {
      navigator.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const UploadSampelPupukScreen()), (route) => route.isFirst);
    } else {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  Future<void> _leave() async {
    final leave = await AppDialog.confirm(context, title: 'Buang isian ini?', message: 'Isian yang belum disimpan akan hilang.', confirmLabel: 'Buang isian', cancelLabel: 'Lanjut mengisi', tone: AppDialogTone.destructive);
    if (!leave || !mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) Navigator.of(context).maybePop(); });
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(pupukLabDraftProvider);
    final title = widget.editing == null ? 'Terima Lab' : 'Ubah penerimaan';
    if (_loading) return AppPage(title: title, scroll: false, body: const AppLoadingState(itemCount: 4));
    if (_error != null) return AppPage(title: title, scroll: false, body: AppErrorState(title: 'Penerimaan tidak dapat dibuka', message: '$_error', onRetry: _start));
    return PopScope(
      canPop: _allowPop || !draft.dirty || _saving,
      onPopInvokedWithResult: (didPop, _) { if (!didPop && !_saving) _leave(); },
      child: AppPage(
        title: title,
        body: PupukLabSamplesStep(errors: _showError && draft.samples.isEmpty ? const {'samples': 'Tambahkan setidaknya satu sampel.'} : const {}),
        bottomBar: AppStickyActionBar(primaryLabel: 'Simpan penerimaan', primaryLoading: _saving, onPrimary: _saving ? null : _save),
      ),
    );
  }
}
