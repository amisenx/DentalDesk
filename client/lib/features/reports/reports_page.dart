import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/open_bytes.dart' show saveBytesWithDialog;
import '../../core/widgets/dd_widgets.dart';

/// The two clinical reports, as direct downloads: the comprehensive
/// patient record report and the comprehensive treatment session
/// report (with teeth and images). No preview — the generated PDF is
/// always saved through a native save dialog.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  List<Patient>? _patients;

  // Record report selection.
  Patient? _recordPatient;

  // Session report selection.
  Patient? _sessionPatient;
  List<TreatmentSession>? _sessions;
  TreatmentSession? _selectedSession;

  bool _busyRecord = false;
  bool _busySession = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    try {
      final page = await context.api
          .listPatients(context.baseUrl, page: 0, size: 200);
      if (mounted) setState(() => _patients = page.content);
    } catch (_) {}
  }

  Future<void> _loadSessions(Patient patient) async {
    try {
      final sessions =
          await context.api.patientSessions(context.baseUrl, patient.id);
      if (mounted) {
        setState(() {
          _sessions = sessions;
          _selectedSession = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _recordNumber(Patient patient) =>
      patient.dentalRecord?.recordNumber ?? 'PID-${patient.id}';

  /// Download-only: generated fresh from the latest data and saved
  /// through a native save dialog.
  Future<void> _download(
    Future<List<int>> Function() fetch,
    String fileName,
    String busyFlag,
  ) async {
    setState(() {
      if (busyFlag == 'record') {
        _busyRecord = true;
      } else {
        _busySession = true;
      }
    });
    try {
      final bytes = await fetch();
      final message = await saveBytesWithDialog(bytes, fileName);
      if (mounted && message != null) _snack(message);
    } catch (e) {
      if (mounted) _snack(e is String ? e : e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busyRecord = false;
          _busySession = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
      child: ListView(
        children: [
          const PageHeader(title: S.reportsTitle, subtitle: S.appTagline),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Patient record report ---------------------------------
              Expanded(
                child: _ReportCard(
                  title: S.patientRecordReport,
                  description: S.patientRecordReportDesc,
                  icon: Icons.folder_shared_rounded,
                  busy: _busyRecord,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _patientDropdown(
                        value: _recordPatient,
                        hint: S.selectPatient,
                        onChanged: (p) =>
                            setState(() => _recordPatient = p),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DDColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _busyRecord || _recordPatient == null
                            ? null
                            : () => _download(
                                  () => context.api.patientRecordReport(
                                      context.baseUrl, _recordPatient!.id),
                                  'گزارش-پرونده-${_recordNumber(_recordPatient!)}.pdf',
                                  'record',
                                ),
                        icon: _busyRecord
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded, size: 17),
                        label: const Text(S.downloadReport),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // ---- Session report ----------------------------------------
              Expanded(
                child: _ReportCard(
                  title: S.sessionReport,
                  description: S.sessionReportDesc,
                  icon: Icons.description_rounded,
                  busy: _busySession,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _patientDropdown(
                        value: _sessionPatient,
                        hint: S.selectPatient,
                        onChanged: (p) {
                          setState(() {
                            _sessionPatient = p;
                            _sessions = null;
                            _selectedSession = null;
                          });
                          if (p != null) _loadSessions(p);
                        },
                      ),
                      if (_sessionPatient != null && _sessions != null) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<TreatmentSession>(
                          items: _sessions!
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      '${S.sessionNumber} ${faDigit(s.sessionNumber ?? 0)} — ${faDate(s.treatmentDate)} ${faTime(s.treatmentDate)}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (s) =>
                              setState(() => _selectedSession = s),
                          decoration:
                              InputDecoration(hintText: S.selectSession),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DDColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _busySession || _selectedSession == null
                            ? null
                            : () => _download(
                                  () => context.api.sessionReport(
                                      context.baseUrl, _selectedSession!.id),
                                  'گزارش-جلسه-${faDigit(_selectedSession!.sessionNumber ?? 0)}-${_recordNumber(_sessionPatient!)}.pdf',
                                  'session',
                                ),
                        icon: _busySession
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded, size: 17),
                        label: const Text(S.downloadReport),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _patientDropdown({
    required Patient? value,
    required String hint,
    required ValueChanged<Patient?> onChanged,
  }) {
    if (_patients == null) {
      return const SizedBox(
        height: 46,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return DropdownButtonFormField<Patient>(
      initialValue: value,
      items: _patients!
          .map((p) => DropdownMenuItem(
                value: p,
                child: Text('${p.displayName} — ${faDigits(p.mobileNumber ?? '')}',
                    overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(hintText: hint),
    );
  }
}

/// One report card: icon, title, description, and the selection +
/// download area.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.busy,
    required this.child,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool busy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: DDColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: DDColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
                fontSize: 12, color: DDColors.textMuted, height: 1.6),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
