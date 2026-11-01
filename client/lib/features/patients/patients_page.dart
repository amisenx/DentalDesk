import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_widgets.dart';
import 'patient_detail_page.dart';
import 'patient_form_page.dart';

/// Patient directory with live (debounced) server-side search, a
/// search-type selector, and an «only debtors» filter.
class PatientsPage extends StatefulWidget {
  const PatientsPage({super.key});

  @override
  State<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends State<PatientsPage> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  /// null = search every field; otherwise one of the backend field keys.
  String? _field;
  String _keyword = '';
  bool _debtorsOnly = false;
  int _page = 0;
  late Future<PageData<Patient>> _future;
  late Future<DebtorList> _debtFuture;

  void _reload() {
    setState(() {
      _debtorsOnly
          ? _debtFuture = context.api.debtors(context.baseUrl)
          : _future = context.api.listPatients(
              context.baseUrl,
              page: _page,
              keyword: _keyword.isEmpty ? null : _keyword,
              field: _keyword.isEmpty ? null : _field,
            );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = context.api.listPatients(context.baseUrl, page: _page);
    _debtFuture = context.api.debtors(context.baseUrl);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Live search: debounce backend calls; empty input restores the
  /// full, unfiltered list immediately.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _keyword = '';
        _page = 0;
        if (!_debtorsOnly) {
          _future = context.api.listPatients(context.baseUrl, page: 0);
        }
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _keyword = value.trim();
        _page = 0;
        if (!_debtorsOnly) {
          _future = context.api.listPatients(
            context.baseUrl,
            page: 0,
            keyword: _keyword,
            field: _field,
          );
        }
      });
    });
  }

  void _clearSearch() {
    _search.clear();
    _onSearchChanged('');
  }

  void _setDebtorsOnly(bool value) {
    setState(() {
      _debtorsOnly = value;
      if (value) {
        _debtFuture = context.api.debtors(context.baseUrl);
      } else {
        _page = 0;
        _future = context.api.listPatients(
          context.baseUrl,
          page: 0,
          keyword: _keyword.isEmpty ? null : _keyword,
          field: _keyword.isEmpty ? null : _field,
        );
      }
    });
  }

  void _openForm() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PatientFormPage()),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: S.patientsTitle,
            subtitle: '${S.appTagline} — ${S.navPatients}',
            trailing: SizedBox(
              width: 160,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: DDColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _openForm,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_rounded, size: 17),
                    const SizedBox(width: 6),
                    Text(S.registerPatient, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
          // Search row: live field + type selector + debtors filter.
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: DDColors.textMuted),
                    hintText: S.searchPatients,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 17),
                            onPressed: _clearSearch,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String?>(
                  initialValue: _field,
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text(S.searchAllFields),
                    ),
                    DropdownMenuItem(
                      value: 'name',
                      child: Text(S.searchByName),
                    ),
                    DropdownMenuItem(
                      value: 'mobile',
                      child: Text(S.searchByMobile),
                    ),
                    DropdownMenuItem(
                      value: 'nationalCode',
                      child: Text(S.searchByNationalCode),
                    ),
                    DropdownMenuItem(
                      value: 'recordNumber',
                      child: Text(S.searchByRecordNumber),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _field = v);
                    if (_keyword.isNotEmpty) {
                      _onSearchChanged(_search.text);
                    }
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.manage_search_rounded,
                        size: 19, color: DDColors.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilterChip(
                selected: _debtorsOnly,
                onSelected: _setDebtorsOnly,
                avatar: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 15,
                  color: _debtorsOnly ? DDColors.error : DDColors.textMuted,
                ),
                label: Text(
                  S.debtorsOnly,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _debtorsOnly ? DDColors.error : DDColors.textMuted,
                  ),
                ),
                backgroundColor: DDColors.surface,
                side: const BorderSide(color: DDColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                showCheckmark: false,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: _debtorsOnly
                ? _DebtorsView(
                    future: _debtFuture,
                    query: _keyword,
                    onRetry: _reload,
                  )
                : ApiBody(
                    future: _future,
                    onRetry: _reload,
                    isEmpty: (data) => data.content.isEmpty,
                    emptyIcon: Icons.person_search_rounded,
                    emptyMessage: S.noPatients,
                    builder: (context, data) {
                      return Column(
                        children: [
                          Expanded(
                            child: ListView.builder(
                              itemCount: data.content.length,
                              itemBuilder: (context, i) {
                                final p = data.content[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _PatientCard(patient: p),
                                );
                              },
                            ),
                          ),
                          if (data.totalPages > 1)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: _page == 0
                                      ? null
                                      : () {
                                          _page--;
                                          _reload();
                                        },
                                  child: const Text('قبلی'),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Text(
                                    'صفحه ${faDigit(_page + 1)} از ${faDigit(data.totalPages)}',
                                    style: const TextStyle(
                                        color: DDColors.textMuted,
                                        fontSize: 12.5),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _page >= data.totalPages - 1
                                      ? null
                                      : () {
                                          _page++;
                                          _reload();
                                        },
                                  child: const Text('بعدی'),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final p = patient;
    final debt = p.dentalRecord?.totalDebt ?? 0;
    return DDCard(
      radius: 10,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: () async {
        final nav = Navigator.of(context);
        await nav.push(
          MaterialPageRoute(
            builder: (_) => PatientDetailPage(patientId: p.id),
          ),
        );
      },
      child: Row(
        children: [
          AvatarBubble(name: p.displayName),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.displayName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  faDigits(p.mobileNumber ?? S.none),
                  style: const TextStyle(
                    fontSize: 12,
                    color: DDColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (p.dentalRecord?.recordNumber != null)
            DDChip(
              // Stored and displayed in English digits.
              label: p.dentalRecord!.recordNumber!,
              backgroundColor: DDColors.surfaceLavender,
              foregroundColor: DDColors.primary,
            ),
          const SizedBox(width: 10),
          if (debt > 0)
            DDChip(
              label: faMoney(debt, suffix: ' بدهی'),
              backgroundColor: DDColors.pink,
              foregroundColor: DDColors.error,
            )
          else
            const DDChip(
              label: S.noDebt,
              backgroundColor: DDColors.mint,
              foregroundColor: DDColors.success,
            ),
        ],
      ),
    );
  }
}

/// The «only debtors» view — reuses the debt report as its data source.
class _DebtorsView extends StatelessWidget {
  const _DebtorsView({
    required this.future,
    required this.query,
    required this.onRetry,
  });

  final Future<DebtorList> future;
  final String query;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ApiBody(
      future: future,
      onRetry: onRetry,
      isEmpty: (report) => _filtered(report).isEmpty,
      emptyIcon: Icons.account_balance_wallet_rounded,
      emptyMessage: S.noDebtorsFilter,
      builder: (context, report) {
        final entries = _filtered(report);
        return ListView.builder(
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DDCard(
                radius: 10,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 13),
                onTap: e.patientId == null
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PatientDetailPage(patientId: e.patientId!),
                          ),
                        ),
                child: Row(
                  children: [
                    AvatarBubble(name: e.patientFullName ?? S.none),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.patientFullName ?? S.none,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${S.recordNumber}: ${e.recordNumber ?? S.none}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: DDColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DDChip(
                      label: faMoney(e.totalDebt, suffix: ' بدهی'),
                      backgroundColor: DDColors.pink,
                      foregroundColor: DDColors.error,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<DebtorEntry> _filtered(DebtorList report) {
    if (query.isEmpty) return report.entries;
    final q = query.toLowerCase();
    return report.entries
        .where((e) =>
            (e.patientFullName ?? '').toLowerCase().contains(q) ||
            (e.recordNumber ?? '').contains(query))
        .toList();
  }
}
