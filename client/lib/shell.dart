import 'package:flutter/material.dart';

import 'core/l10n/strings.dart';
import 'core/theme/dd_colors.dart';
import 'core/utils/fa.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/finance/finance_page.dart';
import 'features/patients/patients_page.dart';
import 'features/reports/reports_page.dart';
import 'features/sessions/sessions_page.dart';
import 'features/settings/settings_page.dart';

/// Root navigation of the warm apricot shell: a white document sidebar
/// on the start side (right in RTL), a letterhead-style top bar, and the
/// soft cream canvas carrying the active page.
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
    SettingsPage(),
  ];

  static const _items = [
    (Icons.space_dashboard_rounded, S.navDashboard),
    (Icons.person_rounded, S.navPatients),
    (Icons.event_note_rounded, S.navSessions),
    (Icons.account_balance_wallet_rounded, S.navFinance),
    (Icons.picture_as_pdf_rounded, S.navReports),
    (Icons.settings_rounded, S.navSettings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DDColors.background,
      body: Row(
        children: [
          _SideBar(
            index: _index,
            onChanged: (i) => setState(() => _index = i),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(section: _items[_index].$2),
                Expanded(child: _pages[_index]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Top header bar — the letterhead of the document: app, section, and
/// the Jalali date on a crisp white strip over the canvas.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.section});

  final String section;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: DDColors.surface,
        border: Border(bottom: BorderSide(color: DDColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: DDColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            S.appName,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DDColors.text,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            section,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: DDColors.textMuted,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: DDColors.surfaceLavender,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              faDateLong(DateTime.now()),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: DDColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The document sidebar — a quiet white rail with the brand lockup and
/// the destinations. The active destination fills with the muted
/// apricot band.
class _SideBar extends StatelessWidget {
  const _SideBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 212,
      decoration: const BoxDecoration(
        color: DDColors.surface,
        border: BorderDirectional(end: BorderSide(color: DDColors.border)),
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
          const SizedBox(height: 8),
          // Destinations.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _ShellState._items.length; i++)
                  _NavItem(
                    icon: _ShellState._items[i].$1,
                    label: _ShellState._items[i].$2,
                    selected: index == i,
                    onTap: () => onChanged(i),
                  ),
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

/// One sidebar destination — a quiet document tab that fills with the
/// muted apricot band when active, with a soft beige hover in between.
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
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? DDColors.primary
                : _hovered
                    ? DDColors.surfaceLavender
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 19,
                color: widget.selected ? Colors.white : DDColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        widget.selected ? FontWeight.w700 : FontWeight.w500,
                    color: widget.selected ? Colors.white : DDColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
