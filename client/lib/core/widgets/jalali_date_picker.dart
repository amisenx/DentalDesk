import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import '../utils/fa.dart';
import '../utils/jalali.dart';

/// Compact Jalali (Shamsi) calendar picker — DentalDesk's own, matching
/// the backend's jalaali-js algorithm exactly.
///
/// Returns the selected [JalaliDate], or null when dismissed.
Future<JalaliDate?> showJalaliDatePicker(
  BuildContext context, {
  JalaliDate? initialDate,
  JalaliDate? firstDate,
  JalaliDate? lastDate,
}) {
  return showDialog<JalaliDate>(
    context: context,
    builder: (_) => _JalaliDatePickerDialog(
      initialDate: initialDate ?? jalaliNow(),
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.initialDate,
    this.firstDate,
    this.lastDate,
  });

  final JalaliDate initialDate;
  final JalaliDate? firstDate;
  final JalaliDate? lastDate;

  @override
  State<_JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<_JalaliDatePickerDialog> {
  late int _year;
  late int _month;
  int? _selectedDay;

  static const List<String> _dayHeadings = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

  @override
  void initState() {
    super.initState();
    _year = widget.initialDate.year;
    _month = widget.initialDate.month;
    _selectedDay =
        widget.initialDate.year == _year && widget.initialDate.month == _month
        ? widget.initialDate.day
        : null;
  }

  /// Year range offered by the year dropdown: 100 years back to 5
  /// years ahead when unconstrained (so any realistic birth date or
  /// appointment is reachable directly), clamped to [firstDate] /
  /// [lastDate] when the caller sets them.
  int get _minYear => widget.firstDate?.year ?? jalaliNow().year - 100;
  int get _maxYear => widget.lastDate?.year ?? jalaliNow().year + 5;

  /// The header reads «< month year >»: the LEFT chevron is the
  /// previous month, the RIGHT chevron is the next month.
  bool get _canGoPrevious {
    final first = widget.firstDate;
    if (first == null) return _year > _minYear || _month > 1;
    return _year > first.year || (_year == first.year && _month > first.month);
  }

  bool get _canGoNext {
    final last = widget.lastDate;
    if (last == null) return _year < _maxYear || _month < 12;
    return _year < last.year || (_year == last.year && _month < last.month);
  }

  void _shiftMonth(int delta) {
    if (delta < 0 && !_canGoPrevious) return;
    if (delta > 0 && !_canGoNext) return;
    setState(() {
      var m = _month + delta;
      var y = _year;
      if (m > 12) {
        m = 1;
        y++;
      } else if (m < 1) {
        m = 12;
        y--;
      }
      _month = m;
      _year = y;
      _selectedDay = null;
    });
  }

  /// Direct month/year jump via the dropdowns, clamped to the allowed
  /// range so the view can never land outside [firstDate]/[lastDate].
  void _jumpTo(int year, int month) {
    setState(() {
      var y = year;
      var m = month;
      final first = widget.firstDate;
      if (first != null &&
          (y < first.year || (y == first.year && m < first.month))) {
        y = first.year;
        m = first.month;
      }
      final last = widget.lastDate;
      if (last != null &&
          (y > last.year || (y == last.year && m > last.month))) {
        y = last.year;
        m = last.month;
      }
      _year = y;
      _month = m;
      if (_selectedDay != null &&
          _selectedDay! > jalaliMonthLength(_year, _month)) {
        _selectedDay = null;
      }
    });
  }

  bool _isDisabled(JalaliDate candidate) {
    final first = widget.firstDate;
    if (first == null) return false;
    if (candidate.year != first.year) {
      return candidate.year < first.year;
    }
    if (candidate.month != first.month) {
      return candidate.month < first.month;
    }
    return candidate.day < first.day;
  }

  @override
  Widget build(BuildContext context) {
    final monthLength = jalaliMonthLength(_year, _month);
    final firstOfMonth = JalaliDate(_year, _month, 1).toGregorian();
    // Saturday is the first column of the grid.
    final leadingBlanks = (firstOfMonth.weekday + 1) % 7;
    final today = jalaliNow();
    final todayIsThisMonth = today.year == _year && today.month == _month;

    return Dialog(
      child: Directionality(
        // The calendar itself is RTL, like every Persian calendar:
        // Saturday is the first column and sits on the RIGHT, the
        // weekday headings and the day grid flow right-to-left, and
        // all numbers are Persian digits.
        textDirection: TextDirection.rtl,
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Month / year header with navigation arrows reading
              // «< year month >»: the header row is pinned LTR so the
              // LEFT-pointing chevron always sits on the left (PREVIOUS
              // month) and the RIGHT-pointing chevron on the right
              // (NEXT month) — each arrow points where it navigates.
              // Inside, the title keeps Persian reading order (month
              // first, i.e. to the right of the year).
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    _ArrowButton(
                      icon: Icons.chevron_left_rounded,
                      enabled: _canGoPrevious,
                      onPressed: () => _shiftMonth(-1),
                    ),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: DropdownButton<int>(
                                value: _month,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 18,
                                  color: DDColors.textMuted,
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: DDColors.text,
                                ),
                                items: [
                                  for (var m = 1; m <= 12; m++)
                                    DropdownMenuItem(
                                      value: m,
                                      child: Text(jalaliMonths[m - 1]),
                                    ),
                                ],
                                onChanged: (m) {
                                  if (m != null) _jumpTo(_year, m);
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            DropdownButton<int>(
                              value: _year,
                              underline: const SizedBox.shrink(),
                              icon: const Icon(
                                Icons.arrow_drop_down_rounded,
                                size: 18,
                                color: DDColors.textMuted,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: DDColors.text,
                              ),
                              items: [
                                for (var y = _minYear; y <= _maxYear; y++)
                                  DropdownMenuItem(
                                    value: y,
                                    child: Text(faDigits('$y')),
                                  ),
                              ],
                              onChanged: (y) {
                                if (y != null) _jumpTo(y, _month);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    _ArrowButton(
                      icon: Icons.chevron_right_rounded,
                      enabled: _canGoNext,
                      onPressed: () => _shiftMonth(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Weekday headings (Saturday first).
              Row(
                children: _dayHeadings
                    .map(
                      (h) => Expanded(
                        child: Center(
                          child: Text(
                            h,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: DDColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              // Day grid.
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: leadingBlanks + monthLength,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) {
                    return const SizedBox.shrink();
                  }
                  final day = index - leadingBlanks + 1;
                  final selected = _selectedDay == day;
                  final isToday = todayIsThisMonth && today.day == day;
                  final candidate = JalaliDate(_year, _month, day);
                  final disabled = _isDisabled(candidate);

                  return GestureDetector(
                    onTap: disabled
                        ? null
                        : () => setState(() => _selectedDay = day),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? DDColors.primary
                            : isToday
                            ? DDColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: isToday && !selected
                            ? Border.all(color: DDColors.primary)
                            : null,
                      ),
                      child: Text(
                        faDigit(day),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : disabled
                              ? DDColors.textMuted.withValues(alpha: 0.4)
                              : DDColors.text,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Actions.
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(S.cancel),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DDColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _selectedDay == null
                        ? null
                        : () => Navigator.of(context)
                              .pop(JalaliDate(_year, _month, _selectedDay!)),
                    child: const Text(S.confirm),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.onPressed,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled
          ? DDColors.surfaceLavender
          : DDColors.surfaceLavender.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? onPressed : null,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 20,
            color: enabled
                ? DDColors.primary
                : DDColors.textMuted.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

/// Time-of-day picker: a clean grid of 30-minute slots, matching the way
/// a clinic schedules its day. Falls back to Material's picker for custom
/// times via the full-width "ساعت دیگر…" action under the grid.
Future<TimeOfDay?> showSlotTimePicker(BuildContext context) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (_) => const _SlotTimePickerDialog(),
  );
}

class _SlotTimePickerDialog extends StatelessWidget {
  const _SlotTimePickerDialog();

  static const List<int> _hours = [9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 380,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              S.time,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.1,
              ),
              itemCount: _hours.length * 2,
              itemBuilder: (context, index) {
                final hour = _hours[index ~/ 2];
                final minute = (index % 2) * 30;
                return _SlotTile(
                  label: faDigits('${_two(hour)}:${_two(minute)}'),
                  onTap: () =>
                      Navigator.of(context)
                          .pop(TimeOfDay(hour: hour, minute: minute)),
                );
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (picked != null) {
                    navigator.pop(picked);
                  }
                },
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(S.otherTime),
                style: TextButton.styleFrom(
                  foregroundColor: DDColors.primaryDark,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _two(int v) => v.toString().padLeft(2, '0');
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: DDColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DDColors.border),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: DDColors.text,
          ),
        ),
      ),
    );
  }
}
