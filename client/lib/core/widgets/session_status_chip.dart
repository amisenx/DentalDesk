import 'package:flutter/material.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import 'dd_widgets.dart';

/// Colored workflow-state chip of one session — fresh reservations,
/// sessions in progress, completed visits, cancellations and
/// no-shows — used on the dashboard's daily plan, the session cards
/// and the sessions page.
class SessionStatusChip extends StatelessWidget {
  const SessionStatusChip({super.key, this.status});

  final TreatmentSessionStatus? status;

  /// The chip's color pair of a workflow state, so interactive and
  /// read-only variants stay visually identical.
  static (Color, Color) colorsOf(TreatmentSessionStatus? status) =>
      switch (status) {
        TreatmentSessionStatus.inProgress => (
          DDColors.accentSoft,
          DDColors.accentDark
        ),
        TreatmentSessionStatus.completed => (DDColors.mint, DDColors.success),
        TreatmentSessionStatus.cancelled => (DDColors.pink, DDColors.error),
        TreatmentSessionStatus.noShow => (DDColors.peach, DDColors.warning),
        _ => (DDColors.sky, DDColors.primaryDark),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsOf(status);
    return DDChip(
      label: status?.faLabel ?? TreatmentSessionStatus.scheduled.faLabel,
      backgroundColor: bg,
      foregroundColor: fg,
    );
  }
}

/// Icon hinting a workflow state, used in the quick-change menu.
IconData sessionStatusIcon(TreatmentSessionStatus status) =>
    switch (status) {
      TreatmentSessionStatus.scheduled => Icons.event_available_rounded,
      TreatmentSessionStatus.inProgress => Icons.timelapse_rounded,
      TreatmentSessionStatus.completed => Icons.check_circle_rounded,
      TreatmentSessionStatus.cancelled => Icons.cancel_rounded,
      TreatmentSessionStatus.noShow => Icons.person_off_rounded,
    };

/// The session status chip as a compact quick-change control: tapping
/// it opens a small popup menu of the workflow states, so a session's
/// status can be updated right where it is listed — no edit dialog
/// needed. Choosing the already-active state simply closes the menu.
class SessionStatusPicker extends StatelessWidget {
  const SessionStatusPicker({
    super.key,
    required this.status,
    required this.onChanged,
  });

  final TreatmentSessionStatus? status;
  final ValueChanged<TreatmentSessionStatus> onChanged;

  Future<void> _openMenu(BuildContext context) async {
    final button = context.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final picked = await showMenu<TreatmentSessionStatus>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(
            button.size.bottomRight(Offset.zero),
            ancestor: overlay,
          ),
        ),
        Offset.zero & overlay.size,
      ),
      constraints: const BoxConstraints(minWidth: 190),
      items: [
        for (final s in TreatmentSessionStatus.values)
          PopupMenuItem(
            value: s,
            height: 44,
            child: Row(
              children: [
                Icon(
                  sessionStatusIcon(s),
                  size: 17,
                  color: SessionStatusChip.colorsOf(s).$2,
                ),
                const SizedBox(width: 9),
                Text(
                  s.faLabel,
                  style: const TextStyle(fontSize: 12.5),
                ),
                const Spacer(),
                if (s == status)
                  const Icon(Icons.check_rounded,
                      size: 16, color: DDColors.primaryDark),
              ],
            ),
          ),
      ],
    );
    if (picked != null && picked != status) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = SessionStatusChip.colorsOf(status);
    return Tooltip(
      message: S.changeSessionStatus,
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openMenu(context),
          child: Container(
            padding: const EdgeInsetsDirectional.only(
              start: 10,
              end: 6,
              top: 5,
              bottom: 5,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  status?.faLabel ??
                      TreatmentSessionStatus.scheduled.faLabel,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(Icons.arrow_drop_down_rounded, size: 15, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
