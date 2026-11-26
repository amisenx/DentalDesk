import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/navigation.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_line_chart.dart';
import '../../core/widgets/dd_widgets.dart';
import '../patients/patient_detail_page.dart';

/// Financial management for the dentist: the money at a glance — this
/// month's income, the outstanding debt, and the full debtor list —
/// plus the twelve-month income chart. Read-only; every number comes
/// from the same dashboard/debtors endpoints the rest of the app uses.
class FinancePage extends StatefulWidget {
  const FinancePage({super.key});

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  late Future<(DashboardStats, DebtorList)> _future;

  void _reload() {
    setState(() => _future = _fetch());
  }

  Future<(DashboardStats, DebtorList)> _fetch() async {
    final results = await Future.wait([
      context.api.dashboard(context.baseUrl),
      context.api.debtors(context.baseUrl),
    ]);
    return (results[0] as DashboardStats, results[1] as DebtorList);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final go = ShellScope.maybeOf(context)?.goTo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DDToolbar(
          title: S.financeTitle,
          subtitle: S.financeSubtitle,
          actions: [
            DDIconButton(
              icon: Icons.refresh_rounded,
              tooltip: S.refresh,
              onPressed: _reload,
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
                final debtors = data.$2;
                final income = stats.monthlyIncome.length < 2
                    ? null
                    : monthChangeLabel(
                        current: stats.monthlyIncome.last.amount ?? 0,
                        previous:
                            stats
                                .monthlyIncome[stats.monthlyIncome.length - 2]
                                .amount ??
                            0,
                        money: true,
                      );
                final incomeColor = stats.monthlyIncome.length < 2
                    ? null
                    : monthChangeColor(
                        current: stats.monthlyIncome.last.amount ?? 0,
                        previous:
                            stats
                                .monthlyIncome[stats.monthlyIncome.length - 2]
                                .amount ??
                            0,
                      );
                return RefreshIndicator(
                  color: DDColors.primary,
                  onRefresh: () async => _reload(),
                  child: ListView(
                    children: [
                      DDMetricGrid(
                        children: [
                          StatCard(
                            label: S.monthIncome,
                            value: faMoney(stats.monthIncome),
                            icon: Icons.payments_rounded,
                            bubbleColor: DDColors.mint,
                            iconColor: DDColors.success,
                            detail: income,
                            detailColor: incomeColor,
                          ),
                          StatCard(
                            label: S.totalDebt,
                            value: faMoney(stats.totalDebt),
                            icon: Icons.account_balance_wallet_rounded,
                            bubbleColor: DDColors.pink,
                            iconColor: DDColors.error,
                            detail: stats.totalDebt > 0
                                ? S.debtNeedsFollowUp
                                : S.booksBalanced,
                            detailColor: stats.totalDebt > 0
                                ? DDColors.error
                                : DDColors.success,
                          ),
                          StatCard(
                            label: S.totalPatients,
                            value: faNumber(stats.totalPatients),
                            icon: Icons.person_rounded,
                            bubbleColor: DDColors.primarySoft,
                            iconColor: DDColors.primary,
                            onTap: go == null
                                ? null
                                : () => go(ShellDestinations.patients),
                          ),
                          StatCard(
                            label: S.newThisMonth,
                            value: faNumber(stats.newPatientsThisMonth),
                            icon: Icons.person_add_alt_rounded,
                            bubbleColor: DDColors.peach,
                            iconColor: DDColors.warning,
                            onTap: go == null
                                ? null
                                : () => go(ShellDestinations.patients),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      DDChartFrame(
                        title: S.monthIncomeChart,
                        hint: S.incomeChartHint,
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
                          color: DDColors.primary,
                          seriesLabel: S.incomeSeries,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DebtorsCard(debtors: debtors),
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

/// The debtor list: every patient with an outstanding balance, highest
/// debt first, each row opening the patient's file.
class _DebtorsCard extends StatelessWidget {
  const _DebtorsCard({required this.debtors});

  final DebtorList debtors;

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
                S.debtorsTitle,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              DDChip(
                label: faDigit(debtors.entries.length),
                backgroundColor: DDColors.primarySoft,
                foregroundColor: DDColors.primary,
              ),
              const Spacer(),
              if (debtors.entries.isNotEmpty)
                DDChip(
                  label: '${S.totalDebtOf}: ${faMoney(debtors.grandTotalDebt)}',
                  backgroundColor: DDColors.pink,
                  foregroundColor: DDColors.error,
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (debtors.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                S.noDebtors,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: DDColors.textMuted,
                ),
              ),
            )
          else
            Column(
              children: [
                for (final e in debtors.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _DebtorRow(entry: e),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One debtor row: avatar, name + record number, cost/paid/debt figures.
class _DebtorRow extends StatefulWidget {
  const _DebtorRow({required this.entry});

  final DebtorEntry entry;

  @override
  State<_DebtorRow> createState() => _DebtorRowState();
}

class _DebtorRowState extends State<_DebtorRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return MouseRegion(
      cursor: e.patientId == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: e.patientId == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PatientDetailPage(patientId: e.patientId!),
                ),
              ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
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
              AvatarBubble(name: e.patientFullName ?? S.none),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.patientFullName ?? S.none,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${S.recordNumber}: ${e.recordNumber ?? S.none}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: DDColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _MoneyCell(label: S.totalCost, value: e.totalCost ?? 0),
              const SizedBox(width: 14),
              _MoneyCell(
                label: S.paidAmount,
                value: e.totalPaid ?? 0,
                color: DDColors.success,
              ),
              const SizedBox(width: 14),
              _MoneyCell(
                label: S.totalDebtOf,
                value: e.totalDebt ?? 0,
                color: DDColors.error,
                bold: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoneyCell extends StatelessWidget {
  const _MoneyCell({
    required this.label,
    required this.value,
    this.color,
    this.bold = false,
  });

  final String label;
  final num value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: DDColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          faMoney(value),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color ?? DDColors.text,
          ),
        ),
      ],
    );
  }
}
