import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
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
    return (
      results[0] as DashboardStats,
      results[1] as DebtorList,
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
          PageHeader(
            title: S.financeTitle,
            subtitle: '${S.financeSubtitle} — ${S.navFinance}',
            trailing: IconButton(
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
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ApiBody(
              future: _future,
              onRetry: _reload,
              builder: (context, data) {
                final stats = data.$1;
                final debtors = data.$2;
                return RefreshIndicator(
                  color: DDColors.primary,
                  onRefresh: () async => _reload(),
                  child: ListView(
                    children: [
                      // Money at a glance.
                      LayoutBuilder(builder: (context, constraints) {
                        const cardWidth = 272.0;
                        final columns =
                            (constraints.maxWidth / cardWidth).floor().clamp(2, 4);
                        const spacing = 14.0;
                        final itemWidth =
                            (constraints.maxWidth - spacing * (columns - 1)) /
                                columns;
                        final rows = [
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
                      // Twelve-month income chart — Jalali months, oldest
                      // on the right, current month highlighted.
                      DDCard(
                        radius: 10,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              S.monthIncomeChart,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 14),
                            DDLineChart(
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
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _DebtorsCard(debtors: debtors),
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
                  label:
                      '${S.totalDebtOf}: ${faMoney(debtors.grandTotalDebt)}',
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
                style:
                    const TextStyle(fontSize: 12.5, color: DDColors.textMuted),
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
