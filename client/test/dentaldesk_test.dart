import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dentaldesk/core/api/models.dart';
import 'package:dentaldesk/core/l10n/strings.dart';
import 'package:dentaldesk/core/settings.dart';
import 'package:dentaldesk/core/theme/dd_colors.dart';
import 'package:dentaldesk/core/theme/dd_theme.dart';
import 'package:dentaldesk/core/utils/fa.dart';
import 'package:dentaldesk/core/utils/jalali.dart';
import 'package:dentaldesk/core/widgets/dd_line_chart.dart';
import 'package:dentaldesk/core/widgets/dd_widgets.dart';
import 'package:dentaldesk/core/widgets/dental_chart.dart';
import 'package:dentaldesk/core/widgets/jalali_date_picker.dart';
import 'package:dentaldesk/features/settings/settings_page.dart';

void main() {
  group('Jalali conversion (matches backend jalaali-js port)', () {
    test('known dates', () {
      expect(toJalali(DateTime(2024, 3, 20)).format(), '1403/01/01');
      expect(toJalali(DateTime(2025, 3, 21)).format(), '1404/01/01');
      expect(toJalali(DateTime(2025, 9, 23)).format(), '1404/07/01');
      expect(toJalali(DateTime(2025, 2, 19)).format(), '1403/12/01');
      expect(toJalali(DateTime(2025, 3, 20)).format(), '1403/12/30');
      expect(toJalali(DateTime(1979, 2, 11)).format(), '1357/11/22');
    });

    test('round-trips through the Gregorian calendar', () {
      final g = DateTime(2026, 9, 24);
      final back = toJalali(g).toGregorian();
      expect(back.year, g.year);
      expect(back.month, g.month);
      expect(back.day, g.day);
    });

    test('month lengths, including leap Esfand', () {
      expect(jalaliMonthLength(1403, 1), 31);
      expect(jalaliMonthLength(1403, 7), 30);
      expect(jalaliMonthLength(1403, 12), 30); // 1403 is leap
      expect(jalaliMonthLength(1404, 12), 29); // 1404 is not
      expect(isJalaliLeap(1403), isTrue);
      expect(isJalaliLeap(1404), isFalse);
    });
  });

  group('Persian text formatting', () {
    test('digits', () {
      expect(faDigits('1404/07/02'), '۱۴۰۴/۰۷/۰۲');
      expect(faDigits('09123334444'), '۰۹۱۲۳۳۳۴۴۴۴');
    });

    test('enDigits converts Persian and Arabic digits to English', () {
      expect(enDigits('REC-۰۰۰۱۲۳'), 'REC-000123');
      expect(enDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(enDigits('REC-000456'), 'REC-000456');
      expect(enDigits(''), '');
    });

    test(
      'faDigit handles any integer (regression: day ۱۰ crashed the picker)',
      () {
        expect(faDigit(0), '۰');
        expect(faDigit(9), '۹');
        expect(faDigit(10), '۱۰');
        expect(faDigit(24), '۲۴');
        expect(faDigit(123), '۱۲۳');
      },
    );

    test('money with separators and suffix', () {
      expect(faMoney(1500000), '۱٬۵۰۰٬۰۰۰ تومان');
      expect(faNumber(2500000), '۲٬۵۰۰٬۰۰۰');
    });

    test('compact axis labels keep small numbers exact', () {
      expect(faCompact(12), '۱۲');
      expect(faCompact(1500000), '۱٫۵ م');
      expect(faCompact(12000), '۱۲ ه');
    });

    test('long dates render day numbers above nine', () {
      // 2025-10-05 = ۱۳ مهر ۱۴۰۴.
      expect(faDateLong(DateTime(2025, 10, 5)), contains('۱۳ مهر'));
    });

    test('faDateLong shows the formatted year, never the raw object', () {
      final text = faDateLong(DateTime(2026, 9, 25));
      expect(text, isNot(contains('JalaliDate')));
      expect(text, isNot(contains('Instance of')));
      expect(text, contains(faDigits('1405')));
    });

    test('file sizes', () {
      expect(faFileSize(1024), '۱ ک‌ب');
      expect(faFileSize(null), '—');
    });
  });

  group('Tooth domain models', () {
    test('quadrant enum maps to backend names and Farsi labels', () {
      expect(ToothQuadrant.upperRight.toJson(), 'UPPER_RIGHT');
      expect(ToothQuadrant.lowerLeft.toJson(), 'LOWER_LEFT');
      expect(ToothQuadrant.fromJson('UPPER_LEFT'), ToothQuadrant.upperLeft);
      expect(ToothQuadrant.upperRight.faLabel, 'بالا راست');
      expect(ToothQuadrant.lowerRight.faLabel, 'پایین راست');
    });

    test('stage enum maps to BEFORE / AFTER', () {
      expect(ToothImageStage.before.toJson(), 'BEFORE');
      expect(ToothImageStage.after.toJson(), 'AFTER');
      expect(ToothImageStage.fromJson('AFTER'), ToothImageStage.after);
      expect(ToothImageStage.before.faLabel, S.beforeTreatment);
    });

    test('tooth model parses the backend payload', () {
      final tooth = TreatmentSessionTooth.fromJson({
        'id': 10,
        'quadrant': 'UPPER_RIGHT',
        'toothNumber': 3,
        'toothTreatmentDescription': 'پرکردن کامپوزیت',
        'toothNotes': 'نیاز به روکش',
        'beforeImages': [
          {
            'id': 1,
            'title': 'قبل',
            'fileName': 'b.png',
            'fileSize': 100,
            'fileType': 'IMAGE',
            'stage': 'BEFORE',
            'toothId': 10,
            'sessionId': 2,
          },
        ],
        'afterImages': <Map<String, dynamic>>[],
        'sessionId': 2,
        'sessionNumber': 1,
      });

      expect(tooth.quadrant, ToothQuadrant.upperRight);
      expect(tooth.toothNumber, 3);
      expect(tooth.description, 'پرکردن کامپوزیت');
      expect(tooth.notes, 'نیاز به روکش');
      expect(tooth.beforeImages, hasLength(1));
      expect(tooth.beforeImages.first.stage, ToothImageStage.before);
      expect(tooth.imageCount, 1);
      expect(tooth.faLabel, 'بالا راست ۳');
    });

    test('session model carries its teeth', () {
      final session = TreatmentSession.fromJson({
        'id': 2,
        'patientId': 1,
        'sessionNumber': 1,
        'treatmentDate': '2026-09-24T10:30:00',
        'teeth': [
          {'id': 10, 'quadrant': 'LOWER_LEFT', 'toothNumber': 6},
        ],
      });

      expect(session.teeth, hasLength(1));
      expect(session.teeth.first.quadrant, ToothQuadrant.lowerLeft);
      expect(session.teeth.first.toothNumber, 6);
    });

    test('session status round-trips and parses with defaults', () {
      // JSON value -> enum.
      expect(
        TreatmentSessionStatus.fromJson('SCHEDULED'),
        TreatmentSessionStatus.scheduled,
      );
      expect(
        TreatmentSessionStatus.fromJson('COMPLETED'),
        TreatmentSessionStatus.completed,
      );
      expect(
        TreatmentSessionStatus.fromJson('CANCELLED'),
        TreatmentSessionStatus.cancelled,
      );
      expect(
        TreatmentSessionStatus.fromJson('NO_SHOW'),
        TreatmentSessionStatus.noShow,
      );
      expect(
        TreatmentSessionStatus.fromJson('IN_PROGRESS'),
        TreatmentSessionStatus.inProgress,
      );
      // Unknown / missing values degrade to the fresh-reservation state.
      expect(
        TreatmentSessionStatus.fromJson('MAYBE'),
        TreatmentSessionStatus.scheduled,
      );
      expect(TreatmentSessionStatus.fromJson(null), isNull);

      // Enum -> JSON value (what the update request sends).
      expect(TreatmentSessionStatus.completed.toJson(), 'COMPLETED');
      expect(TreatmentSessionStatus.inProgress.toJson(), 'IN_PROGRESS');

      // Persian labels.
      expect(TreatmentSessionStatus.scheduled.faLabel, 'زمان‌بندی‌شده');
      expect(TreatmentSessionStatus.inProgress.faLabel, 'در حال انجام');
      expect(TreatmentSessionStatus.completed.faLabel, 'انجام‌شده');
      expect(TreatmentSessionStatus.cancelled.faLabel, 'لغو شده');
      expect(TreatmentSessionStatus.noShow.faLabel, 'عدم حضور');

      // A session without status parses as a fresh reservation.
      final bare = TreatmentSession.fromJson({'id': 3});
      expect(bare.status, TreatmentSessionStatus.scheduled);
    });

    test('dashboard model parses the monthly series', () {
      final stats = DashboardStats.fromJson({
        'totalPatients': 12,
        'newPatientsThisMonth': 3,
        'totalDebt': 1500000,
        'monthIncome': 1000000,
        'monthlyNewPatients': [
          {'jalaliYear': 1404, 'jalaliMonth': 7, 'count': 3},
        ],
        'monthlyIncome': [
          {'jalaliYear': 1404, 'jalaliMonth': 7, 'amount': 1000000},
        ],
      });

      expect(stats.totalPatients, 12);
      expect(stats.monthlyNewPatients.first.count, 3);
      expect(stats.monthlyIncome.first.amount, 1000000);
    });

    test('debtor list model parses entries and grand total', () {
      final debtors = DebtorList.fromJson({
        'entries': [
          {
            'patientId': 1,
            'patientFullName': 'سارا احمدی',
            'recordNumber': 'REC-000001',
            'totalCost': 1000,
            'totalPaid': 400,
            'totalDebt': 600,
          },
        ],
        'grandTotalDebt': 600,
      });

      expect(debtors.entries, hasLength(1));
      expect(debtors.entries.first.totalDebt, 600);
      expect(debtors.grandTotalDebt, 600);
    });
  });

  testWidgets('Jalali date picker renders every day of the month', (
    tester,
  ) async {
    // Regression: building day ۱۰ used to throw a RangeError.
    JalaliDate? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  picked = await showJalaliDatePicker(
                    context,
                    initialDate: JalaliDate(1404, 7, 15),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Mehr 1404 has 30 days; every one must be present, including ۱۰+.
    for (final day in [1, 5, 10, 15, 20, 30]) {
      expect(find.text(faDigit(day)), findsOneWidget);
    }

    // Selecting a late-month day round-trips through the dialog.
    await tester.tap(find.text('۳۰'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    expect(picked!.format(), '1404/07/30');
  });

  testWidgets(
    'Jalali picker arrows render «< month year >» (left chevron = previous, right chevron = next)',
    (tester) async {
      JalaliDate? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDDTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    picked = await showJalaliDatePicker(
                      context,
                      initialDate: JalaliDate(1404, 7, 15),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Mehr 1404 is shown initially.
      expect(find.text(jalaliMonths[6]), findsOneWidget);

      // Visual order is pinned: «<» sits on the LEFT of «>» («< year month >»).
      final leftRect = tester.getRect(find.byIcon(Icons.chevron_left_rounded));
      final rightRect = tester.getRect(
        find.byIcon(Icons.chevron_right_rounded),
      );
      expect(leftRect.center.dx < rightRect.center.dx, isTrue);

      // Persian calendar structure: the week starts on Saturday and, like
      // every Jalali calendar, Saturday is the RIGHTMOST column (جمعه last).
      final satRect = tester.getRect(find.text('ش'));
      final friRect = tester.getRect(find.text('ج'));
      expect(satRect.center.dx > friRect.center.dx, isTrue);

      // Day numbers are rendered in Persian digits (۱۵), never Latin (15).
      expect(find.text(faDigit(15)), findsOneWidget);
      expect(find.text('15'), findsNothing);

      // The header title keeps Persian reading order: the year sits LEFT
      // of the month, so the header reads «< year month >».
      final monthRect = tester.getRect(find.byType(DropdownButton<int>).first);
      final yearRect = tester.getRect(find.byType(DropdownButton<int>).last);
      expect(yearRect.center.dx < monthRect.center.dx, isTrue);

      // The RIGHT chevron (>) on the right goes forward: Mehr → Aban.
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      expect(find.text(jalaliMonths[7]), findsOneWidget);
      expect(find.text(jalaliMonths[6]), findsNothing);

      // The LEFT chevron (<) on the left goes back: Aban → Mehr.
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      expect(find.text(jalaliMonths[6]), findsOneWidget);
      expect(find.text(jalaliMonths[7]), findsNothing);
      expect(picked, isNull);
    },
  );

  testWidgets('Jalali picker year dropdown jumps directly, 5+ years back', (
    tester,
  ) async {
    JalaliDate? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  picked = await showJalaliDatePicker(
                    context,
                    initialDate: JalaliDate(1404, 7, 15),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Jump the year directly through the year dropdown's handler (the
    // second dropdown of the header row) — from 1404 to 1399, five
    // years back. The dropdown menu itself is stock Material.
    final yearDropdown = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>).last,
    );
    expect(yearDropdown.value, 1404);
    yearDropdown.onChanged!(1399);
    await tester.pumpAndSettle();

    // The header now shows 1399; pick day 10 and confirm.
    expect(find.text(faDigits('1399')), findsOneWidget);
    await tester.tap(find.text(faDigit(10)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    expect(picked!.format(), '1399/07/10');
  });

  testWidgets('Jalali picker blocks months and days before firstDate', (
    tester,
  ) async {
    JalaliDate? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  picked = await showJalaliDatePicker(
                    context,
                    initialDate: JalaliDate(1404, 7, 15),
                    firstDate: JalaliDate(1404, 7, 10),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Already at the firstDate month: the previous-month arrow (the
    // left «<») is disabled, tapping it changes nothing.
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text(jalaliMonths[6]), findsOneWidget);
    expect(find.text(jalaliMonths[7]), findsNothing);

    // Days before the 10th have no tap handler; allowed days do.
    final before = tester.widget<GestureDetector>(
      find
          .ancestor(
            of: find.text(faDigit(5)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    expect(before.onTap, isNull);
    final allowed = tester.widget<GestureDetector>(
      find
          .ancestor(
            of: find.text(faDigit(15)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    expect(allowed.onTap, isNotNull);

    // Confirming returns the allowed, pre-selected day (the 15th —
    // tapping the disabled ۵ changed nothing).
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    expect(picked!.format(), '1404/07/15');
  });

  testWidgets('slot time picker keeps the custom-time action on one line', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showSlotTimePicker(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(S.otherTime), findsOneWidget);
    expect(find.text(faDigits('09:00')), findsOneWidget);
    expect(find.text(faDigits('19:30')), findsOneWidget);
  });

  testWidgets('theme carries the palette and Vazirmatn', (tester) async {
    final theme = buildDDTheme();
    expect(theme.scaffoldBackgroundColor, DDColors.background);
    expect(theme.colorScheme.primary, DDColors.primary);
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Vazirmatn');
  });

  testWidgets('monthly line chart renders month labels and empty state', (
    tester,
  ) async {
    // With data: all twelve month labels are laid out.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: DDLineChart(
            points: [
              for (var i = 0; i < 12; i++)
                DDLineChartPoint(
                  jalaliYear: 1404,
                  jalaliMonth: i + 1,
                  value: i + 1,
                ),
            ],
            unit: S.patientsUnit,
          ),
        ),
      ),
    );

    expect(find.text(jalaliMonths[0]), findsOneWidget); // فروردین (rightmost)
    expect(find.text(jalaliMonths[6]), findsOneWidget); // مهر
    expect(find.text(jalaliMonths[11]), findsOneWidget); // اسفند

    // All-zero series: quiet empty state instead of bars.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        home: Scaffold(
          body: DDLineChart(
            points: [
              for (var i = 0; i < 12; i++)
                DDLineChartPoint(
                  jalaliYear: 1404,
                  jalaliMonth: i + 1,
                  value: 0,
                ),
            ],
            unit: S.patientsUnit,
          ),
        ),
      ),
    );

    expect(find.text(S.emptyChart), findsOneWidget);
    expect(find.text(jalaliMonths[0]), findsNothing);
  });

  testWidgets('toolbar, metrics and charts fit a desktop window', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDDTheme(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: Column(
            children: [
              DDToolbar(
                title: S.dashboardTitle,
                subtitle: S.financeSubtitle,
                actions: [
                  DDIconButton(icon: Icons.refresh_rounded, onPressed: () {}),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text(S.quickRegister),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: DDInsets.page,
                  children: [
                    DDMetricGrid(
                      children: [
                        for (var i = 0; i < 4; i++)
                          StatCard(
                            label: S.monthIncome,
                            value: faMoney(1500000),
                            icon: Icons.payments_rounded,
                            bubbleColor: DDColors.mint,
                            iconColor: DDColors.success,
                            detail: S.moreThanLastMonth,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DDChartFrame(
                      title: S.newPatientsChart,
                      hint: S.newPatientsChartHint,
                      chart: DDLineChart(
                        points: [
                          for (var i = 0; i < 12; i++)
                            DDLineChartPoint(
                              jalaliYear: 1404,
                              jalaliMonth: i + 1,
                              value: i + 1,
                            ),
                        ],
                        unit: S.patientsUnit,
                        variant: DDChartVariant.column,
                        color: DDColors.accent,
                        seriesLabel: S.patientsSeries,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(S.dashboardTitle), findsOneWidget);
    expect(find.text(jalaliMonths[0]), findsOneWidget);
    expect(find.text(S.currentMonthMark), findsOneWidget);

    final toolbar = tester.getRect(find.byType(DDToolbar));
    final date = tester.getRect(find.text(faDateLong(DateTime.now())));
    final action = tester.getRect(find.text(S.quickRegister));
    final title = tester.getRect(find.text(S.dashboardTitle));
    final refresh = tester.getRect(find.byIcon(Icons.refresh_rounded));
    expect(date.center.dx, closeTo(toolbar.center.dx, 28));
    expect(action.right, lessThan(date.left));
    expect(action.left, lessThan(refresh.left));
    expect(title.left, greaterThan(date.right));
  });

  // Regression: the test-connection button runs inside a tap handler, so it
  // must use read (not watch) for AppSettings — a listening provider access
  // from an event handler throws in debug mode.
  testWidgets('settings test-connection button reads settings safely', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'dentaldesk.server.url': 'http://127.0.0.1:9', // unreachable on purpose
    });
    final settings = await AppSettings.load();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: MaterialApp(
          theme: buildDDTheme(),
          home: const Scaffold(body: SettingsPage()),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text(S.testConnection));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // No provider assertion was thrown; the page survived the tap.
    expect(find.byType(SettingsPage), findsOneWidget);
  });
  dentalChartGeometryTests();
}

void dentalChartGeometryTests() {
  group('Dental chart geometry', () {
    final size = const Size(880, 520);
    final geo = DentalChartGeometry(size);
    final teeth = geo.placements;

    test('places all 32 permanent teeth, 8 per quadrant', () {
      expect(teeth.length, 32);
      for (final q in ToothQuadrant.values) {
        final inQuadrant = teeth
            .where((t) => t.quadrant == q)
            .map((t) => t.toothNumber);
        expect(inQuadrant.toSet(), {for (var n = 1; n <= 8; n++) n});
      }
    });

    test('keeps every tooth box inside the chart bounds', () {
      for (final t in teeth) {
        expect(t.boxLeft, greaterThanOrEqualTo(-4));
        expect(t.boxTop, greaterThanOrEqualTo(-4));
        expect(t.boxLeft + t.boxWidth, lessThanOrEqualTo(size.width + 4));
        expect(t.boxTop + t.boxHeight, lessThanOrEqualTo(size.height + 4));
      }
    });

    test('patient right is on the viewer left, upper above lower', () {
      final cx = size.width / 2;
      for (final t in teeth) {
        if (t.quadrant == ToothQuadrant.upperRight ||
            t.quadrant == ToothQuadrant.lowerRight) {
          expect(t.center.dx, lessThan(cx));
        } else {
          expect(t.center.dx, greaterThan(cx));
        }
        if (t.isUpper) {
          expect(t.center.dy, lessThan(size.height / 2));
        } else {
          expect(t.center.dy, greaterThan(size.height / 2));
        }
      }
    });

    test('numbers run from the midline outward with no crowding', () {
      for (final q in ToothQuadrant.values) {
        final side = teeth.where((t) => t.quadrant == q).toList()
          ..sort((a, b) => a.toothNumber.compareTo(b.toothNumber));
        // Distance from the vertical midline grows with the number.
        var previous = -1.0;
        for (final t in side) {
          final d = (t.center.dx - size.width / 2).abs();
          expect(d, greaterThan(previous));
          previous = d;
        }
        // Neighbor boxes do not overlap on their arch tangent.
        for (var i = 1; i < side.length; i++) {
          final dist = (side[i].center - side[i - 1].center).distance;
          expect(dist, greaterThan((side[i].width + side[i - 1].width) * 0.45));
        }
      }
    });

    test('front teeth are narrower than molars', () {
      ToothPlacement byNumber(ToothQuadrant q, int n) =>
          teeth.firstWhere((t) => t.quadrant == q && t.toothNumber == n);
      expect(
        byNumber(ToothQuadrant.upperRight, 1).width,
        lessThan(byNumber(ToothQuadrant.upperRight, 6).width),
      );
      // Canines are the longest teeth.
      expect(
        byNumber(ToothQuadrant.upperRight, 3).length,
        greaterThan(byNumber(ToothQuadrant.upperRight, 1).length),
      );
    });
  });
}
