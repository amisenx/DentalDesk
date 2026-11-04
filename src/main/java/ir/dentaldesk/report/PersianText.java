package ir.dentaldesk.report;

import ir.dentaldesk.model.enumeration.Gender;
import ir.dentaldesk.util.JalaliCalendar;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Presentation helpers for Persian text inside generated PDFs:
 * Persian digits, Jalali dates, money amounts and boolean labels.
 */
public final class PersianText {

    private static final String[] PERSIAN_DIGITS =
            {"۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"};

    private static final DateTimeFormatter TIME_FORMATTER =
            DateTimeFormatter.ofPattern("HH:mm");

    private static final String MISSING_VALUE = "—";

    private PersianText() {
    }

    /**
     * Replaces Latin digits with Persian digits.
     */
    public static String digits(String value) {

        if (value == null) {
            return MISSING_VALUE;
        }

        StringBuilder result = new StringBuilder(value.length());

        for (char c : value.toCharArray()) {
            if (c >= '0' && c <= '9') {
                result.append(PERSIAN_DIGITS[c - '0']);
            } else {
                result.append(c);
            }
        }

        return result.toString();
    }

    /**
     * Formats an amount with Persian digits and no useless trailing
     * zeros (typical for money fields rendered in reports).
     */
    public static String money(BigDecimal amount) {

        if (amount == null) {
            return MISSING_VALUE;
        }

        return digits(
                amount.stripTrailingZeros().toPlainString()
        );
    }

    public static String date(LocalDate date) {

        if (date == null) {
            return MISSING_VALUE;
        }

        return digits(JalaliCalendar.format(date));
    }

    public static String dateTime(LocalDateTime dateTime) {

        if (dateTime == null) {
            return MISSING_VALUE;
        }

        return digits(JalaliCalendar.format(dateTime.toLocalDate()))
                + " "
                + digits(dateTime.format(TIME_FORMATTER));
    }

    public static String yesNo(Boolean value) {

        if (value == null) {
            return MISSING_VALUE;
        }

        return value ? "بله" : "خیر";
    }

    public static String gender(Gender gender) {

        if (gender == null) {
            return MISSING_VALUE;
        }

        return switch (gender) {
            case FEMALE -> "خانم";
            case MALE -> "آقا";
        };
    }

    public static String orDash(String value) {
        return (value == null || value.isBlank())
                ? MISSING_VALUE
                : value;
    }

    /**
     * Persian label of a mouth quadrant.
     */
    public static String quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant quadrant) {

        if (quadrant == null) {
            return MISSING_VALUE;
        }

        return switch (quadrant) {
            case UPPER_RIGHT -> "بالا راست";
            case UPPER_LEFT -> "بالا چپ";
            case LOWER_RIGHT -> "پایین راست";
            case LOWER_LEFT -> "پایین چپ";
        };
    }

    /**
     * Full tooth label: quadrant plus number, e.g. «بالا راست ۳».
     */
    public static String toothLabel(
            ir.dentaldesk.model.enumeration.ToothQuadrant quadrant,
            Integer toothNumber
    ) {

        if (quadrant == null || toothNumber == null) {
            return MISSING_VALUE;
        }

        return quadrant(quadrant) + " " + digits(String.valueOf(toothNumber));
    }

    /**
     * Persian label of a session's workflow state.
     */
    public static String status(
            ir.dentaldesk.model.enumeration.TreatmentSessionStatus status
    ) {

        if (status == null) {
            return MISSING_VALUE;
        }

        return switch (status) {
            case SCHEDULED -> "زمان‌بندی‌شده";
            case IN_PROGRESS -> "در حال انجام";
            case COMPLETED -> "انجام‌شده";
            case CANCELLED -> "لغو شده";
            case NO_SHOW -> "عدم حضور";
        };
    }
}
