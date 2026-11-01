package ir.dentaldesk.util;

/**
 * Converts Persian (۰–۹) and Arabic-Indic (٠–٩) digits to their ASCII
 * equivalents, leaving every other character untouched.
 *
 * <p>Used to normalize user-entered identifiers — record numbers in
 * particular — so that what lands in the database is always plain
 * English digits, regardless of the keyboard layout the user typed
 * with.</p>
 */
public final class PersianDigits {

    private static final char PERSIAN_ZERO = '\u06F0'; // ۰
    private static final char ARABIC_ZERO = '\u0660';  // ٠

    private PersianDigits() {
    }

    /**
     * Returns {@code text} with every Persian/Arabic digit replaced by
     * the matching ASCII digit. Null passes through unchanged.
     */
    public static String toEnglish(String text) {

        if (text == null || text.isEmpty()) {
            return text;
        }

        StringBuilder out = new StringBuilder(text.length());

        for (int i = 0; i < text.length(); i++) {

            char c = text.charAt(i);

            if (c >= PERSIAN_ZERO && c <= PERSIAN_ZERO + 9) {
                out.append((char) ('0' + (c - PERSIAN_ZERO)));
            } else if (c >= ARABIC_ZERO && c <= ARABIC_ZERO + 9) {
                out.append((char) ('0' + (c - ARABIC_ZERO)));
            } else {
                out.append(c);
            }
        }

        return out.toString();
    }
}
