import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/jalali.dart';
import '../../core/widgets/dd_widgets.dart';
import '../../core/widgets/jalali_date_picker.dart';
import '../../core/widgets/session_status_chip.dart';
import '../patients/patient_detail_page.dart';
import '../patients/session_form_dialog.dart';

/// Cross-patient session management: search by date window, record
/// number, patient name and status; reserve new sessions; record
/// visits (status, cost, treatment details); delete sessions.
class SessionsPage extends StatefulWidget {
  const SessionsPage({super.key});

  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  final _recordNumberController = TextEditingController();
  final _patientNameController = TextEditingController();

  DateTime? _from;
  DateTime? _to;
  TreatmentSessionStatus? _status;
  late Future<List<TreatmentSession>> _future;

  @override
  void initState() {
    super.initState();
    _future = _search();
  }

  @override
  void dispose() {
    _recordNumberController.dispose();
    _patientNameController.dispose();
    super.dispose();
  }

  Future<List<TreatmentSession>> _search() {
    return context.api.searchSessions(
      context.baseUrl,
      from: _from,
      to: _to,
      recordNumber: _recordNumberController.text,
      patientName: _patientNameController.text,
      status: _status,
    );
  }

  void _reload() {
    setState(() {
      _future = _search();
    });
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showJalaliDatePicker(
      context,
      initialDate: jalaliNow(),
    );
    if (picked != null) {
      setState(() {
        final g = picked.toGregorian();
        if (isFrom) {
          _from = DateTime(g.year, g.month, g.day);
        } else {
          _to = DateTime(g.year, g.month, g.day);
        }
      });
      _reload();
    }
  }

  /// Reserving from here needs a patient first: a small picker dialog
  /// (searchable list), then the reservation form.
  Future<void> _reserveNewSession() async {
    final patient = await showDialog<Patient>(
      context: context,
      builder: (_) => const _PatientPickerDialog(),
    );
    if (patient == null || !mounted) return;

    await showSessionFormDialog(context, patient);
    _reload();
  }

  Future<void> _recordVisit(TreatmentSession session) async {
    // The visit form needs the full patient context (mobile, record
    // number, …), which the session row does not carry.
    final patient = await context.api.getPatient(context.baseUrl, session.patientId!);
    if (!mounted) return;
    await showSessionFormDialog(context, patient, existing: session);
    _reload();
  }

  Future<void> _deleteSession(TreatmentSession session) async {
    final api = context.api;
    final baseUrl = context.baseUrl;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DDColors.surface,
        title: const Text(S.deleteSession),
        content: Text(
          '${S.deleteSessionWarning} ${session.patientFullName ?? ''} '
          '(${faDigit(session.sessionNumber ?? 1)})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            style: DDButtons.danger(),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(S.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await api.deleteSession(baseUrl, session.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.sessionDeleted)));
      }
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  /// Quick status change straight from a row's status chip — no
  /// edit dialog needed. Everything already recorded on the session
  /// (cost, payments, description, …) is left untouched.
  Future<void> _changeStatus(
    TreatmentSession session,
    TreatmentSessionStatus status,
  ) async {
    final api = context.api;
    final baseUrl = context.baseUrl;
    try {
      await api.updateSession(
        baseUrl,
        sessionId: session.id,
        status: status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(S.sessionStatusUpdated)),
        );
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.sessionsManagement,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      S.sessionsManagementHint,
                      style: TextStyle(color: DDColors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: DDColors.surface,
                  side: const BorderSide(color: DDColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: DDButtons.soft().copyWith(
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  ),
                ),
                onPressed: _reserveNewSession,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(S.newReservation),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SearchCard(
            recordNumberController: _recordNumberController,
            patientNameController: _patientNameController,
            from: _from,
            to: _to,
            status: _status,
            onFromDate: () => _pickDate(true),
            onToDate: () => _pickDate(false),
            onClearFrom: () {
              setState(() => _from = null);
              _reload();
            },
            onClearTo: () {
              setState(() => _to = null);
              _reload();
            },
            onStatusChanged: (s) {
              setState(() => _status = s);
              _reload();
            },
            onSearch: _reload,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ApiBody(
              future: _future,
              onRetry: _reload,
              isEmpty: (list) => list.isEmpty,
              emptyIcon: Icons.event_busy_rounded,
              emptyMessage: S.noSessionsFound,
              builder: (context, sessions) {
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                  itemCount: sessions.length,
                  itemBuilder: (context, i) {
                    final s = sessions[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _SessionRow(
                        session: s,
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PatientDetailPage(patientId: s.patientId!),
                          ),
                        ),
                        onEdit: () => _recordVisit(s),
                        onDelete: () => _deleteSession(s),
                        onStatusChanged: (status) => _changeStatus(s, status),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The search criteria panel: from/to dates, record number, patient
/// name and status — all optional, applied together.
class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.recordNumberController,
    required this.patientNameController,
    required this.from,
    required this.to,
    required this.status,
    required this.onFromDate,
    required this.onToDate,
    required this.onClearFrom,
    required this.onClearTo,
    required this.onStatusChanged,
    required this.onSearch,
  });

  final TextEditingController recordNumberController;
  final TextEditingController patientNameController;
  final DateTime? from;
  final DateTime? to;
  final TreatmentSessionStatus? status;
  final VoidCallback onFromDate;
  final VoidCallback onToDate;
  final VoidCallback onClearFrom;
  final VoidCallback onClearTo;
  final ValueChanged<TreatmentSessionStatus?> onStatusChanged;
  final VoidCallback onSearch;

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: DDColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: DDColors.primary),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Widget dateField(String label, DateTime? value, VoidCallback onPick,
        VoidCallback onClear) {
      return Expanded(
        child: GestureDetector(
          onTap: onPick,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: DDColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: DDColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 15, color: DDColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value == null ? label : faDate(value),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: value == null ? DDColors.textMuted : DDColors.text,
                    ),
                  ),
                ),
                if (value != null)
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(10),
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: DDColors.textMuted),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return DDCard(
      radius: 10,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          dateField(S.fromDate, from, onFromDate, onClearFrom),
          const SizedBox(width: 10),
          dateField(S.toDate, to, onToDate, onClearTo),
          const SizedBox(width: 10),
          SizedBox(
            width: 150,
            height: 40,
            child: TextField(
              controller: recordNumberController,
              onSubmitted: (_) => onSearch(),
              decoration: _dec(S.recordNumber),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 170,
            height: 40,
            child: TextField(
              controller: patientNameController,
              onSubmitted: (_) => onSearch(),
              decoration: _dec(S.patientName),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 150,
            height: 40,
            child: DropdownButtonFormField<TreatmentSessionStatus?>(
              initialValue: status,
              isExpanded: true,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text(S.allStatuses),
                ),
                for (final s in TreatmentSessionStatus.values)
                  DropdownMenuItem(
                    value: s,
                    child: Text(s.faLabel),
                  ),
              ],
              onChanged: onStatusChanged,
              decoration: _dec(S.sessionStatus),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            style: DDButtons.primary().copyWith(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded, size: 17),
            label: const Text(S.search),
          ),
        ],
      ),
    );
  }
}

/// One result row: patient, session number, date/time, status and the
/// money summary, with quick status change, edit / delete actions.
class _SessionRow extends StatefulWidget {
  const _SessionRow({
    required this.session,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final TreatmentSession session;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<TreatmentSessionStatus> onStatusChanged;

  @override
  State<_SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<_SessionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final remaining = (s.remainingAmount ?? 0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onOpen,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered
                ? DDColors.primarySoft.withValues(alpha: 0.4)
                : DDColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DDColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.patientFullName ?? S.none,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  DDChip(
                    label: '${S.recordNumber}: ${s.recordNumber ?? S.none}',
                    backgroundColor: DDColors.surfaceLavender,
                    foregroundColor: DDColors.primary,
                  ),
                  const SizedBox(width: 6),
                  DDChip(
                    label: '${S.sessionNumber} ${faDigit(s.sessionNumber ?? 1)}',
                    backgroundColor: DDColors.primarySoft,
                    foregroundColor: DDColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.event_rounded,
                      size: 14, color: DDColors.textMuted),
                  const SizedBox(width: 5),
                  Text(
                    '${faDate(s.treatmentDate)}  ${faTime(s.treatmentDate)}',
                    style: const TextStyle(
                        fontSize: 12.5, color: DDColors.textMuted),
                  ),
                  const SizedBox(width: 8),
                  SessionStatusPicker(
                    status: s.status,
                    onChanged: widget.onStatusChanged,
                  ),
                  const Spacer(),
                  Text(
                    '${S.sessionCost}: ${faMoney(s.sessionCost ?? 0)}',
                    style: const TextStyle(
                        fontSize: 12, color: DDColors.textMuted),
                  ),
                  const SizedBox(width: 10),
                  if (remaining > 0)
                    DDChip(
                      label: '${S.remainingAmount} ${faMoney(remaining)}',
                      backgroundColor: DDColors.pink,
                      foregroundColor: DDColors.error,
                    ),
                  const SizedBox(width: 10),
                  _RowAction(
                    icon: Icons.edit_rounded,
                    tooltip: S.visitAndTreatment,
                    onTap: widget.onEdit,
                  ),
                  const SizedBox(width: 4),
                  _RowAction(
                    icon: Icons.delete_rounded,
                    tooltip: S.deleteSession,
                    color: DDColors.error,
                    onTap: widget.onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small icon button used by the session rows.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color == null
            ? DDColors.primarySoft
            : color!.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: color ?? DDColors.primary),
          ),
        ),
      ),
    );
  }
}

/// Patient picker for reserving a session from the management page:
/// a searchable list of the clinic's patients.
class _PatientPickerDialog extends StatefulWidget {
  const _PatientPickerDialog();

  @override
  State<_PatientPickerDialog> createState() => _PatientPickerDialogState();
}

class _PatientPickerDialogState extends State<_PatientPickerDialog> {
  final _searchController = TextEditingController();
  List<Patient> _all = [];
  List<Patient> _filtered = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Timer? _debounce;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final page = await context.api.listPatients(
        context.baseUrl,
        page: 0,
        size: 500,
      );
      _all = page.content;
      _filtered = _all;
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Debounced, server-side search — exactly the same endpoint and
  /// normalization (Persian digits, case-insensitive, record number
  /// included) as the Patients page, so results are consistent.
  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _search);
  }

  Future<void> _search() async {
    final q = _searchController.text.trim();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.api.listPatients(
        context.baseUrl,
        keyword: q.isEmpty ? null : q,
        page: 0,
        size: q.isEmpty ? 500 : 50,
      );
      if (!mounted) return;
      setState(() {
        _filtered = page.content;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DDColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(S.selectPatient),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: S.searchPatientHint,
                prefixIcon: const Icon(Icons.search_rounded,
                    size: 18, color: DDColors.textMuted),
                isDense: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: DDColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: DDColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _filtered.isEmpty
                          ? Center(
                              child: Text(
                                S.noPatients,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: DDColors.textMuted),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _filtered.length,
                              itemBuilder: (context, i) {
                                final p = _filtered[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    p.fullName ?? S.none,
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    '${S.recordNumber}: ${p.dentalRecord?.recordNumber ?? S.none}',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: DDColors.textMuted),
                                  ),
                                  trailing: Text(
                                    faDigits(p.mobileNumber ?? ''),
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: DDColors.textMuted),
                                  ),
                                  onTap: () =>
                                      Navigator.of(context).pop(p),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.cancel),
        ),
      ],
    );
  }
}
