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

/// Opens the session dialog for [patient].
///
/// Without [existing] it is **Part 1 — New Session Reservation**:
/// only date and time are entered, the cost stays untouched until the
/// visit. With [existing] it becomes **Part 2 — Patient Visit and
/// Treatment**: status, cost, payment and the treatment description
/// of the arrived patient are recorded.
Future<void> showSessionFormDialog(
  BuildContext context,
  Patient patient, {
  TreatmentSession? existing,
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SessionFormDialog(patient: patient, existing: existing),
  );
}

class _SessionFormDialog extends StatefulWidget {
  const _SessionFormDialog({required this.patient, this.existing});

  final Patient patient;
  final TreatmentSession? existing;

  @override
  State<_SessionFormDialog> createState() => _SessionFormDialogState();
}

class _SessionFormDialogState extends State<_SessionFormDialog> {
  late final TextEditingController? _complaint;
  late final TextEditingController? _treatment;
  late final TextEditingController? _notes;
  late final TextEditingController? _cost;
  late final TextEditingController? _paid;

  late JalaliDate _date;
  late TimeOfDay _time;
  late TreatmentSessionStatus _status;
  bool _saving = false;

  bool get _isVisit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _complaint =
        e == null ? null : TextEditingController(text: e.chiefComplaint ?? '');
    _treatment = e == null
        ? null
        : TextEditingController(text: e.treatmentDescription ?? '');
    _notes = e == null ? null : TextEditingController(text: e.doctorNotes ?? '');
    _cost = e == null
        ? null
        : TextEditingController(text: e.sessionCost?.toString() ?? '');
    _paid = e == null
        ? null
        : TextEditingController(text: e.paidAmount?.toString() ?? '');
    _date = e?.treatmentDate != null
        ? toJalali(e!.treatmentDate!)
        : jalaliNow();
    _time = e?.treatmentDate != null
        ? TimeOfDay(
            hour: e!.treatmentDate!.hour, minute: e.treatmentDate!.minute)
        : const TimeOfDay(hour: 10, minute: 0);
    _status = e?.status ?? TreatmentSessionStatus.scheduled;
  }

  @override
  void dispose() {
    _complaint?.dispose();
    _treatment?.dispose();
    _notes?.dispose();
    _cost?.dispose();
    _paid?.dispose();
    super.dispose();
  }

  num? _parse(String text) {
    final normalized = text.replaceAll(RegExp(r'[\s٬,]'), '');
    return num.tryParse(normalized);
  }

  Future<void> _save() async {
    final gregorian = _date.toGregorian();
    final treatmentDate = DateTime(gregorian.year, gregorian.month,
        gregorian.day, _time.hour, _time.minute);

    // ---- Reservation rule, enforced identically from the Sessions page
    // and the Patient section: a new session — and any session still
    // SCHEDULED — must have a date AND time strictly in the future.
    // Past dates, past times today and the current moment are rejected.
    // Editing a recorded visit (any other status) may keep the actual,
    // possibly past, visit time.
    final reservationMustBeFuture =
        !_isVisit || _status == TreatmentSessionStatus.scheduled;
    if (reservationMustBeFuture && !treatmentDate.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(S.sessionDatePast)),
      );
      return;
    }

    // ---- Part 2 (visit): the cost is validated and sent.
    num? cost;
    num? paid;
    if (_isVisit) {
      cost = _parse(_cost!.text);
      if (cost == null || cost < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(S.invalidNumber)),
        );
        return;
      }
      paid = _parse(_paid!.text) ?? 0;
    }

    setState(() => _saving = true);
    try {
      final api = context.api;
      final baseUrl = context.baseUrl;
      if (_isVisit) {
        await api.updateSession(
          baseUrl,
          sessionId: widget.existing!.id,
          treatmentDate: treatmentDate,
          status: _status,
          sessionCost: cost,
          paidAmount: paid,
          chiefComplaint: _complaint!.text,
          treatmentDescription: _treatment!.text,
          doctorNotes: _notes!.text,
        );
      } else {
        // ---- Part 1 (reservation): date + time only. No cost is
        // set or sent — the debt stays untouched until the visit.
        await api.createSession(
          baseUrl,
          patientId: widget.patient.id,
          treatmentDate: treatmentDate,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DDColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(_isVisit ? S.visitAndTreatment : S.newReservation),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_isVisit)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    S.reservationHint,
                    style: const TextStyle(
                        fontSize: 12, color: DDColors.textMuted, height: 1.7),
                  ),
                ),
              _Labeled(
                label: S.sessionDate,
                isRequired: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        faDate(treatmentDateOf()),
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month_rounded,
                          size: 17, color: DDColors.primary),
                      label: Text(S.select, style: const TextStyle(fontSize: 12.5)),
                      style: TextButton.styleFrom(
                        foregroundColor: DDColors.primaryDark,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _Labeled(
                label: S.sessionTime,
                isRequired: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        faTime(treatmentDateOf()),
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule_rounded,
                          size: 17, color: DDColors.primary),
                      label: Text(S.select, style: const TextStyle(fontSize: 12.5)),
                      style: TextButton.styleFrom(
                        foregroundColor: DDColors.primaryDark,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isVisit) ...[
                const SizedBox(height: 10),
                _Labeled(
                  label: S.sessionStatus,
                  isRequired: true,
                  child: DropdownButtonFormField<TreatmentSessionStatus>(
                    initialValue: _status,
                    items: [
                      for (final s in TreatmentSessionStatus.values)
                        DropdownMenuItem(
                          value: s,
                          child: Text(s.faLabel),
                        ),
                    ],
                    onChanged: (s) =>
                        setState(() => _status = s ?? _status),
                    decoration: _dec(S.sessionStatus),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Labeled(
                        label: S.sessionCost,
                        child: TextField(
                          controller: _cost,
                          keyboardType: TextInputType.number,
                          decoration: _dec('۰'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Labeled(
                        label: S.paidAmount,
                        child: TextField(
                          controller: _paid,
                          keyboardType: TextInputType.number,
                          decoration: _dec('۰'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _Labeled(
                  label: S.chiefComplaint,
                  child: TextField(
                    controller: _complaint,
                    maxLines: 2,
                    decoration: _dec(S.chiefComplaintHint),
                  ),
                ),
                const SizedBox(height: 10),
                _Labeled(
                  label: S.treatmentDescription,
                  child: TextField(
                    controller: _treatment,
                    maxLines: 3,
                    decoration: _dec(S.treatmentDescriptionHint),
                  ),
                ),
                const SizedBox(height: 10),
                _Labeled(
                  label: S.doctorNotes,
                  child: TextField(
                    controller: _notes,
                    maxLines: 2,
                    decoration: _dec(S.notesHint),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.cancel),
        ),
        ElevatedButton(
          style: DDButtons.primary(),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isVisit ? S.save : S.reserve),
        ),
      ],
    );
  }

  /// Preview date built from the current picker state.
  DateTime treatmentDateOf() {
    final g = _date.toGregorian();
    return DateTime(g.year, g.month, g.day, _time.hour, _time.minute);
  }

  Future<void> _pickDate() async {
    // A new reservation cannot pick a past date: clamp the picker to
    // today onwards. Editing an existing visit keeps the full range.
    final picked = await showJalaliDatePicker(
      context,
      initialDate: _date,
      firstDate: _isVisit ? null : jalaliNow(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showSlotTimePicker(context);
    if (picked != null) setState(() => _time = picked);
  }

  InputDecoration _dec(String hint) => InputDecoration(hintText: hint);
}

class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.label,
    required this.child,
    this.isRequired = false,
  });

  final String label;
  final Widget child;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: isRequired),
        child,
      ],
    );
  }
}
