package ir.dentaldesk.report;

import ir.dentaldesk.model.enumeration.Gender;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;

import static org.assertj.core.api.Assertions.assertThat;

class PersianTextTest {

    @Test
    void digitsConvertsLatinToPersian() {

        assertThat(PersianText.digits("1404/07/02")).isEqualTo("۱۴۰۴/۰۷/۰۲");
        assertThat(PersianText.digits("09123334444")).isEqualTo("۰۹۱۲۳۳۳۴۴۴۴");
        assertThat(PersianText.digits("abc")).isEqualTo("abc");
        assertThat(PersianText.digits(null)).isEqualTo("—");
    }

    @Test
    void moneyStripsUselessZerosAndPersianizes() {

        assertThat(PersianText.money(BigDecimal.valueOf(1500000))).isEqualTo("۱۵۰۰۰۰۰");
        assertThat(PersianText.money(new BigDecimal("1500000.00"))).isEqualTo("۱۵۰۰۰۰۰");
        assertThat(PersianText.money(new BigDecimal("12.50"))).isEqualTo("۱۲.۵");
        assertThat(PersianText.money(null)).isEqualTo("—");
    }

    @Test
    void dateRendersJalaliWithPersianDigits() {

        assertThat(PersianText.date(LocalDate.of(2025, 9, 24))).isEqualTo("۱۴۰۴/۰۷/۰۲");
        assertThat(PersianText.date(null)).isEqualTo("—");
    }

    @Test
    void dateTimeIncludesTime() {

        String result = PersianText.dateTime(
                LocalDateTime.of(LocalDate.of(2025, 9, 24), LocalTime.of(10, 30)));

        assertThat(result).isEqualTo("۱۴۰۴/۰۷/۰۲ ۱۰:۳۰");
    }

    @Test
    void yesNoAndGenderHavePersianLabels() {

        assertThat(PersianText.yesNo(true)).isEqualTo("بله");
        assertThat(PersianText.yesNo(false)).isEqualTo("خیر");
        assertThat(PersianText.yesNo(null)).isEqualTo("—");

        assertThat(PersianText.gender(Gender.FEMALE)).isEqualTo("خانم");
        assertThat(PersianText.gender(Gender.MALE)).isEqualTo("آقا");
        assertThat(PersianText.gender(null)).isEqualTo("—");
    }

    @Test
    void orDashReplacesMissingValues() {

        assertThat(PersianText.orDash("متن")).isEqualTo("متن");
        assertThat(PersianText.orDash("")).isEqualTo("—");
        assertThat(PersianText.orDash(null)).isEqualTo("—");
    }

    @Test
    void quadrantHasPersianLabel() {

        assertThat(PersianText.quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT))
                .isEqualTo("بالا راست");
        assertThat(PersianText.quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_LEFT))
                .isEqualTo("بالا چپ");
        assertThat(PersianText.quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_RIGHT))
                .isEqualTo("پایین راست");
        assertThat(PersianText.quadrant(ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_LEFT))
                .isEqualTo("پایین چپ");
        assertThat(PersianText.quadrant(null)).isEqualTo("—");
    }

    @Test
    void toothLabelCombinesQuadrantAndPersianNumber() {

        assertThat(PersianText.toothLabel(
                ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, 3))
                .isEqualTo("بالا راست ۳");

        assertThat(PersianText.toothLabel(
                ir.dentaldesk.model.enumeration.ToothQuadrant.LOWER_LEFT, 8))
                .isEqualTo("پایین چپ ۸");

        assertThat(PersianText.toothLabel(null, 3)).isEqualTo("—");
        assertThat(PersianText.toothLabel(
                ir.dentaldesk.model.enumeration.ToothQuadrant.UPPER_RIGHT, null))
                .isEqualTo("—");
    }

    @Test
    void sessionStatusHasPersianLabel() {

        assertThat(PersianText.status(
                ir.dentaldesk.model.enumeration.TreatmentSessionStatus.SCHEDULED))
                .isEqualTo("زمان‌بندی‌شده");
        assertThat(PersianText.status(
                ir.dentaldesk.model.enumeration.TreatmentSessionStatus.COMPLETED))
                .isEqualTo("انجام‌شده");
        assertThat(PersianText.status(
                ir.dentaldesk.model.enumeration.TreatmentSessionStatus.CANCELLED))
                .isEqualTo("لغو شده");
        assertThat(PersianText.status(
                ir.dentaldesk.model.enumeration.TreatmentSessionStatus.NO_SHOW))
                .isEqualTo("عدم حضور");
        assertThat(PersianText.status(null)).isEqualTo("—");
    }
}
