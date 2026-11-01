package ir.dentaldesk.util;

import java.time.LocalDate;

/**
 * Gregorian to Jalali (Shamsi) date conversion.
 * <p>
 * Faithful Java port of the "jalaali-js" algorithm (Behrang Norouzinia, MIT
 * license), which implements the official astronomical Iranian calendar.
 */
public final class JalaliCalendar {

    private static final long MIN_YEAR = -61;
    private static final long MAX_YEAR = 3177;

    private static final long[] BREAKS = {
            -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
            1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178
    };

    private JalaliCalendar() {
    }

    public record JalaliDate(int year, int month, int day) {
    }

    /**
     * Converts a Gregorian date to the Jalali calendar.
     */
    public static JalaliDate toJalali(LocalDate gregorian) {
        if (gregorian == null) {
            throw new IllegalArgumentException("date must not be null");
        }
        return toJalali(
                gregorian.getYear(),
                gregorian.getMonthValue(),
                gregorian.getDayOfMonth()
        );
    }

    public static JalaliDate toJalali(int gy, int gm, int gd) {
        return d2j(g2d(gy, gm, gd));
    }

    /**
     * Converts a Jalali date to the Gregorian calendar.
     */
    public static LocalDate fromJalali(int jy, int jm, int jd) {
        long jdn = j2d(jy, jm, jd);
        long[] g = d2g(jdn);
        return LocalDate.of((int) g[0], (int) g[1], (int) g[2]);
    }

    /**
     * Localized Jalali month names, 1-based (فروردین … اسفند).
     */
    public static String jalaliMonthName(int jalaliMonth) {
        return switch (jalaliMonth) {
            case 1 -> "فروردین";
            case 2 -> "اردیبهشت";
            case 3 -> "خرداد";
            case 4 -> "تیر";
            case 5 -> "مرداد";
            case 6 -> "شهریور";
            case 7 -> "مهر";
            case 8 -> "آبان";
            case 9 -> "آذر";
            case 10 -> "دی";
            case 11 -> "بهمن";
            case 12 -> "اسفند";
            default -> throw new IllegalArgumentException("Invalid Jalali month: " + jalaliMonth);
        };
    }

    /**
     * Formats a Gregorian date as a Jalali date string (yyyy/MM/dd with
     * Latin digits; combine with {@code PersianText} for Persian digits).
     */
    public static String format(LocalDate gregorian) {
        if (gregorian == null) {
            return "";
        }
        JalaliDate jalali = toJalali(gregorian);
        return String.format(
                "%04d/%02d/%02d",
                jalali.year(),
                jalali.month(),
                jalali.day()
        );
    }

    /*
     * ------------------------------------------------------------------
     * jalaali-js internals
     * ------------------------------------------------------------------
     */

    private record JalCal(long leap, long gy, long march) {
    }

    /**
     * Gregorian date to Julian Day number.
     */
    private static long g2d(long gy, long gm, long gd) {

        long d = div((gy + div(gm - 8, 6) + 100100) * 1461, 4)
                + div(153 * mod(gm + 9, 12) + 2, 5)
                + gd
                - 34840408;

        return d - div(div(gy + 100100 + div(gm - 8, 6), 100) * 3, 4) + 752;
    }

    /**
     * Julian Day number to Gregorian date.
     */
    private static long[] d2g(long jdn) {

        long j = 4 * jdn + 139361631;
        j = j + div(div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908;

        long i = div(mod(j, 1461), 4) * 5 + 308;

        long gd = div(mod(i, 153), 5) + 1;
        long gm = mod(div(i, 153), 12) + 1;
        long gy = div(j, 1461) - 100100 + div(8 - gm, 6);

        return new long[]{gy, gm, gd};
    }

    /**
     * Jalali date to Julian Day number (the counterpart of d2j).
     */
    private static long j2d(long jy, long jm, long jd) {
        JalCal r = jalCal(jy);
        return g2d(r.gy(), 3, r.march())
                + (jm - 1) * 31
                - div(jm, 7) * (jm - 7)
                + jd
                - 1;
    }

    /**
     * Julian Day number to Jalali date.
     */
    private static JalaliDate d2j(long jdn) {

        long gy = d2g(jdn)[0];
        long jy = gy - 621;
        JalCal r = jalCal(jy);
        long jdn1f = g2d(r.gy(), 3, r.march());

        // Days since Farvardin 1.
        long k = jdn - jdn1f;

        if (k >= 0) {
            if (k <= 185) {
                // The first six months have 31 days each.
                return new JalaliDate(
                        (int) jy,
                        (int) (1 + div(k, 31)),
                        (int) (mod(k, 31) + 1)
                );
            }
            // The remaining months have 30 days each.
            k -= 186;
        } else {
            // The date falls in the previous Jalali year.
            jy -= 1;
            k += 179;
            if (r.leap() == 1) {
                k += 1;
            }
        }

        return new JalaliDate(
                (int) jy,
                (int) (7 + div(k, 30)),
                (int) (mod(k, 30) + 1)
        );
    }

    /**
     * Leap-cycle state of a Jalali year plus the Gregorian March day on
     * which Farvardin 1 falls.
     */
    private static JalCal jalCal(long jy) {

        if (jy < MIN_YEAR || jy > MAX_YEAR) {
            throw new IllegalArgumentException("Invalid Jalali year: " + jy);
        }

        long gy = jy + 621;
        long leapJ = -14;
        long jp = BREAKS[0];
        long jump = 0;

        // Find the limiting years for the Jalali year jy.
        for (int i = 1; i < BREAKS.length; i++) {
            long jm = BREAKS[i];
            jump = jm - jp;
            if (jy < jm) {
                break;
            }
            leapJ = leapJ + div(jump, 33) * 8 + div(mod(jump, 33), 4);
            jp = jm;
        }

        long n = jy - jp;

        // Persian-calendar leap years from AD 621 to the start of jy.
        leapJ = leapJ + div(n, 33) * 8 + div(mod(n, 33) + 3, 4);

        if (mod(jump, 33) == 4 && jump - n == 4) {
            leapJ += 1;
        }

        // Same count for the Gregorian calendar up to year gy.
        long leapG = div(gy, 4) - div((div(gy, 100) + 1) * 3, 4) - 150;

        // Gregorian March day of Farvardin 1.
        long march = 20 + leapJ - leapG;

        return new JalCal(leapFromCycle(jump, n), gy, march);
    }

    /**
     * Years since the last leap year (0 means the year itself is leap).
     */
    private static long leapFromCycle(long jump, long n) {

        long adjusted = n;

        if (jump - n < 6) {
            adjusted = n - jump + div(jump + 4, 33) * 33;
        }

        long leap = mod(mod(adjusted + 1, 33) - 1, 4);

        if (leap == -1) {
            leap = 4;
        }

        return leap;
    }

    /**
     * Integer division truncating toward zero (JS {@code ~~(a / b)}).
     */
    private static long div(long a, long b) {
        return a / b;
    }

    /**
     * Truncated remainder, sign of the dividend (JS {@code a - ~~(a/b)*b}).
     */
    private static long mod(long a, long b) {
        return a % b;
    }
}
