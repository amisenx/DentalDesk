import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_line_chart.dart';
import '../../core/widgets/dd_widgets.dart';
import '../../core/widgets/session_status_chip.dart';
import '../patients/patient_detail_page.dart';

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
    return (
      results[0] as DashboardStats,
      results[1] as List<TreatmentSession>,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = _fetch();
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
                      '${S.dashboardTitle}، ${faDateLong(DateTime.now())}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      S.appTagline,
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
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ApiBody(
              future: _future,
              onRetry: _reload,
              builder: (context, data) {
                final stats = data.$1;
                final todaySessions = data.$2;
                return RefreshIndicator(
                  color: DDColors.primary,
                  onRefresh: () async => _reload(),
                  child: ListView(
                    children: [
                      // Today's plan — the day at a glance.
                      _TodaySessionsCard(sessions: todaySessions),
                      const SizedBox(height: 22),
                      LayoutBuilder(builder: (context, constraints) {
                        final cardWidth = 272.0;
                        final columns =
                            (constraints.maxWidth / cardWidth).floor().clamp(2, 4);
                        final spacing = 14.0;
                        final itemWidth =
                            (constraints.maxWidth - spacing * (columns - 1)) /
                                columns;
                        final rows = [
                          (
                            S.totalPatients,
                            faNumber(stats.totalPatients),
                            Icons.person_rounded,
                            DDColors.primarySoft,
                            DDColors.primary
                          ),
                          (
                            S.newThisMonth,
                            faNumber(stats.newPatientsThisMonth),
                            Icons.person_add_alt_rounded,
                            DDColors.peach,
                            DDColors.warning
                          ),
                          (
                            S.monthIncome,
                            faMoney(stats.monthIncome),
                            Icons.payments_rounded,
                            DDColors.mint,
                            DDColors.success
                          ),
                          (
                            S.totalDebt,
                            faMoney(stats.totalDebt),
                            Icons.account_balance_wallet_rounded,
                            DDColors.pink,
                            DDColors.error
                          ),
                        ];
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final row in rows)
                              SizedBox(
                                width: itemWidth,
                                child: StatCard(
                                  label: row.$1,
                                  value: row.$2,
                                  icon: row.$3,
                                  bubbleColor: row.$4,
                                  iconColor: row.$5,
                                ),
                              ),
                          ],
                        );
                      }),
                      const SizedBox(height: 22),
                      // The two monthly charts — Jalali months, oldest
                      // on the right, current month highlighted.
                      LayoutBuilder(builder: (context, constraints) {
                        final sideBySide = constraints.maxWidth > 980;
                        if (sideBySide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _ChartCard(
                                  title: S.newPatientsChart,
                                  chart: DDLineChart(
                                    points: [
                                      for (final m in stats.monthlyNewPatients)
                                        DDLineChartPoint(
                                          jalaliYear: m.jalaliYear,
                                          jalaliMonth: m.jalaliMonth,
                                          value: m.count ?? 0,
                                        ),
                                    ],
                                    unit: S.patientsUnit,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ChartCard(
                                  title: S.incomeChart,
                                  chart: DDLineChart(
                                    points: [
                                      for (final m in stats.monthlyIncome)
                                        DDLineChartPoint(
                                          jalaliYear: m.jalaliYear,
                                          jalaliMonth: m.jalaliMonth,
                                          value: m.amount ?? 0,
                                        ),
                                    ],
                                    unit: 'تومان',
                                    money: true,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ChartCard(
                              title: S.newPatientsChart,
                              chart: DDLineChart(
                                points: [
                                  for (final m in stats.monthlyNewPatients)
                                    DDLineChartPoint(
                                      jalaliYear: m.jalaliYear,
                                      jalaliMonth: m.jalaliMonth,
                                      value: m.count ?? 0,
                                    ),
                                ],
                                unit: S.patientsUnit,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _ChartCard(
                              title: S.incomeChart,
                              chart: DDLineChart(
                                points: [
                                  for (final m in stats.monthlyIncome)
                                    DDLineChartPoint(
                                      jalaliYear: m.jalaliYear,
                                      jalaliMonth: m.jalaliMonth,
                                      value: m.amount ?? 0,
                                    ),
                                ],
                                unit: 'تومان',
                                money: true,
                              ),
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 14),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The day at a glance: every session reserved for today, ordered by
/// time. Each row opens the patient's file.
class _TodaySessionsCard extends StatelessWidget {
  const _TodaySessionsCard({required this.sessions});

  final List<TreatmentSession> sessions;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      radius: 10,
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
                foregroundColor: DDColors.primary,
              ),
              const Spacer(),
              const Text(
                S.todaySessionsHint,
                style: TextStyle(fontSize: 11.5, color: DDColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                S.noSessionsToday,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: DDColors.textMuted,
                ),
              ),
            )
          else
            Column(
              children: [
                for (final s in sessions)
                  _TodaySessionRow(
                    session: s,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            PatientDetailPage(patientId: s.patientId!),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One session of today: time, patient, record number and status.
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
    final s = widget.session;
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
                ? DDColors.primarySoft.withValues(alpha: 0.4)
                : DDColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DDColors.border),
          ),
          child: Row(
            children: [
              Text(
                faTime(s.treatmentDate),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: DDColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  s.patientFullName ?? S.none,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${S.sessionNumber} ${faDigit(s.sessionNumber ?? 1)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: DDColors.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              SessionStatusChip(status: s.status),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dashboard chart on a white card with a quiet title row.
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.chart});

  final String title;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      radius: 10,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          chart,
        ],
      ),
    );
  }
}
