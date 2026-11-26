import 'package:flutter/material.dart';

import 'core/l10n/strings.dart';
import 'core/navigation.dart';
import 'core/theme/dd_colors.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/finance/finance_page.dart';
import 'features/patients/patients_page.dart';
import 'features/backup/backup_page.dart';
import 'features/reports/reports_page.dart';
import 'features/sessions/sessions_page.dart';
import 'features/settings/settings_page.dart';

/// Root navigation: a warm sidebar, darker than the page, on the start
/// side (right in RTL) and the active page, which draws its own toolbar.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _pages = [
    DashboardPage(),
    PatientsPage(),
    SessionsPage(),
    FinancePage(),
    ReportsPage(),
    BackupPage(),
    SettingsPage(),
  ];

  static const _items = [
    (Icons.space_dashboard_rounded, S.navDashboard),
    (Icons.person_rounded, S.navPatients),
    (Icons.event_note_rounded, S.navSessions),
    (Icons.account_balance_wallet_rounded, S.navFinance),
    (Icons.picture_as_pdf_rounded, S.navReports),
    (Icons.backup_rounded, S.navBackup),
    (Icons.settings_rounded, S.navSettings),
  ];

  static const _groups = [
    (S.navGroupWork, [0, 1, 2]),
    (S.navGroupOffice, [3, 4, 5, 6]),
  ];

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DDColors.background,
      body: ShellScope(
        goTo: _go,
        child: Row(
          children: [
            _SideBar(index: _index, onChanged: _go),
            Expanded(child: _pages[_index]),
          ],
        ),
      ),
    );
  }
}

/// The document sidebar — a warm rail darker than the page, with the
/// brand lockup and the destinations. The active destination fills with
/// the muted apricot band.
class _SideBar extends StatelessWidget {
  const _SideBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 212,
      decoration: const BoxDecoration(
        color: DDColors.sidebar,
        border: BorderDirectional(
          end: BorderSide(color: DDColors.sidebarBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand lockup.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: DDColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  S.appName,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: DDColors.text,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in _ShellState._groups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                    child: Text(
                      group.$1,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: DDColors.textMuted,
                      ),
                    ),
                  ),
                  for (final i in group.$2)
                    _NavItem(
                      icon: _ShellState._items[i].$1,
                      label: _ShellState._items[i].$2,
                      selected: index == i,
                      onTap: () => onChanged(i),
                    ),
                ],
              ],
            ),
          ),
          const Spacer(),
          // Paper footer — the clinic tagline.
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: DDColors.surfaceLavender,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                S.appTagline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: DDColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One sidebar destination. The selected item keeps a soft apricot
/// wash and a short accent bar, so the whole list stays readable.
class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final background = selected
        ? DDColors.primarySoft
        : _hovered
        ? DDColors.surfaceLavender
        : Colors.transparent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: widget.onTap,
          onHover: (value) => setState(() => _hovered = value),
          child: Semantics(
            button: true,
            selected: selected,
            label: widget.label,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 12, 8),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 16,
                    decoration: BoxDecoration(
                      color: selected ? DDColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    widget.icon,
                    size: 18,
                    color: selected ? DDColors.primaryDark : DDColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? DDColors.primaryDark : DDColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
