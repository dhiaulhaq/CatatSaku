import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/backup_service.dart';
import '../l10n/app_strings.dart';
import '../providers/money_provider.dart';

enum _EraseStepOneChoice { cancel, backupFirst, proceed }

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  /// Default Indonesian exact case-sensitive phrase (kept for tests/reference).
  static const String eraseConfirmationPhrase = 'HAPUS semua data CatatSaku';

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _backupService = BackupService();
  bool _isBusy = false;

  Future<void> _exportCsv() async {
    final s = AppStrings.read(context);
    setState(() => _isBusy = true);
    try {
      await _backupService.exportAndShareCsv();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.exportCsvError(e))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportJson() async {
    final s = AppStrings.read(context);
    setState(() => _isBusy = true);
    try {
      await _backupService.exportAndShareJson();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.exportJsonError(e))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _importJson() async {
    final s = AppStrings.read(context);
    final replaceExisting = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.restoreDialogTitle),
        content: Text(s.restoreDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.mergeDataBtn),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.replaceAllBtn),
          ),
        ],
      ),
    );

    if (replaceExisting == null || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final result = await _backupService.pickAndRestoreJson(
        replaceExisting: replaceExisting,
      );
      if (result == null || !mounted) return;

      await context.read<MoneyProvider>().refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.restoreSuccessSnack(
              result.transactionsCount,
              result.categoriesCount,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.restoreError(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// Multi-step confirmation flow before wiping all local data:
  /// Step 1: Warning dialog with 3 options (Cancel / Backup Data First / Continue).
  /// Step 2: Must manually type exact case-sensitive sentence before delete activates.
  Future<void> _startEraseAllDataFlow() async {
    final s = AppStrings.read(context);
    final stepOne = await showDialog<_EraseStepOneChoice>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: Text(s.eraseStep1Title),
        content: Text(s.eraseStep1Body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(_EraseStepOneChoice.cancel),
            child: Text(s.eraseStep1Cancel),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.of(ctx).pop(_EraseStepOneChoice.backupFirst),
            icon: const Icon(Icons.backup_rounded, size: 18),
            label: Text(s.eraseStep1Backup),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () =>
                Navigator.of(ctx).pop(_EraseStepOneChoice.proceed),
            child: Text(s.eraseStep1Proceed),
          ),
        ],
      ),
    );

    if (!mounted || stepOne == null || stepOne == _EraseStepOneChoice.cancel) {
      return;
    }

    if (stepOne == _EraseStepOneChoice.backupFirst) {
      await _exportJson();
      return;
    }

    // Step 2: Case-sensitive sentence verification
    final confirmed = await _showCaseSensitiveEraseDialog(s);
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await context.read<MoneyProvider>().eraseAllData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.eraseDoneSnack)),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool?> _showCaseSensitiveEraseDialog(AppStrings s) {
    final requiredPhrase = s.eraseConfirmationPhrase;
    final controller = TextEditingController();

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final typed = controller.text;
            final isExactMatch = typed == requiredPhrase;
            final theme = Theme.of(ctx);

            return AlertDialog(
              title: Text(s.eraseStep2Title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.eraseStep2Body),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.colorScheme.error.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        requiredPhrase,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: s.eraseInputLabel,
                        border: const OutlineInputBorder(),
                        helperText: typed.isEmpty
                            ? s.eraseHelperIdle
                            : isExactMatch
                                ? s.eraseHelperMatch
                                : s.eraseHelperMismatch,
                        helperStyle: TextStyle(
                          color: typed.isEmpty
                              ? null
                              : isExactMatch
                                  ? const Color(0xFF16A34A)
                                  : theme.colorScheme.error,
                          fontWeight:
                              typed.isEmpty ? null : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                  ),
                  onPressed: isExactMatch
                      ? () => Navigator.of(ctx).pop(true)
                      : null,
                  child: Text(s.erasePermanentBtn),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      children: [
        Card(
          elevation: 0,
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.privacyBannerTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.privacyBannerBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Appearance & Language
        Text(
          s.appearanceSectionTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.themeModeLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(
                          Icons.brightness_auto_rounded,
                          size: 20,
                        ),
                        tooltip: s.themeSystemTooltip,
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode_rounded, size: 20),
                        tooltip: s.themeLightTooltip,
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode_rounded, size: 20),
                        tooltip: s.themeDarkTooltip,
                      ),
                    ],
                    selected: {provider.themeMode},
                    onSelectionChanged: (selection) {
                      provider.setThemeMode(selection.first);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.languageLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<AppLanguage>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: AppLanguage.id,
                        label: Text('Bahasa'),
                        icon: Icon(Icons.translate_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: AppLanguage.en,
                        label: Text('English'),
                        icon: Icon(Icons.language_rounded, size: 18),
                      ),
                    ],
                    selected: {provider.language},
                    onSelectionChanged: (selection) {
                      provider.setLanguage(selection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Export & Backup
        Text(
          s.backupSectionTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: Text(s.exportCsvTitle),
                subtitle: Text(s.exportCsvSubtitle),
                trailing: _isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                onTap: _isBusy ? null : _exportCsv,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.data_object_rounded),
                title: Text(s.exportJsonTitle),
                subtitle: Text(s.exportJsonSubtitle),
                trailing: const Icon(Icons.ios_share_rounded),
                onTap: _isBusy ? null : _exportJson,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.restore_rounded),
                title: Text(s.restoreJsonTitle),
                subtitle: Text(s.restoreJsonSubtitle),
                trailing: const Icon(Icons.upload_file_rounded),
                onTap: _isBusy ? null : _importJson,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Danger Zone — Erase All Data
        Text(
          s.dangerZoneTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.error,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.error.withValues(alpha: 0.4),
            ),
          ),
          child: ListTile(
            leading: Icon(
              Icons.delete_forever_rounded,
              color: theme.colorScheme.error,
            ),
            title: Text(
              s.eraseAllTitle,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.error,
              ),
            ),
            subtitle: Text(s.eraseAllSubtitle),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.error,
            ),
            onTap: _isBusy ? null : _startEraseAllDataFlow,
          ),
        ),
      ],
    );
  }
}
