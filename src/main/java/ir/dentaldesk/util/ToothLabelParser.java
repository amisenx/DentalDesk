package ir.dentaldesk.util;

import ir.dentaldesk.model.enumeration.ToothQuadrant;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Parses legacy free-text "treated teeth" values so they can be
 * migrated into the normalized quadrant/tooth-number model.
 * <p>
 * Only unambiguous notations are accepted: FDI two-digit tokens
 * (11–48), where the first digit is the quadrant (1 upper right,
 * 2 upper left, 3 lower left, 4 lower right — the patient's
 * perspective) and the second digit the tooth number 1–8. Persian
 * digits and the usual separators are normalized first. If a single
 * token cannot be parsed, the whole value is declared ambiguous and
 * must stay in its legacy field for manual review — no partial
 * migration is performed for clinical data.
 */
public final class ToothLabelParser {

    private ToothLabelParser() {
    }

    /**
     * A parsed tooth: quadrant plus 1–8 tooth number.
     */
    public record ParsedTooth(ToothQuadrant quadrant, int toothNumber) {
    }

    /**
     * Returns the parsed teeth, or {@code null} when the value cannot
     * be migrated unambiguously.
     */
    public static List<ParsedTooth> parse(String legacyText) {

        if (legacyText == null || legacyText.isBlank()) {
            return null;
        }

        String normalized = normalizeDigits(legacyText.trim());
        String[] tokens = normalized.split("[،,؛;\\s\\-_/]+");

        Set<ParsedTooth> teeth = new LinkedHashSet<>();

        for (String token : tokens) {

            String candidate = token.strip();
            if (candidate.isEmpty()) {
                continue;
            }

            ParsedTooth tooth = parseToken(candidate);
            if (tooth == null) {
                return null; // ambiguous — keep the legacy value as a whole
            }

            teeth.add(tooth);
        }

        return teeth.isEmpty() ? null : new ArrayList<>(teeth);
    }

    private static ParsedTooth parseToken(String token) {

        if (token.length() != 2) {
            return null;
        }

        char quadrantDigit = token.charAt(0);
        char toothDigit = token.charAt(1);

        if (quadrantDigit < '1' || quadrantDigit > '4') {
            return null;
        }

        if (toothDigit < '1' || toothDigit > '8') {
            return null;
        }

        ToothQuadrant quadrant = switch (quadrantDigit) {
            case '1' -> ToothQuadrant.UPPER_RIGHT;
            case '2' -> ToothQuadrant.UPPER_LEFT;
            case '3' -> ToothQuadrant.LOWER_LEFT;
            default -> ToothQuadrant.LOWER_RIGHT;
        };

        return new ParsedTooth(quadrant, toothDigit - '0');
    }

    private static String normalizeDigits(String value) {

        StringBuilder result = new StringBuilder(value.length());

        for (char c : value.toCharArray()) {

            if (c >= '۰' && c <= '۹') {
                result.append((char) ('0' + (c - '۰')));
            } else if (c >= '٠' && c <= '٩') {
                result.append((char) ('0' + (c - '٠')));
            } else {
                result.append(c);
            }
        }

        return result.toString();
    }
}
