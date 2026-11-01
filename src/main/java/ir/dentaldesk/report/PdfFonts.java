package ir.dentaldesk.report;

import com.lowagie.text.DocumentException;
import com.lowagie.text.Font;
import com.lowagie.text.pdf.BaseFont;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.awt.Color;
import java.io.IOException;
import java.io.InputStream;

/**
 * Loads the embedded Vazirmatn font (which covers Arabic presentation
 * forms) so that OpenPDF can render and shape Persian text in reports.
 */
@Component
@Slf4j
public class PdfFonts {

    private static final String REGULAR_RESOURCE = "/fonts/Vazirmatn-Regular.ttf";
    private static final String BOLD_RESOURCE = "/fonts/Vazirmatn-Bold.ttf";

    /** Primary text / headings. */
    private static final Color INK = new Color(0x2B, 0x2B, 0x2B); // #2B2B2B

    /** Secondary / subdued text (captions, footer, contact line). */
    private static final Color INK_SOFT = new Color(0x66, 0x66, 0x66); // #666666

    private BaseFont regularFont;
    private BaseFont boldFont;

    @PostConstruct
    void loadFonts() {

        try {
            regularFont = loadFont(REGULAR_RESOURCE);
            boldFont = loadFont(BOLD_RESOURCE);
        } catch (IOException | DocumentException ex) {
            log.error("Could not load embedded report fonts; PDFs will not render Persian text", ex);
            throw new IllegalStateException("Embedded report fonts are missing", ex);
        }
    }

    public Font regular(float size) {
        return new Font(regularFont, size, Font.NORMAL, INK);
    }

    public Font bold(float size) {
        return new Font(boldFont, size, Font.NORMAL, INK);
    }

    /**
     * Subdued variant for secondary text: same Vazirmatn regular face
     * and style, only the color differs.
     */
    public Font muted(float size) {
        return new Font(regularFont, size, Font.NORMAL, INK_SOFT);
    }

    private BaseFont loadFont(String resource) throws IOException, DocumentException {

        try (InputStream stream = PdfFonts.class.getResourceAsStream(resource)) {

            if (stream == null) {
                throw new IOException("Font resource not found on the classpath: " + resource);
            }

            byte[] fontBytes = stream.readAllBytes();

            return BaseFont.createFont(
                    resource,
                    BaseFont.IDENTITY_H,
                    true,
                    false,
                    fontBytes,
                    null
            );
        }
    }
}
