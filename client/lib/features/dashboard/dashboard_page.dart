import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/navigation.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_line_chart.dart';
import '../../core/widgets/dd_widgets.dart';
import '../../core/widgets/session_status_chip.dart';
import '../patients/patient_detail_page.dart';
import '../patients/patient_form_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<(DashboardStats, List<TreatmentSession>)> _future;

  void _reload() {
    setState(() {
      _future = _fetch();
    });
  }

  Future<(DashboardStats, List<TreatmentSession>)> _fetch() async {
    final results = await Future.wait([
      context.api.dashboard(context.baseUrl),
      context.api.daySessions(context.baseUrl, DateTime.now()),
    ]);
    return (results[0] as DashboardStats, results[1] as List<TreatmentSession>);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = _fetch();
  }

  void _go(int index) => ShellScope.maybeOf(context)?.goTo(index);

  Future<void> _register() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PatientFormPage()));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DDToolbar(
          title: S.dashboardTitle,
          actions: [
            DDIconButton(
              icon: Icons.refresh_rounded,
              tooltip: S.refresh,
              onPressed: _reload,
            ),
            ElevatedButton.icon(
              style: DDButtons.primary(height: 34),
              onPressed: _register,
              icon: const Icon(Icons.person_add_alt_rounded, size: 16),
              label: const Text(S.quickRegister),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: DDInsets.page,
            child: ApiBody(
              future: _future,
              onRetry: _reload,
              builder: (context, data) {
                final stats = data.$1;
                final today = data.$2;
                return RefreshIndicator(
                  color: DDColors.primary,
                  onRefresh: () async => _reload(),
                  child: ListView(
                    children: [
                      _MetricRow(stats: stats, onGo: _go),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final todayCard = _TodaySessionsCard(
                            sessions: today,
                            onOpenAll: () => _go(ShellDestinations.sessions),
                          );
                          final side = _SideColumn(
                            stats: stats,
                            sessions: today,
                            onGo: _go,
                            onRegister: _register,
                          );
                          if (constraints.maxWidth > 980) {
                            return IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(flex: 3, child: todayCard),
                                  const SizedBox(width: 16),
                                  Expanded(flex: 2, child: side),
                                ],
                              ),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              todayCard,
                              const SizedBox(height: 16),
                              side,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _Charts(stats: stats),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Change {
  const _Change(this.label, this.color);

  final String label;
  final Color color;
}

_Change? _seriesChange(
  List<MonthlyStat> series,
  num Function(MonthlyStat) pick, {
  bool money = false,
  bool higherIsBetter = true,
}) {
  if (series.length < 2) return null;
  final current = pick(series.last);
  final previous = pick(series[series.length - 2]);
  return _Change(
    monthChangeLabel(current: current, previous: previous, money: money),
    monthChangeColor(
      current: current,
      previous: previous,
      higherIsBetter: higherIsBetter,
    ),
  );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.stats, required this.onGo});

  final DashboardStats stats;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final patients = _seriesChange(
      stats.monthlyNewPatients,
      (m) => m.count ?? 0,
    );
    final income = _seriesChange(
      stats.monthlyIncome,
      (m) => m.amount ?? 0,
      money: true,
    );
    final debtDetail = stats.totalDebt > 0
        ? S.debtNeedsFollowUp
        : S.booksBalanced;
    final debtColor = stats.totalDebt > 0 ? DDColors.error : DDColors.success;
    return DDMetricGrid(
      children: [
        StatCard(
          label: S.totalPatients,
          value: faNumber(stats.totalPatients),
          icon: Icons.person_rounded,
          bubbleColor: DDColors.primarySoft,
          iconColor: DDColors.primary,
          onTap: () => onGo(ShellDestinations.patients),
        ),
        StatCard(
          label: S.newThisMonth,
          value: faNumber(stats.newPatientsThisMonth),
          icon: Icons.person_add_alt_rounded,
          bubbleColor: DDColors.peach,
          iconColor: DDColors.warning,
          detail: patients?.label,
          detailColor: patients?.color,
          onTap: () => onGo(ShellDestinations.patients),
        ),
        StatCard(
          label: S.monthIncome,
          value: faMoney(stats.monthIncome),
          icon: Icons.payments_rounded,
          bubbleColor: DDColors.mint,
          iconColor: DDColors.success,
          detail: income?.label,
          detailColor: income?.color,
          onTap: () => onGo(ShellDestinations.finance),
        ),
        StatCard(
          label: S.totalDebt,
          value: faMoney(stats.totalDebt),
          icon: Icons.account_balance_wallet_rounded,
          bubbleColor: DDColors.pink,
          iconColor: DDColors.error,
          detail: debtDetail,
          detailColor: debtColor,
          onTap: () => onGo(ShellDestinations.finance),
        ),
      ],
    );
  }
}

class _SideColumn extends StatelessWidget {
  const _SideColumn({
    required this.stats,
    required this.sessions,
    required this.onGo,
    required this.onRegister,
  });

  final DashboardStats stats;
  final List<TreatmentSession> sessions;
  final ValueChanged<int> onGo;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AlertsCard(stats: stats, sessions: sessions, onGo: onGo),
        const SizedBox(height: 16),
        _QuickActions(onGo: onGo, onRegister: onRegister),
      ],
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({
    required this.stats,
    required this.sessions,
    required this.onGo,
  });

  final DashboardStats stats;
  final List<TreatmentSession> sessions;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final missed = sessions
        .where(
          (s) =>
              s.status == TreatmentSessionStatus.noShow ||
              s.status == TreatmentSessionStatus.cancelled,
        )
        .length;
    return DDCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            S.alertsTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (stats.totalDebt > 0)
            _Notice(
              icon: Icons.account_balance_wallet_rounded,
              background: DDColors.pink,
              foreground: DDColors.error,
              title: S.totalDebt,
              message: faMoney(stats.totalDebt),
              action: S.quickOpenFinance,
              onTap: () => onGo(ShellDestinations.finance),
            )
          else
            const _Notice(
              icon: Icons.check_circle_rounded,
              background: DDColors.mint,
              foreground: DDColors.success,
              title: S.totalDebt,
              message: S.booksBalanced,
            ),
          if (missed > 0) ...[
            const SizedBox(height: 8),
            _Notice(
              icon: Icons.event_busy_rounded,
              background: DDColors.peach,
              foreground: DDColors.warning,
              title: S.todaySessions,
              message: '${faDigit(missed)} ${S.missedToday}',
              action: S.openSessions,
              onTap: () => onGo(ShellDestinations.sessions),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.title,
    required this.message,
    this.action,
    this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: 12,
                        color: DDColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (action != null)
                Text(
                  action!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onGo, required this.onRegister});

  final ValueChanged<int> onGo;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            S.quickActions,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _Link(
            icon: Icons.person_add_alt_rounded,
            label: S.quickRegister,
            onTap: onRegister,
          ),
          _Link(
            icon: Icons.people_alt_rounded,
            label: S.quickOpenPatients,
            onTap: () => onGo(ShellDestinations.patients),
          ),
          _Link(
            icon: Icons.event_note_rounded,
            label: S.quickOpenSessions,
            onTap: () => onGo(ShellDestinations.sessions),
          ),
          _Link(
            icon: Icons.picture_as_pdf_rounded,
            label: S.quickReports,
            onTap: () => onGo(ShellDestinations.reports),
          ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: DDColors.surfaceLavender.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                Icon(icon, size: 16, color: DDColors.primaryDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: DDColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodaySessionsCard extends StatelessWidget {
  const _TodaySessionsCard({required this.sessions, required this.onOpenAll});

  final List<TreatmentSession> sessions;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                S.todaySessions,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              DDChip(
                label: faDigit(sessions.length),
                backgroundColor: DDColors.primarySoft,
                foregroundColor: DDColors.primaryDark,
              ),
              const Spacer(),
              TextButton(
                onPressed: onOpenAll,
                child: const Text(S.openSessions),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (sessions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    size: 18,
                    color: DDColors.textMuted,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.noSessionsToday,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DDColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final session in sessions)
                  _TodaySessionRow(
                    session: session,
                    onTap: () {
                      final id = session.patientId;
                      if (id == null) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PatientDetailPage(patientId: id),
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TodaySessionRow extends StatefulWidget {
  const _TodaySessionRow({required this.session, required this.onTap});

  final TreatmentSession session;
  final VoidCallback onTap;

  @override
  State<_TodaySessionRow> createState() => _TodaySessionRowState();
}

class _TodaySessionRowState extends State<_TodaySessionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? DDColors.primarySoft.withValues(alpha: 0.45)
                : DDColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DDColors.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  faTime(session.treatmentDate),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: DDColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.patientFullName ?? S.none,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (session.recordNumber != null)
                      Text(
                        '${S.recordNumber}: ${session.recordNumber}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: DDColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '${S.sessionNumber} ${faDigit(session.sessionNumber ?? 1)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: DDColors.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              SessionStatusChip(status: session.status),
            ],
          ),
        ),
      ),
    );
  }
}

class _Charts extends StatelessWidget {
  const _Charts({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final patients = DDChartFrame(
      title: S.newPatientsChart,
      hint: S.newPatientsChartHint,
      chart: DDLineChart(
        points: [
          for (final month in stats.monthlyNewPatients)
            DDLineChartPoint(
              jalaliYear: month.jalaliYear,
              jalaliMonth: month.jalaliMonth,
              value: month.count ?? 0,
            ),
        ],
        unit: S.patientsUnit,
        variant: DDChartVariant.column,
        color: DDColors.accent,
        seriesLabel: S.patientsSeries,
      ),
    );
    final income = DDChartFrame(
      title: S.incomeChart,
      hint: S.incomeChartHint,
      chart: DDLineChart(
        points: [
          for (final month in stats.monthlyIncome)
            DDLineChartPoint(
              jalaliYear: month.jalaliYear,
              jalaliMonth: month.jalaliMonth,
              value: month.amount ?? 0,
            ),
        ],
        unit: 'تومان',
        money: true,
        color: DDColors.primary,
        seriesLabel: S.incomeSeries,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 980) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: patients),
              const SizedBox(width: 16),
              Expanded(child: income),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [patients, const SizedBox(height: 16), income],
        );
      },
    );
  }
}
