package ir.dentaldesk.util;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class PersianDigitsTest {

    @Test
    void convertsPersianDigitsToEnglish() {

        assertThat(PersianDigits.toEnglish("REC-۰۰۰۱۲۳"))
                .isEqualTo("REC-000123");

        assertThat(PersianDigits.toEnglish("۱۲۳۴۵۶۷۸۹۰"))
                .isEqualTo("1234567890");
    }

    @Test
    void convertsArabicIndicDigitsToEnglish() {

        assertThat(PersianDigits.toEnglish("١٢٣"))
                .isEqualTo("123");

        assertThat(PersianDigits.toEnglish("٤٥٦"))
                .isEqualTo("456");
    }

    @Test
    void leavesNonDigitCharactersUntouched() {

        assertThat(PersianDigits.toEnglish("REC-000123"))
                .isEqualTo("REC-000123");

        assertThat(PersianDigits.toEnglish("رزرو ۲ جلسه"))
                .isEqualTo("رزرو 2 جلسه");
    }

    @Test
    void handlesNullAndEmpty() {

        assertThat(PersianDigits.toEnglish(null)).isNull();
        assertThat(PersianDigits.toEnglish("")).isEmpty();
    }

    @Test
    void mixedScriptsNormalizeInOnePass() {

        assertThat(PersianDigits.toEnglish("پرونده-۱۲٣۴"))
                .isEqualTo("پرونده-1234");
    }
}
