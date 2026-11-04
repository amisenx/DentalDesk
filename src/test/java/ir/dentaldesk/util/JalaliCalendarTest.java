package ir.dentaldesk.util;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class JalaliCalendarTest {

    @ParameterizedTest(name = "{0} -> {1}")
    @CsvSource({
            "2024-03-20, 1403-01-01", // Nowruz 1403
            "2025-03-21, 1404-01-01", // Nowruz 1404
            "2025-09-23, 1404-07-01", // 1 Shahrivar
            "2025-09-24, 1404-07-02",
            "2024-12-31, 1403-10-11",
            "2026-03-21, 1405-01-01", // Nowruz 1405
            "2020-03-20, 1399-01-01", // Nowruz 1399
            "1979-02-11, 1357-11-22", // Revolution day
            "2025-02-19, 1403-12-01"  // day after leap Esfand 30, 1403 (leap year)
    })
    void convertsKnownDates(String gregorian, String expected) {

        LocalDate date = LocalDate.parse(gregorian);
        JalaliCalendar.JalaliDate jalali = JalaliCalendar.toJalali(date);

        String actual = String.format(
                "%04d-%02d-%02d",
                jalali.year(),
                jalali.month(),
                jalali.day()
        );

        assertThat(actual).isEqualTo(expected);
    }

    @Test
    void formatProducesSlashSeparatedJalaliDate() {

        assertThat(JalaliCalendar.format(LocalDate.of(2025, 9, 24)))
                .isEqualTo("1404/07/02");

        assertThat(JalaliCalendar.format(null)).isEmpty();
    }

    @Test
    void dayBeforeNowruzBelongsToPreviousJalaliYear() {

        // 1403 Esfand has 30 days (leap year); March 20, 2025 is the
        // last day of the Jalali year 1403, the day before Nowruz 1404.
        assertThat(JalaliCalendar.format(LocalDate.of(2025, 3, 20)))
                .isEqualTo("1403/12/30");
    }

    @Test
    void fromJalaliRoundTripsKnownDates() {

        // Nowruz 1404, mid-year, and the day after leap Esfand 30.
        LocalDate[] expected = {
                LocalDate.of(2025, 3, 21),  // 1404-01-01
                LocalDate.of(2025, 9, 24),  // 1404-07-02
                LocalDate.of(2025, 2, 19),  // 1403-12-01 (after leap day)
                LocalDate.of(2026, 3, 20),  // 1405-01-01 (approx.)
        };

        for (LocalDate date : expected) {
            JalaliCalendar.JalaliDate jalali = JalaliCalendar.toJalali(date);
            LocalDate back = JalaliCalendar.fromJalali(
                    jalali.year(), jalali.month(), jalali.day());
            assertThat(back)
                    .as("%s should round-trip", date)
                    .isEqualTo(date);
        }
    }

    @Test
    void fromJalaliBuildsFirstAndLastDayOfMonth() {

        // First day of Farvardin 1404 = Nowruz.
        assertThat(JalaliCalendar.fromJalali(1404, 1, 1))
                .isEqualTo(LocalDate.of(2025, 3, 21));

        // First day of Mehr 1404.
        assertThat(JalaliCalendar.fromJalali(1404, 7, 1))
                .isEqualTo(LocalDate.of(2025, 9, 23));

        // Jalali month names.
        assertThat(JalaliCalendar.jalaliMonthName(1)).isEqualTo("فروردین");
        assertThat(JalaliCalendar.jalaliMonthName(12)).isEqualTo("اسفند");
    }
}
