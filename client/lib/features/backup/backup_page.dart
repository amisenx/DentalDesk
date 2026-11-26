import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart' hide FileType;
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_widgets.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  BackupStatusInfo? _status;
  BackupSettingsInfo? _settings;
  List<BackupRecordInfo> _history = const [];
  bool _loading = true;
  BackupJob? _job;
  Timer? _poll;

  final _destination = TextEditingController();
  final _fallback = TextEditingController();
  final _passphrase = TextEditingController();
  final _currentPassphrase = TextEditingController();
  bool _autoEnabled = true;
  String _frequency = 'DAILY';
  int _retainDaily = 7;
  int _retainWeekly = 4;
  int _retainMonthly = 12;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_status == null && _loading) {
      _reload();
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _destination.dispose();
    _fallback.dispose();
    _passphrase.dispose();
    _currentPassphrase.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final api = context.api;
      final url = context.baseUrl;
      final status = await api.backupStatus(url);
      final settings = await api.backupSettings(url);
      final history = await api.backupHistory(url);
      if (!mounted) return;
      setState(() {
        _status = status;
        _settings = settings;
        _history = history;
        _autoEnabled = settings.autoEnabled;
        _frequency = settings.frequency;
        _destination.text = settings.destinationPath ?? '';
        _fallback.text = settings.fallbackPath ?? '';
        _retainDaily = settings.retainDaily;
        _retainWeekly = settings.retainWeekly;
        _retainMonthly = settings.retainMonthly;
        _loading = false;
        if (status.job != null && !status.job!.done) {
          _watch(status.job!.id);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast(e.toString());
    }
  }

  void _watch(String id) {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 400), (_) async {
      try {
        final job = await context.api.backupJob(context.baseUrl, id);
        if (!mounted) return;
        setState(() => _job = job);
        if (job.done) {
          _poll?.cancel();
          await _reload();
          if (!mounted) return;
          if (job.success) {
            _toast(job.operation == 'RESTORE' ? S.backupRestoreDone : S.backupDone);
          } else if (job.errorMessage != null) {
            _toast(job.errorMessage!);
          }
        }
      } catch (e) {
        _poll?.cancel();
        if (mounted) _toast(e.toString());
      }
    });
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String?> _askPassphrase({String? title}) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title ?? S.backupPassphraseRequiredTitle),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(hintText: S.backupEnterPassphrase),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            style: DDButtons.primary(height: 40),
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text(S.confirm),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _create() async {
    if (_settings?.passphraseConfigured != true) {
      _toast(S.backupPassphraseHint);
      return;
    }
    try {
      final job = await context.api.createBackup(context.baseUrl);
      setState(() => _job = job);
      _watch(job.id);
    } catch (e) {
      _toast(e.toString());
    }
  }

  Future<void> _restoreFrom(String path) async {
    final passphrase = await _askPassphrase();
    if (passphrase == null || passphrase.isEmpty || !mounted) return;
    try {
      var inspect = await context.api.inspectBackup(
        context.baseUrl,
        path: path,
        passphrase: passphrase,
      );
      inspect = await _waitJob(inspect.id);
      if (!mounted) return;
      if (!inspect.success) {
        _toast(inspect.errorMessage ?? S.unknownError);
        return;
      }
      final meta = inspect.inspect;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(S.backupRestoreConfirmTitle),
          content: Text(
            '${S.backupRestoreConfirm}\n\n'
            '${meta?.fileName ?? path}\n'
            '${faDateTime(meta?.createdAt)} · ${faFileSize(meta?.sizeBytes)}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(S.cancel),
            ),
            ElevatedButton(
              style: DDButtons.danger(),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(S.backupRestore),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      final job = await context.api.restoreBackup(
        context.baseUrl,
        path: path,
        passphrase: passphrase,
      );
      setState(() => _job = job);
      _watch(job.id);
    } catch (e) {
      _toast(e.toString());
    }
  }

  Future<BackupJob> _waitJob(String id) async {
    final api = context.api;
    final url = context.baseUrl;
    for (var i = 0; i < 80; i++) {
      final job = await api.backupJob(url, id);
      if (job.done) return job;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw ApiTimeout();
  }

  Future<void> _pickRestoreFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip', 'ddbak'],
    );
    final path = result?.files.single.path;
    if (path != null) {
      await _restoreFrom(path);
    }
  }

  Future<void> _browse(TextEditingController controller) async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir != null) {
      setState(() => controller.text = dir);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final body = <String, dynamic>{
        'autoEnabled': _autoEnabled,
        'frequency': _frequency,
        'destinationPath': _destination.text.trim(),
        'fallbackPath': _fallback.text.trim(),
        'retainDaily': _retainDaily,
        'retainWeekly': _retainWeekly,
        'retainMonthly': _retainMonthly,
      };
      if (_passphrase.text.trim().isNotEmpty) {
        body['passphrase'] = _passphrase.text.trim();
        if (_currentPassphrase.text.trim().isNotEmpty) {
          body['currentPassphrase'] = _currentPassphrase.text.trim();
        }
      }
      await context.api.updateBackupSettings(context.baseUrl, body);
      _passphrase.clear();
      _currentPassphrase.clear();
      await _reload();
      if (mounted) _toast(S.save);
    } catch (e) {
      _toast(e.toString());
    }
  }

  Future<void> _delete(BackupRecordInfo record) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.backupDelete),
        content: const Text(S.backupDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            style: DDButtons.danger(),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(S.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.api.deleteBackup(context.baseUrl, record.id);
      await _reload();
    } catch (e) {
      _toast(e.toString());
    }
  }

  Future<void> _openFolder(String? path) async {
    if (path == null || path.isEmpty) return;
    final dir = File(path).parent.path;
    if (Platform.isWindows) {
      await Process.run('explorer', [dir]);
    } else {
      await Process.run('xdg-open', [dir]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DDToolbar(
          title: S.backupTitle,
          subtitle: S.backupSubtitle,
          actions: [
            DDIconButton(
              icon: Icons.refresh_rounded,
              tooltip: S.refresh,
              onPressed: _reload,
            ),
            ElevatedButton.icon(
              onPressed: _pickRestoreFile,
              style: DDButtons.soft(),
              icon: const Icon(Icons.settings_backup_restore_rounded, size: 18),
              label: const Text(S.backupRestore),
            ),
            ElevatedButton.icon(
              onPressed: _create,
              style: DDButtons.primary(height: 40),
              icon: const Icon(Icons.save_alt_rounded, size: 18),
              label: const Text(S.backupNow),
            ),
          ],
        ),
        Expanded(
          child: _loading && _status == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: DDInsets.page,
                  children: [
                    if (_job != null && !_job!.done) _progressCard(),
                    if (_status?.staleWarning != null) ...[
                      _warning(_status!.staleWarning!),
                      const SizedBox(height: 16),
                    ],
                    _statusGrid(),
                    const SizedBox(height: 16),
                    _settingsCard(),
                    const SizedBox(height: 16),
                    _historyCard(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _progressCard() {
    final job = _job!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DDCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              job.operation == 'RESTORE' ? S.backupRestoring : S.backupWorking,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: job.percent / 100,
              color: DDColors.primary,
              backgroundColor: DDColors.primarySoft,
            ),
            const SizedBox(height: 8),
            Text(
              faDigits('${job.percent}٪'),
              style: const TextStyle(color: DDColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _warning(String key) {
    final text = switch (key) {
      'backup.stale' => S.backupLastSuccess,
      'backup.never' => S.backupNone,
      'backup.passphrase.required' => S.backupPassphraseHint,
      _ => key,
    };
    return DDCard(
      color: DDColors.peach,
      borderColor: DDColors.warning.withValues(alpha: 0.35),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: DDColors.warning),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _statusGrid() {
    final s = _status;
    return DDMetricGrid(
      children: [
        StatCard(
          label: S.backupLastSuccess,
          value: faDateTime(s?.lastSuccessfulAt),
          icon: Icons.event_available_rounded,
          bubbleColor: DDColors.mint,
        ),
        StatCard(
          label: S.backupLastStatus,
          value: _statusLabel(s?.lastStatus),
          icon: Icons.verified_rounded,
          bubbleColor: DDColors.primarySoft,
        ),
        StatCard(
          label: S.backupCount,
          value: faDigit(s?.availableCount ?? 0),
          icon: Icons.inventory_2_rounded,
          bubbleColor: DDColors.sky,
        ),
        StatCard(
          label: S.backupLastSize,
          value: faFileSize(s?.lastSizeBytes),
          icon: Icons.sd_storage_rounded,
          bubbleColor: DDColors.surfaceLavender,
        ),
        StatCard(
          label: S.backupAuto,
          value: (s?.autoEnabled ?? true) ? S.backupEnabled : S.backupDisabled,
          icon: Icons.schedule_rounded,
          bubbleColor: DDColors.primarySoft,
        ),
        StatCard(
          label: S.backupDestination,
          value: s?.destination ?? S.none,
          icon: Icons.folder_rounded,
          bubbleColor: DDColors.sky,
        ),
      ],
    );
  }

  Widget _settingsCard() {
    return DDFormSection(
      title: S.backupSettings,
      icon: Icons.tune_rounded,
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(S.backupAuto),
            value: _autoEnabled,
            activeThumbColor: DDColors.primary,
            onChanged: (v) => setState(() => _autoEnabled = v),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _frequency,
            decoration: const InputDecoration(labelText: S.backupFrequency),
            items: const [
              DropdownMenuItem(value: 'DAILY', child: Text(S.backupDaily)),
              DropdownMenuItem(value: 'WEEKLY', child: Text(S.backupWeekly)),
              DropdownMenuItem(value: 'MONTHLY', child: Text(S.backupMonthly)),
            ],
            onChanged: (v) => setState(() => _frequency = v ?? 'DAILY'),
          ),
          const SizedBox(height: 12),
          _pathField(_destination, S.backupDestination),
          const SizedBox(height: 12),
          _pathField(_fallback, S.backupFallback),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _number(S.backupRetainDaily, _retainDaily, (v) => _retainDaily = v)),
              const SizedBox(width: 8),
              Expanded(child: _number(S.backupRetainWeekly, _retainWeekly, (v) => _retainWeekly = v)),
              const SizedBox(width: 8),
              Expanded(child: _number(S.backupRetainMonthly, _retainMonthly, (v) => _retainMonthly = v)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${S.backupNext}: ${faDateTime(_settings?.nextScheduledAt)}',
            style: const TextStyle(color: DDColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          if (_settings?.passphraseConfigured == true)
            TextField(
              controller: _currentPassphrase,
              obscureText: true,
              decoration: const InputDecoration(labelText: S.backupPassphraseCurrent),
            ),
          if (_settings?.passphraseConfigured == true) const SizedBox(height: 12),
          TextField(
            controller: _passphrase,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: S.backupPassphraseNew,
              helperText: S.backupPassphraseHint,
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ElevatedButton(
              style: DDButtons.primary(height: 40),
              onPressed: _saveSettings,
              child: const Text(S.save),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pathField(TextEditingController controller, String label) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: label),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () => _browse(controller),
          child: const Text(S.backupBrowse),
        ),
      ],
    );
  }

  Widget _number(String label, int value, ValueChanged<int> onChanged) {
    return TextFormField(
      initialValue: '$value',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      onChanged: (v) {
        final n = int.tryParse(v);
        if (n != null && n > 0) onChanged(n);
      },
    );
  }

  Widget _historyCard() {
    return DDFormSection(
      title: S.backupHistory,
      icon: Icons.history_rounded,
      child: _history.isEmpty
          ? const Text(S.backupNone, style: TextStyle(color: DDColors.textMuted))
          : Column(
              children: [
                for (final record in _history) ...[
                  _historyRow(record),
                  const Divider(height: 1),
                ],
              ],
            ),
    );
  }

  Widget _historyRow(BackupRecordInfo record) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.fileName ?? S.none,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${faDateTime(record.createdAt)} · ${faFileSize(record.sizeBytes)} · '
                  '${record.type == 'AUTOMATIC' ? S.backupTypeAuto : S.backupTypeManual} · '
                  '${_statusLabel(record.status)}',
                  style: const TextStyle(color: DDColors.textMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: S.backupOpenFolder,
            onPressed: () => _openFolder(record.filePath),
            icon: const Icon(Icons.folder_open_rounded, size: 18),
          ),
          IconButton(
            tooltip: S.backupRestore,
            onPressed: record.filePath == null
                ? null
                : () => _restoreFrom(record.filePath!),
            icon: const Icon(Icons.settings_backup_restore_rounded, size: 18),
          ),
          IconButton(
            tooltip: S.delete,
            onPressed: () => _delete(record),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: DDColors.error),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String? status) {
    return switch (status) {
      'SUCCESS' => S.backupStatusSuccess,
      'FAILED' => S.backupStatusFailed,
      'IN_PROGRESS' => S.backupStatusProgress,
      _ => S.none,
    };
  }
}

class ApiTimeout implements Exception {
  @override
  String toString() => S.serverError;
}
