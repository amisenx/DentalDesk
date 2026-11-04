package ir.dentaldesk.service;

import ir.dentaldesk.dto.ReportDownload;

public interface ReportService {

    /**
     * Comprehensive medical record report of one patient: identity,
     * medical and dental history, every treatment session with its
     * treated teeth, and the financial summary.
     */
    ReportDownload generatePatientRecordReport(Long patientId);

    /**
     * Comprehensive report of one treatment session: patient identity
     * and medical/dental summary, session details, every treated tooth
     * with its description and notes, all before/after images grouped
     * by tooth and stage, and the session + record financials.
     */
    ReportDownload generateSessionReport(Long sessionId);
}
