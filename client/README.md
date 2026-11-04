# DentalDesk Desktop Client

Flutter desktop client for DentalDesk — فارسی، راست‌به‌چپ، with the Vazirmatn
typeface and a unified **warm apricot design system**: a cream canvas, crisp
white cards, muted apricot section banners and charcoal ink
(see [docs/design-system.md](docs/design-system.md)). Targets Linux and
Windows desktops today (iOS/Android are planned future work).

![DentalDesk client](docs/screenshot.png)

## Features

- **داشبورد** — کلان‌آمار (بیماران، بیماران جدید این ماه، درآمد ماه، بدهی کل) + نمودار خطی ۱۲ ماهه ثبت‌نام بیماران و درآمد ماهانه بر پایه تقویم جلالی + بخش «جلسات امروز»: هر جلسه امروز با ساعت، نام بیمار، شماره جلسه و وضعیت؛ با کلیک روی هر جلسه پرونده بیمار باز می‌شود
- **بیماران** — ثبت/ویرایش با شماره پرونده اختیاری (۳ تا ۵۰ نویسه، یکتا؛ ارقام فارسی واردشده خودکار به انگلیسی ذخیره و نمایش داده می‌شوند)، جست‌وجوی زنده (با تأخیر هوشمند) بر اساس نام/موبایل/کد ملی/شماره پرونده، فیلتر «فقط بدهکاران»، پرونده کامل با سوابق پزشکی و دندانی (۲۱ پرچم هشدار) و جلسات درمان
- **جلسه درمان** — تاریخ + ساعت درمان، هزینه/پرداخت/مانده، انتخاب دندان از **نقشه بالینی دهان (اودنتوگرام)**: ۳۲ دندان دائمی با شکل و موقعیت آناتومیک واقعی (ثنایا، نیش، پرمولر، مولر)، دو قوس منحنی با لثه، خط وسط، حالت‌های شناور/انتخاب/فوکوس و پنل پیش‌نمایش دندان انتخاب‌شده؛ دندان‌های قبلاً ثبت‌شده غیرفعال، تاریخچه هر دندان در همه جلسات، و تصاویر «قبل/بعد» مخصوص هر دندان (JPEG/PNG، اعتبارسنجی محتوا)
- **مدیریت جلسات** — جست‌وجوی جلسات همه بیماران بر اساس بازه تاریخ (تقویم جلالی)، شماره پرونده، نام بیمار و وضعیت؛ رزرو جلسه جدید (انتخاب بیمار از فهرست جست‌وجوپذیر)، ثبت ویزیت/ویرایش جلسه و حذف جلسه؛ **تغییر سریع وضعیت** هر جلسه مستقیماً از روی چیپ وضعیت همان ردیف (در صفحه جلسات و کارت جلسات پرونده بیمار) بدون باز کردن فرم ویرایش
- **وضعیت‌های جلسه** — «زمان‌بندی‌شده»، «در حال انجام» (بیمار رسیده و درمان در جریان است)، «انجام‌شده»، «لغو شده» و «عدم حضور»؛ «در حال انجام» با رنگ فیروزه‌ای متمایز نمایش داده می‌شود
- **وضعیت خودکار عدم مراجعه** — اگر ۳۰ دقیقه پس از ساعت رزرو، جلسه هنوز «زمان‌بندی‌شده» بماند و کسی وضعیتش را دستی تغییر نداده باشد، به‌طور خودکار «عدم حضور» می‌شود (جمع‌بوری هر ۱ دقیقه در بک‌اند؛ وضعیت‌های تنظیم‌شدهٔ دستی هرگز لمس نمی‌شوند)
- **گزارش‌ها** — دقیقاً دو خروجی PDF قابل دانلود: گزارش کامل پرونده بیمار و گزارش یک جلسه درمان (شامل دندان‌ها، تصاویر و مالی)؛ بدون پیش‌نمایش، فقط دانلود
- **تنظیمات** — آدرس سرور با تست اتصال + اطلاعات کلینیک (روی PDFها درج می‌شود)
- تقویم جلالی کامل (پیاده‌سازی دقیق jalaali-js منطبق با بک‌اند)، اعداد و مبالغ فارسی
- رابط RTL کامل، فونت وزیرمتن، پالت گرم و زردآلویی (بوم کرم، کارت‌های سفید، بنرهای زردآلویی ملایم)

## Run it

### 1. Backend

The client talks to the Spring Boot backend on `http://localhost:8082` by
default (changeable in تنظیمات):

```bash
./mvnw -q package -DskipTests        # if target/*.jar is missing
java -jar target/DentalDesk-0.0.1-SNAPSHOT.jar
```

### 2. Client

**Linux (this machine — toolchain lives in `.tools/`):**

```bash
source ../.tools/env.sh              # Flutter SDK + clang/cmake/ninja/GTK from the repo-local toolchain
flutter pub get
flutter run -d linux                  # debug run
# or release build:
flutter build linux --release
./build/linux/x64/release/bundle/dentaldesk
```

`.tools/env.sh` points `HOME`/`PUB_CACHE` at `.tools/home` and puts the
repo-local Flutter SDK, clang, cmake, ninja and GTK3 pkg-config on `PATH`.
On a machine with a normal Flutter install, `flutter run -d linux` is all you
need.

**Windows:**

```powershell
flutter pub get
flutter run -d windows               # requires Visual Studio C++ toolchain
flutter build windows --release      # → build\windows\x64\runner\Release\dentaldesk.exe
```

The Windows runner is already scaffolded (`windows/`) with the window title
دنتال‌دسک. There is no platform-specific Dart code — `dart:io` differences
(opening files, `Process.run` vs `cmd /c start`) are handled in
`lib/core/utils/open_bytes.dart`.

### Demo data

The repo-local backend is already seeded with سه بیمار نمونه، چهار جلسه
درمان با پرداخت‌ها و دندان‌های درمانی. To reset, delete `dentaldesk.db` +
`uploads/` and restart the backend.

## Project layout

```
lib/
├── main.dart                     app bootstrap (fa locale, RTL, providers)
├── shell.dart                    sidebar shell (right side in RTL): Dashboard / Patients / Sessions / Reports / Settings
├── core/
│   ├── api/                      ApiClient (errors/timeouts/multipart/list JSON), typed DentalDeskApi, models
│   ├── l10n/strings.dart         S — every user-facing string (Farsi)
│   ├── settings.dart             persisted server URL (SharedPreferences)
│   ├── theme/                    DDColors palette + buildDDTheme
│   ├── utils/                    jalali.dart (jalaali-js port), fa.dart (digits/money + enDigits normalizer), open_bytes.dart
│   └── widgets/                  DDCard/StatCard/DDLineChart/ApiBody/Jalali date & slot pickers, DentalChart (odontogram), SessionStatusChip
└── features/
    ├── dashboard/                today's sessions plan + stat cards + 12-month Jalali line charts (registrations, income)
    ├── patients/                 list + detail page, forms, session forms, session teeth & images
    ├── sessions/                 cross-patient session management: search, reserve, visit, delete
    ├── reports/                  the two download-only PDF cards
    └── settings/                 server URL + clinic info
```

### Session workflow (two parts)

Sessions are entered in two separate steps, matching the clinic flow:

1. **Reservation** («رزرو جلسه جدید» button) — only date and time are
   booked; the backend records it as `SCHEDULED` with zero cost.
2. **Visit & treatment** (edit icon on a session card, «ویزیت و درمان») —
   status (`زمان‌بندی‌شده` / `در حال انجام` / `انجام‌شده` / `لغو شده` /
   `عدم حضور`), cost, paid amount and treatment texts are recorded. The
   record debt follows the existing recalculation logic. The status can
   also be switched instantly from the status chip on any session row
   (sessions page and patient detail) — a compact popup menu opens
   with the five states; cost, payments and texts stay untouched.

### Native file dialogs (image upload + PDF save)

`file_picker` on Linux shells out to `qarma` / `kdialog` / `zenity`, so a
dialog binary must be on the `PATH` — on this WSL box the runtime ships
`zenity` in `.runtime/zenity-root` and `.runtime/launch-client.sh` puts
it on `PATH`. Without it both the tooth-image picker and the report
save dialog fail.

Tests: `flutter test` (Jalali conversion round-trips vs known dates, leap-year
Esfand lengths, Persian number/money formatting, theme palette & font, tooth
and dashboard/debtor model parsing, session status parsing, monthly line
chart rendering, Jalali date picker).
