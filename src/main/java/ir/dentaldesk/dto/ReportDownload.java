package ir.dentaldesk.dto;

import lombok.Value;

/**
 * A generated downloadable report: the PDF bytes plus the
 * client-friendly file name identifying the report type and the
 * patient / session it belongs to.
 */
@Value
public class ReportDownload {

    byte[] content;

    String fileName;

    public static ReportDownload of(byte[] content, String fileName) {
        return new ReportDownload(content, fileName);
    }
}
