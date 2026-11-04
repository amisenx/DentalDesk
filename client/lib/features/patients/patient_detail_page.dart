import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_widgets.dart';
import '../../core/widgets/session_status_chip.dart';
import 'patient_form_page.dart';
import 'session_form_dialog.dart';
import 'session_teeth_page.dart';

/// Patient profile: identity card, financial summary, medical/dental
/// flags, and the treatment sessions — the primary visit record,
/// each carrying its treated teeth and images.
class PatientDetailPage extends StatefulWidget {
  const PatientDetailPage({super.key, required this.patientId});

  final int patientId;

  @override
  State<PatientDetailPage> createState() => _PatientDetailPageState();
}

class _PatientDetailPageState extends State<PatientDetailPage> {
  Future<Patient>? _future;

  void _reload() {
    setState(() {
      _future = context.api.getPatient(context.baseUrl, widget.patientId);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.api.getPatient(context.baseUrl, widget.patientId);
  }

  Future<void> _confirmDelete(Patient patient) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(S.deletePatient),
        content: const Text(S.deletePatientWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DDColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(S.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.api;
    final baseUrl = context.baseUrl;
    try {
      await api.deletePatient(baseUrl, patient.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(S.patientDeleted)));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DDColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title:
            const Text(S.patientInfo, style: TextStyle(fontSize: 16)),
        leading: BackButton(color: DDColors.text),
      ),
      body: FutureBuilder<Patient>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2.4),
            );
          }
          if (snapshot.hasError) {
            return DDEmptyState(
              icon: Icons.cloud_off_rounded,
              message: snapshot.error.toString(),
              actionLabel: S.retry,
              onAction: _reload,
            );
          }
          final patient = snapshot.data!;
          final record = patient.dentalRecord;
          return ListView(
            padding: const EdgeInsets.fromLTRB(26, 4, 26, 40),
            children: [
              // Identity hero card
              DDCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        AvatarBubble(
                          name: patient.displayName,
                          size: 64,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patient.displayName,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (patient.gender != null)
                                    DDChip(
                                      label: patient.gender == Gender.female
                                          ? S.female
                                          : S.male,
                                      backgroundColor: DDColors.surfaceLavender,
                                      foregroundColor: DDColors.primary,
                                      icon: patient.gender == Gender.female
                                          ? Icons.girl_rounded
                                          : Icons.boy_rounded,
                                    ),
                                  if (patient.isMarried != null)
                                    DDChip(
                                      label: patient.isMarried!
                                          ? S.married
                                          : S.single,
                                      backgroundColor: DDColors.sky,
                                      foregroundColor: DDColors.text,
                                    ),
                                  if (record?.recordNumber != null)
                                    DDChip(
                                      // Record numbers are stored and
                                      // shown in English digits.
                                      label:
                                          '${S.recordNumber}: ${record!.recordNumber!}',
                                      backgroundColor: DDColors.primarySoft,
                                      foregroundColor: DDColors.primary,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Row of quick actions
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            switch (v) {
                              case 'edit':
                                final done = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PatientFormPage(
                                      existing: patient,
                                    ),
                                  ),
                                );
                                if (done == null) _reload();
                              case 'delete':
                                _confirmDelete(patient);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text(S.editPatient),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              height: 40,
                              child: Text(
                                S.deletePatient,
                                style: TextStyle(color: DDColors.error),
                              ),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: DDColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: DDColors.border),
                            ),
                            child: const Icon(Icons.more_vert_rounded,
                                size: 19),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: DDColors.border),
                    const SizedBox(height: 16),
                    // Contact grid
                    Row(
                      children: [
                        Expanded(
                          child: _InfoCell(
                            icon: Icons.phone_iphone_rounded,
                            label: S.mobile,
                            value: faDigits(patient.mobileNumber ?? S.none),
                          ),
                        ),
                        Expanded(
                          child: _InfoCell(
                            icon: Icons.badge_rounded,
                            label: S.nationalCode,
                            value:
                                faDigits(patient.nationalCode ?? S.none),
                          ),
                        ),
                        Expanded(
                          child: _InfoCell(
                            icon: Icons.work_rounded,
                            label: S.occupation,
                            value: patient.occupation ?? S.none,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Financial summary
              Row(
                children: [
                  Expanded(
                    child: _MoneyCard(
                      label: S.totalCost,
                      amount: record?.totalCost,
                      color: DDColors.surfaceLavender,
                      textColor: DDColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _MoneyCard(
                      label: S.totalPaid,
                      amount: record?.totalPaid,
                      color: DDColors.mint,
                      textColor: DDColors.success,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _MoneyCard(
                      label: S.totalDebtOf,
                      amount: record?.totalDebt,
                      color: (record?.totalDebt ?? 0) > 0
                          ? DDColors.pink
                          : DDColors.mint,
                      textColor: (record?.totalDebt ?? 0) > 0
                          ? DDColors.error
                          : DDColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Medical + dental flags summary
              if (record != null)
                DDCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FlagSectionTitle(S.medicalHistory),
                      const SizedBox(height: 10),
                      _flagWrap(
                        record.medicalFlags.map((f) {
                          final label = _medicalLabel(f.$1);
                          final active = f.$2 ?? false;
                          final desc = f.$3;
                          return DDChip(
                            label: desc != null && desc.isNotEmpty
                                ? '$label: $desc'
                                : label,
                            backgroundColor: active
                                ? DDColors.peach
                                : DDColors.surface,
                            foregroundColor: active
                                ? DDColors.warning
                                : DDColors.textMuted,
                            icon: active
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline_rounded,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const _FlagSectionTitle(S.dentalHistory),
                      const SizedBox(height: 10),
                      _flagWrap(
                        record.dentalFlags.map((f) {
                          final label = _dentalLabel(f.$1);
                          final active = f.$2 ?? false;
                          return DDChip(
                            label: label,
                            backgroundColor: active
                                ? DDColors.primarySoft
                                : DDColors.surface,
                            foregroundColor: active
                                ? DDColors.primary
                                : DDColors.textMuted,
                            icon: active
                                ? Icons.check_rounded
                                : Icons.check_circle_outline_rounded,
                          );
                        }).toList(),
                      ),
                      if ((record.chiefComplaint ?? '').isNotEmpty ||
                          (record.currentMedication ?? '').isNotEmpty) ...[
                        const SizedBox(height: 16),
                        if ((record.chiefComplaint ?? '').isNotEmpty)
                          _noteRow(S.chiefComplaint, record.chiefComplaint!),
                        if ((record.currentMedication ?? '').isNotEmpty)
                          _noteRow(S.currentMedication, record.currentMedication!),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              // Treatment sessions — the primary visit record.
              DDCard(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
                child: SizedBox(
                  height: 440,
                  child: SessionsSection(
                    patient: patient,
                    onChanged: _reload,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _flagWrap(List<Widget> chips) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: chips,
      );

  Widget _noteRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
            Expanded(
              child: Text(
                value,
                style:
                    const TextStyle(fontSize: 12.5, color: DDColors.textMuted),
              ),
            ),
          ],
        ),
      );

  static String _medicalLabel(String key) => switch (key) {
        'hasDrugAllergy' => S.drugAllergy,
        'hasFoodAllergy' => S.foodAllergy,
        'heartDisease' => S.heartDisease,
        'highBloodPressure' => S.highBloodPressure,
        'diabetes' => S.diabetes,
        'hepatitis' => S.hepatitis,
        'hiv' => S.hiv,
        'thyroidDisease' => S.thyroidDisease,
        'bleedingDisorder' => S.bleedingDisorder,
        'kidneyDisease' => S.kidneyDisease,
        'pregnancy' => S.pregnancy,
        'smoker' => S.smoker,
        'previousSurgery' => S.previousSurgery,
        _ => key,
      };

  static String _dentalLabel(String key) => switch (key) {
        'orthodonticHistory' => S.orthodontic,
        'implantHistory' => S.implant,
        'prosthesisHistory' => S.prosthesis,
        'scalingHistory' => S.scaling,
        'rootCanalHistory' => S.rootCanal,
        'gumSurgeryHistory' => S.gumSurgery,
        'jawJointProblem' => S.jawJointProblem,
        'teethGrinding' => S.teethGrinding,
        _ => key,
      };
}

class _FlagSectionTitle extends StatelessWidget {
  const _FlagSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    );
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: DDColors.textMuted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: DDColors.textMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.textColor,
  });

  final String label;
  final num? amount;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: DDColors.textMuted),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              faMoney(amount),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sessions list for one patient, with add/edit/delete and the
/// per-session teeth & images entry point.
class SessionsSection extends StatefulWidget {
  const SessionsSection({super.key, required this.patient, this.onChanged});

  final Patient patient;
  final VoidCallback? onChanged;

  @override
  State<SessionsSection> createState() => _SessionsSectionState();
}

class _SessionsSectionState extends State<SessionsSection> {
  Future<List<TreatmentSession>>? _future;

  void _reload() {
    setState(() {
      _future =
          context.api.patientSessions(context.baseUrl, widget.patient.id);
    });
    widget.onChanged?.call();
  }

  /// Quick status change straight from a session card — same
  /// interaction as the sessions page. Everything already recorded
  /// on the session stays untouched.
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??=
        context.api.patientSessions(context.baseUrl, widget.patient.id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                S.sessionsTitle,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700),
              ),
              ElevatedButton.icon(
                style: DDButtons.soft().copyWith(
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  ),
                ),
                onPressed: () async {
                  await showSessionFormDialog(context, widget.patient);
                  if (!mounted) return;
                  _reload();
                },
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(S.addSession),
              ),
            ],
          ),
        ),
        Expanded(
          child: ApiBody(
            future: _future!,
            onRetry: _reload,
            isEmpty: (list) => list.isEmpty,
            emptyIcon: Icons.medical_information_rounded,
            emptyMessage: S.noSessions,
            builder: (context, sessions) {
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                itemCount: sessions.length,
                itemBuilder: (context, i) {
                  final s = sessions[i];
                  final teethCount = s.teeth.length;
                  final imageCount =
                      s.teeth.fold<int>(0, (sum, t) => sum + t.imageCount);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DDCard(
                      radius: 10,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              DDChip(
                                label: '${S.sessionNumber} ${faDigit(s.sessionNumber ?? i + 1)}',
                                backgroundColor: DDColors.primarySoft,
                                foregroundColor: DDColors.primary,
                              ),
                              const SizedBox(width: 6),
                              SessionStatusPicker(
                                status: s.status,
                                onChanged: (status) =>
                                    _changeStatus(s, status),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                faDate(s.treatmentDate),
                                style: const TextStyle(
                                    fontSize: 12, color: DDColors.textMuted),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                faTime(s.treatmentDate),
                                style: const TextStyle(
                                    fontSize: 12, color: DDColors.textMuted),
                              ),
                              const Spacer(),
                              _IconAction(
                                icon: Icons.edit_rounded,
                                tooltip: S.visitAndTreatment,
                                onTap: () async {
                                  await showSessionFormDialog(
                                    context,
                                    widget.patient,
                                    existing: s,
                                  );
                                  if (!mounted) return;
                                  _reload();
                                },
                              ),
                              const SizedBox(width: 4),
                              _IconAction(
                                icon: Icons.delete_rounded,
                                color: DDColors.error,
                                onTap: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text(S.deleteSession),
                                      content:
                                          const Text(S.deleteConfirm),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text(S.cancel),
                                        ),
                                        ElevatedButton(
                                          style: DDButtons.danger(),
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text(S.delete),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok != true || !context.mounted) return;
                                  final api = context.api;
                                  final baseUrl = context.baseUrl;
                                  try {
                                    await api.deleteSession(baseUrl, s.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(const SnackBar(
                                            content: Text(S.sessionDeleted)));
                                    }
                                    _reload();
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(SnackBar(
                                            content: Text(e.toString())));
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                          if ((s.treatmentDescription ?? '').isNotEmpty ||
                              (s.chiefComplaint ?? '').isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.treatmentDescription ??
                                  s.chiefComplaint ??
                                  '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5, color: DDColors.text),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _MiniStat(
                                label: S.sessionCost,
                                value: faNumber(s.sessionCost),
                                color: DDColors.text,
                              ),
                              const SizedBox(width: 12),
                              _MiniStat(
                                label: S.paidAmount,
                                value: faNumber(s.paidAmount),
                                color: DDColors.success,
                              ),
                              const SizedBox(width: 12),
                              _MiniStat(
                                label: S.remainingAmount,
                                value: faNumber(s.remainingAmount),
                                color: (s.remainingAmount ?? 0) > 0
                                    ? DDColors.error
                                    : DDColors.success,
                              ),
                              const Spacer(),
                              // Teeth & images entry point
                              _TeethButton(
                                teethCount: teethCount,
                                imageCount: imageCount,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SessionTeethPage(
                                        patient: widget.patient,
                                        session: s,
                                      ),
                                    ),
                                  );
                                  if (mounted) _reload();
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// «دندان‌ها و تصاویر» — opens the per-session tooth management page.
class _TeethButton extends StatefulWidget {
  const _TeethButton({
    required this.teethCount,
    required this.imageCount,
    required this.onTap,
  });

  final int teethCount;
  final int imageCount;
  final VoidCallback onTap;

  @override
  State<_TeethButton> createState() => _TeethButtonState();
}

class _TeethButtonState extends State<_TeethButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered
                ? DDColors.primary
                : DDColors.primarySoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_moderator_outlined,
                size: 15,
                color: _hovered ? Colors.white : DDColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '${S.teethAndImages}'
                '${widget.teethCount > 0 ? ' (${faDigit(widget.teethCount)} ${S.teethCount}${widget.imageCount > 0 ? '، ${faDigit(widget.imageCount)} تصویر' : ''})' : ''}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _hovered ? Colors.white : DDColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.onTap,
    this.color,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = Material(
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
    );
    return tooltip == null
        ? child
        : Tooltip(message: tooltip!, child: child);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: DDColors.textMuted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
