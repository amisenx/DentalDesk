package ir.dentaldesk.util;

import ir.dentaldesk.model.enumeration.ToothQuadrant;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class ToothLabelParserTest {

    @ParameterizedTest(name = "\"{0}\" parses")
    @CsvSource({
            "'36', LOWER_LEFT, 6",
            "'11', UPPER_RIGHT, 1",
            "'48', LOWER_RIGHT, 8",
            "'۲۴', UPPER_LEFT, 4",
            "'21 23', UPPER_LEFT, 1; 3",
    })
    void parsesFdiTokens(String text, ToothQuadrant expectedQuadrant, String expectedNumbers) {

        List<ToothLabelParser.ParsedTooth> parsed = ToothLabelParser.parse(text);

        assertThat(parsed).isNotNull();
        String[] numbers = expectedNumbers.split("; ");
        assertThat(parsed).hasSize(numbers.length);
        assertThat(parsed.get(0).quadrant()).isEqualTo(expectedQuadrant);
        assertThat(parsed.get(0).toothNumber()).isEqualTo(Integer.parseInt(numbers[0].strip()));
    }

    @Test
    void parsesPersianSeparatedListsAndDeduplicates() {

        List<ToothLabelParser.ParsedTooth> parsed =
                ToothLabelParser.parse("۱۶، ۲۶؛ 36 46, 16");

        assertThat(parsed).isNotNull();
        assertThat(parsed).hasSize(4);
        assertThat(parsed)
                .containsExactly(
                        new ToothLabelParser.ParsedTooth(ToothQuadrant.UPPER_RIGHT, 6),
                        new ToothLabelParser.ParsedTooth(ToothQuadrant.UPPER_LEFT, 6),
                        new ToothLabelParser.ParsedTooth(ToothQuadrant.LOWER_LEFT, 6),
                        new ToothLabelParser.ParsedTooth(ToothQuadrant.LOWER_RIGHT, 6));
    }

    @ParameterizedTest(name = "\"{0}\" is ambiguous")
    @ValueSource(strings = {
            "9",          // invalid quadrant digit
            "19",         // quadrant 1, tooth 9
            "50",         // invalid quadrant
            "5",          // one digit — no quadrant information
            "3rd molar",  // free text
            "36, دندان عقل", // one valid + one invalid token
    })
    void ambiguousValuesAreRejectedAsAWhole(String text) {
        assertThat(ToothLabelParser.parse(text)).isNull();
    }

    @ParameterizedTest
    @NullAndEmptySource
    @ValueSource(strings = {" ", "،،،"})
    void blankValuesAreRejected(String text) {
        assertThat(ToothLabelParser.parse(text)).isNull();
    }
}
