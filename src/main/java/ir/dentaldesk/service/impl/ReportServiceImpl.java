package ir.dentaldesk.service.impl;

import com.lowagie.text.Document;
import com.lowagie.text.DocumentException;
import com.lowagie.text.Element;
import com.lowagie.text.Font;
import com.lowagie.text.Image;
import com.lowagie.text.PageSize;
import com.lowagie.text.Paragraph;
import com.lowagie.text.Rectangle;
import com.lowagie.text.pdf.PdfContentByte;
import com.lowagie.text.pdf.PdfPCell;
import com.lowagie.text.pdf.PdfPTable;
import com.lowagie.text.pdf.PdfPageEventHelper;
import com.lowagie.text.pdf.PdfWriter;
import ir.dentaldesk.dto.ReportDownload;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.Attachment;
import ir.dentaldesk.model.ClinicSetting;
import ir.dentaldesk.model.DentalRecord;
import ir.dentaldesk.model.Patient;
import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.model.TreatmentSessionTooth;
import ir.dentaldesk.model.enumeration.ToothImageStage;
import ir.dentaldesk.report.PdfFonts;
import ir.dentaldesk.report.PersianText;
import ir.dentaldesk.repository.ClinicSettingRepository;
import ir.dentaldesk.repository.PatientRepository;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.service.ReportService;
import ir.dentaldesk.storage.AttachmentFileStore;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
@Slf4j
public class ReportServiceImpl implements ReportService {

    /** Warm taupe band behind section banners, header bars and label cells. */
    private static final Color BANNER_TAUPE = new Color(0xE4, 0xDF, 0xDA); // #E4DFDA

    /** Soft taupe borders, lines and dividers of the report's tables. */
    private static final Color BORDER_TAUPE = new Color(0xC8, 0xC2, 0xBC); // #C8C2BC

    /** Darker taupe frame of outlined boxes (tooth image cells / stamps). */
    private static final Color STAMP_FRAME = new Color(0xA8, 0xA2, 0x9D); // #A8A29D

    /**
     * Full-page background of every report page: plain white, painted
     * below the content so the taupe banners and boxes stand out on it.
     */
    private static final Color PAGE_BACKGROUND = Color.WHITE; // #FFFFFF

    private final PatientRepository patientRepository;
    private final TreatmentSessionRepository treatmentSessionRepository;
    private final ClinicSettingRepository clinicSettingRepository;
    private final AttachmentFileStore fileStore;
    private final PdfFonts pdfFonts;

    /*
     * ------------------------------------------------------------------
     * Patient medical record report
     * ------------------------------------------------------------------
     */

    @Override
    @Transactional(readOnly = true)
    public ReportDownload generatePatientRecordReport(Long patientId) {

        Patient patient = findPatient(patientId);

        DentalRecord record = patient.getDentalRecord();
        if (record == null) {
            throw new BusinessException("dental.record.not.found");
        }

        List<TreatmentSession> sessions = treatmentSessionRepository
                .findByDentalRecordIdAndIsDeletedFalseOrderBySessionNumberAsc(record.getId());

        byte[] content = renderPatientRecordReport(patient, record, sessions);

        return ReportDownload.of(
                content,
                "گزارش پرونده " + PersianText.orDash(record.getRecordNumber()) + ".pdf"
        );
    }

    private byte[] renderPatientRecordReport(
            Patient patient,
            DentalRecord record,
            List<TreatmentSession> sessions
    ) {
        return render(document -> {
            clinicHeader(document);
            title(document, "گزارش پرونده پزشکی بیمار");

            section(document, "مشخصات بیمار");
            PdfPTable patientTable = table(2);
            row(patientTable, "نام و نام خانوادگی", patient.getFullName());
            row(patientTable, "شماره پرونده", PersianText.orDash(record.getRecordNumber()));
            row(patientTable, "شماره موبایل", PersianText.orDash(patient.getMobileNumber()));
            row(patientTable, "کد ملی", PersianText.orDash(patient.getNationalCode()));
            row(patientTable, "تاریخ تولد", PersianText.date(patient.getBirthDate()));
            row(patientTable, "جنسیت", PersianText.gender(patient.getGender()));
            row(patientTable, "وضعیت تأهل", married(patient.getIsMarried()));
            row(patientTable, "شغل", PersianText.orDash(patient.getOccupation()));
            row(patientTable, "مخاطب اضطراری", PersianText.orDash(patient.getEmergencyContactName()));
            row(patientTable, "تلفن مخاطب اضطراری", PersianText.orDash(patient.getEmergencyContactPhone()));
            row(patientTable, "آدرس", PersianText.orDash(patient.getAddress()));
            row(patientTable, "توضیحات", PersianText.orDash(patient.getDescription()));
            document.add(patientTable);

            appendMedicalHistory(document, record);
            appendDentalHistory(document, record);

            if (!sessions.isEmpty()) {
                section(document, "جلسات درمان");
                for (TreatmentSession session : sessions) {
                    appendSessionBlock(document, session);
                }
            }

            appendFinancialSummary(document, record);

            footer(document, "تاریخ چاپ");
        });
    }

    /*
     * ------------------------------------------------------------------
     * Treatment session report
     * ------------------------------------------------------------------
     */

    @Override
    @Transactional(readOnly = true)
    public ReportDownload generateSessionReport(Long sessionId) {

        TreatmentSession session = treatmentSessionRepository
                .findByIdAndIsDeletedFalse(sessionId)
                .orElseThrow(() -> new BusinessException("treatment.session.not.found"));

        DentalRecord record = session.getDentalRecord();
        Patient patient = record.getPatient();

        byte[] content = renderSessionReport(session, record, patient);

        String number = record.getRecordNumber() == null
                ? String.valueOf(patient.getId())
                : record.getRecordNumber();

        return ReportDownload.of(
                content,
                "گزارش جلسه " + PersianText.digits(String.valueOf(session.getSessionNumber()))
                        + " پرونده " + PersianText.orDash(number) + ".pdf"
        );
    }

    private byte[] renderSessionReport(
            TreatmentSession session,
            DentalRecord record,
            Patient patient
    ) {
        return render(document -> {
            clinicHeader(document);
            title(document, "گزارش جلسه درمان");

            section(document, "مشخصات بیمار");
            PdfPTable patientTable = table(2);
            row(patientTable, "نام و نام خانوادگی", patient.getFullName());
            row(patientTable, "شماره پرونده", PersianText.orDash(record.getRecordNumber()));
            row(patientTable, "شماره موبایل", PersianText.orDash(patient.getMobileNumber()));
            row(patientTable, "کد ملی", PersianText.orDash(patient.getNationalCode()));
            row(patientTable, "تاریخ تولد", PersianText.date(patient.getBirthDate()));
            row(patientTable, "جنسیت", PersianText.gender(patient.getGender()));
            document.add(patientTable);

            appendMedicalHistory(document, record);
            appendDentalHistory(document, record);

            section(document, "اطلاعات جلسه درمان");
            PdfPTable sessionTable = table(2);
            row(sessionTable, "شماره جلسه",
                    PersianText.digits(String.valueOf(session.getSessionNumber())));
            row(sessionTable, "وضعیت جلسه", PersianText.status(session.getStatus()));
            row(sessionTable, "تاریخ و ساعت درمان",
                    PersianText.dateTime(session.getTreatmentDate()));
            row(sessionTable, "شکایت اصلی", PersianText.orDash(session.getChiefComplaint()));
            row(sessionTable, "شرح درمان", PersianText.orDash(session.getTreatmentDescription()));
            row(sessionTable, "یادداشت دندانپزشک", PersianText.orDash(session.getDoctorNotes()));
            document.add(sessionTable);

            appendToothTable(document, session);
            appendSessionImages(document, session);

            section(document, "اطلاعات مالی");
            PdfPTable financeTable = table(2);
            row(financeTable, "هزینه جلسه", PersianText.money(session.getSessionCost()));
            row(financeTable, "پرداختی این جلسه", PersianText.money(session.getPaidAmount()));
            row(financeTable, "مانده این جلسه", PersianText.money(session.getRemainingAmount()));
            row(financeTable, "هزینه کل پرونده", PersianText.money(record.getTotalCost()));
            row(financeTable, "کل پرداختی پرونده", PersianText.money(record.getTotalPaid()));
            row(financeTable, "مانده بدهی پرونده", PersianText.money(record.getTotalDebt()));
            document.add(financeTable);

            footer(document, "تاریخ چاپ");
        });
    }

    /*
     * ------------------------------------------------------------------
     * Shared sections
     * ------------------------------------------------------------------
     */

    private void appendMedicalHistory(Document document, DentalRecord record)
            throws DocumentException {

        section(document, "سابقه پزشکی");
        PdfPTable medicalTable = table(2);
        row(medicalTable, "حساسیت دارویی", PersianText.yesNo(record.getHasDrugAllergy()));
        row(medicalTable, "توضیح حساسیت دارویی", PersianText.orDash(record.getDrugAllergyDescription()));
        row(medicalTable, "حساسیت غذایی", PersianText.yesNo(record.getHasFoodAllergy()));
        row(medicalTable, "توضیح حساسیت غذایی", PersianText.orDash(record.getFoodAllergyDescription()));
        row(medicalTable, "بیماری قلبی", PersianText.yesNo(record.getHeartDisease()));
        row(medicalTable, "فشار خون بالا", PersianText.yesNo(record.getHighBloodPressure()));
        row(medicalTable, "دیابت", PersianText.yesNo(record.getDiabetes()));
        row(medicalTable, "هپاتیت", PersianText.yesNo(record.getHepatitis()));
        row(medicalTable, "HIV", PersianText.yesNo(record.getHiv()));
        row(medicalTable, "بیماری تیروئید", PersianText.yesNo(record.getThyroidDisease()));
        row(medicalTable, "اختلال خونریزی", PersianText.yesNo(record.getBleedingDisorder()));
        row(medicalTable, "بیماری کلیوی", PersianText.yesNo(record.getKidneyDisease()));
        row(medicalTable, "بارداری", PersianText.yesNo(record.getPregnancy()));
        row(medicalTable, "مصرف سیگار", PersianText.yesNo(record.getSmoker()));
        row(medicalTable, "سابقه جراحی", PersianText.yesNo(record.getPreviousSurgery()));
        row(medicalTable, "بیماری‌های خاص", PersianText.orDash(record.getSpecialDisease()));
        row(medicalTable, "داروهای مصرفی", PersianText.orDash(record.getCurrentMedication()));
        row(medicalTable, "یادداشت‌های پزشکی", PersianText.orDash(record.getMedicalNotes()));
        document.add(medicalTable);
    }

    private void appendDentalHistory(Document document, DentalRecord record)
            throws DocumentException {

        section(document, "سابقه دندانپزشکی");
        PdfPTable dentalTable = table(2);
        row(dentalTable, "ارتودنسی", PersianText.yesNo(record.getOrthodonticHistory()));
        row(dentalTable, "ایمپلنت", PersianText.yesNo(record.getImplantHistory()));
        row(dentalTable, "پروتز دندانی", PersianText.yesNo(record.getProsthesisHistory()));
        row(dentalTable, "جرم‌گیری", PersianText.yesNo(record.getScalingHistory()));
        row(dentalTable, "درمان ریشه", PersianText.yesNo(record.getRootCanalHistory()));
        row(dentalTable, "جراحی لثه", PersianText.yesNo(record.getGumSurgeryHistory()));
        row(dentalTable, "مشکل مفصل فک", PersianText.yesNo(record.getJawJointProblem()));
        row(dentalTable, "دندان قروچه", PersianText.yesNo(record.getTeethGrinding()));
        row(dentalTable, "سایر سوابق", PersianText.orDash(record.getOtherDentalHistory()));
        row(dentalTable, "شکایت اصلی", PersianText.orDash(record.getChiefComplaint()));
        row(dentalTable, "متن رضایت‌نامه", PersianText.orDash(record.getConsentText()));
        row(dentalTable, "تاریخ رضایت‌نامه", PersianText.date(record.getConsentDate()));
        document.add(dentalTable);
    }

    private void appendSessionBlock(Document document, TreatmentSession session)
            throws DocumentException {

        PdfPTable block = table(2, 34, 66);
        PdfPCell header = cell(
                "جلسه "
                        + PersianText.digits(String.valueOf(session.getSessionNumber()))
                        + " — "
                        + PersianText.dateTime(session.getTreatmentDate()),
                pdfFonts.bold(10)
        );
        header.setColspan(2);
        header.setBackgroundColor(BANNER_TAUPE);
        block.addCell(header);

        row(block, "شکایت اصلی", PersianText.orDash(session.getChiefComplaint()));
        row(block, "وضعیت جلسه", PersianText.status(session.getStatus()));
        row(block, "شرح درمان", PersianText.orDash(session.getTreatmentDescription()));
        row(block, "یادداشت دندانپزشک", PersianText.orDash(session.getDoctorNotes()));
        row(block, "دندان‌های درمان‌شده", teethSummary(session));
        row(block, "هزینه", PersianText.money(session.getSessionCost()));
        row(block, "پرداختی", PersianText.money(session.getPaidAmount()));
        row(block, "مانده", PersianText.money(session.getRemainingAmount()));

        document.add(block);
    }

    private void appendFinancialSummary(Document document, DentalRecord record)
            throws DocumentException {

        section(document, "خلاصه مالی");
        PdfPTable financialTable = table(2);
        row(financialTable, "هزینه کل", PersianText.money(record.getTotalCost()));
        row(financialTable, "پرداختی", PersianText.money(record.getTotalPaid()));
        row(financialTable, "مانده بدهی", PersianText.money(record.getTotalDebt()));
        document.add(financialTable);
    }

    /**
     * The treated-teeth table of one session; the legacy free-text
     * value is shown when the session has no normalized tooth rows.
     */
    private void appendToothTable(Document document, TreatmentSession session)
            throws DocumentException {

        section(document, "دندان‌های درمان‌شده");

        List<TreatmentSessionTooth> teeth = session.getTeeth() == null
                ? List.of()
                : session.getTeeth().stream()
                        .sorted(Comparator.comparing(
                                TreatmentSessionTooth::getId,
                                Comparator.nullsLast(Comparator.naturalOrder())
                        ))
                        .toList();

        if (teeth.isEmpty()) {
            PdfPTable legacy = table(1);
            row(legacy, "دندان‌های درمان‌شده (سابقه متنی)",
                    PersianText.orDash(session.getTreatedTeeth()));
            document.add(legacy);
            return;
        }

        PdfPTable table = table(4, 8, 20, 42, 30);
        headerRow(table, "شماره", "ربع", "شرح درمان دندان", "یادداشت");

        int index = 1;
        for (TreatmentSessionTooth tooth : teeth) {
            table.addCell(centerCell(
                    PersianText.digits(String.valueOf(index++)), pdfFonts.regular(9)));
            table.addCell(centerCell(
                    PersianText.quadrant(tooth.getQuadrant()), pdfFonts.regular(9)));
            table.addCell(cell(
                    PersianText.orDash(tooth.getToothTreatmentDescription()),
                    pdfFonts.regular(9)));
            table.addCell(cell(
                    PersianText.orDash(tooth.getToothNotes()), pdfFonts.regular(9)));
        }

        document.add(table);
    }

    /**
     * Every before/after image of every treated tooth, grouped by
     * tooth and stage with captions, embedded from the stored files.
     */
    private void appendSessionImages(Document document, TreatmentSession session)
            throws DocumentException {

        List<TreatmentSessionTooth> teeth = session.getTeeth() == null
                ? List.of()
                : session.getTeeth().stream()
                        .sorted(Comparator.comparing(
                                TreatmentSessionTooth::getId,
                                Comparator.nullsLast(Comparator.naturalOrder())
                        ))
                        .toList();

        boolean anyImage = teeth.stream()
                .anyMatch(tooth -> tooth.getAttachments() != null
                        && !tooth.getAttachments().isEmpty());

        if (!anyImage) {
            return;
        }

        section(document, "تصاویر درمان");

        for (TreatmentSessionTooth tooth : teeth) {

            List<Attachment> images = tooth.getAttachments() == null
                    ? List.of()
                    : new java.util.ArrayList<>(tooth.getAttachments());

            if (images.isEmpty()) {
                continue;
            }

            images.sort(Comparator.comparing(
                    Attachment::getUploadedAt,
                    Comparator.nullsLast(Comparator.naturalOrder())
            ));

            section(document, "دندان "
                    + PersianText.toothLabel(tooth.getQuadrant(), tooth.getToothNumber()));

            appendImageGroup(document, tooth, images, ToothImageStage.BEFORE);
            appendImageGroup(document, tooth, images, ToothImageStage.AFTER);
        }
    }

    private void appendImageGroup(
            Document document,
            TreatmentSessionTooth tooth,
            List<Attachment> images,
            ToothImageStage stage
    ) throws DocumentException {

        List<Attachment> stageImages = images.stream()
                .filter(image -> image.getStage() == stage)
                .toList();

        if (stageImages.isEmpty()) {
            return;
        }

        PdfPTable label = new PdfPTable(1);
        label.setWidthPercentage(100);
        label.setSpacingBefore(4f);
        PdfPCell labelCell = cell(
                stage == ToothImageStage.BEFORE
                        ? "تصاویر قبل از درمان"
                        : "تصاویر بعد از درمان",
                pdfFonts.bold(10)
        );
        labelCell.setBorder(Rectangle.NO_BORDER);
        label.addCell(labelCell);
        document.add(label);

        // Two images per row at up to 240pt each — about twice the
        // linear size of the old 3-column/120pt grid, while the table
        // still spans the full content width and splits across pages.
        PdfPTable grid = table(2, 50, 50);

        int added = 0;
        for (Attachment image : stageImages) {

            PdfPCell cell = new PdfPCell();
            cell.setPadding(4f);
            cell.setBorderColor(STAMP_FRAME);
            cell.setRunDirection(PdfWriter.RUN_DIRECTION_RTL);

            try {
                Image picture = Image.getInstance(
                        fileStore.read(image.getFilePath()));
                picture.scaleToFit(240f, 240f);
                picture.setAlignment(Element.ALIGN_CENTER);
                cell.addElement(picture);
            } catch (Exception ex) {
                log.warn("Could not embed tooth image {} in the report",
                        image.getFilePath(), ex);
                // Composite cells only accept text elements — a
                // PdfPCell here is rejected by OpenPDF, so the
                // fallback caption must be a Paragraph.
                Paragraph missing = new Paragraph(
                        "فایل تصویر در دسترس نیست", pdfFonts.muted(9));
                missing.setAlignment(Element.ALIGN_CENTER);
                cell.addElement(missing);
            }

            String caption = PersianText.orDash(image.getTitle());
            if (!caption.equals(PersianText.orDash(image.getFileName()))) {
                caption += " (" + PersianText.orDash(image.getFileName()) + ")";
            }
            // Same rule as above: the caption is a Paragraph, never a
            // PdfPCell — addElement(PdfPCell) throws "Element not
            // allowed" and would break the whole report.
            Paragraph captionText = new Paragraph(caption, pdfFonts.muted(8));
            captionText.setAlignment(Element.ALIGN_CENTER);
            cell.addElement(captionText);

            grid.addCell(cell);
            added++;
        }

        // Complete the last row so the grid stays balanced.
        for (int i = 0; i < (2 - added % 2) % 2; i++) {
            PdfPCell filler = new PdfPCell();
            filler.setBorder(Rectangle.NO_BORDER);
            grid.addCell(filler);
        }

        document.add(grid);
    }

    /*
     * ------------------------------------------------------------------
     * Lookup helpers
     * ------------------------------------------------------------------
     */

    private String teethSummary(TreatmentSession session) {

        if (session.getTeeth() == null || session.getTeeth().isEmpty()) {
            return PersianText.orDash(session.getTreatedTeeth());
        }

        List<TreatmentSessionTooth> teeth = session.getTeeth().stream()
                .sorted(Comparator.comparing(
                        TreatmentSessionTooth::getId,
                        Comparator.nullsLast(Comparator.naturalOrder())
                ))
                .toList();

        StringBuilder summary = new StringBuilder();
        for (TreatmentSessionTooth tooth : teeth) {
            if (!summary.isEmpty()) {
                summary.append("، ");
            }
            summary.append(PersianText.toothLabel(tooth.getQuadrant(), tooth.getToothNumber()));
        }

        return summary.toString();
    }

    private Patient findPatient(Long patientId) {
        return patientRepository
                .findByIdAndIsDeletedFalse(patientId)
                .orElseThrow(() -> new BusinessException("patient.not.found"));
    }

    /*
     * ------------------------------------------------------------------
     * PDF building blocks
     * ------------------------------------------------------------------
     */

    @FunctionalInterface
    private interface ReportBody {
        void addTo(Document document) throws DocumentException;
    }

    private byte[] render(ReportBody body) {

        Document document = new Document(PageSize.A4, 36, 36, 36, 36);
        ByteArrayOutputStream output = new ByteArrayOutputStream();

        try {
            PdfWriter writer = PdfWriter.getInstance(document, output);
            writer.setPageEvent(new PageBackground());
            document.open();
            body.addTo(document);
            document.close();
            return output.toByteArray();
        } catch (DocumentException ex) {
            throw new BusinessException("report.generation.error");
        }
    }

    private PdfPTable table(int columns, int... widths) throws DocumentException {

        PdfPTable table = new PdfPTable(columns);
        table.setWidthPercentage(100);
        table.setSpacingBefore(6f);
        table.setSpacingAfter(6f);
        table.setRunDirection(PdfWriter.RUN_DIRECTION_RTL);

        if (widths.length == columns) {
            table.setWidths(widths);
        }

        return table;
    }

    private void title(Document document, String text) throws DocumentException {

        PdfPTable table = new PdfPTable(1);
        table.setWidthPercentage(100);
        table.setSpacingBefore(10f);
        table.setSpacingAfter(4f);

        PdfPCell cell = cell(text, pdfFonts.bold(16));
        cell.setHorizontalAlignment(Element.ALIGN_CENTER);
        cell.setBorder(Rectangle.NO_BORDER);
        cell.setPaddingBottom(8f);

        table.addCell(cell);
        document.add(table);
    }

    private void section(Document document, String text) throws DocumentException {

        PdfPTable table = new PdfPTable(1);
        table.setWidthPercentage(100);
        table.setSpacingBefore(10f);
        table.setSpacingAfter(2f);

        PdfPCell cell = cell(text, pdfFonts.bold(13));
        cell.setBorder(Rectangle.NO_BORDER);
        cell.setBackgroundColor(BANNER_TAUPE);
        cell.setPaddingBottom(4f);

        table.addCell(cell);
        document.add(table);
    }

    private void row(PdfPTable table, String label, String value) {

        PdfPCell labelCell = cell(label, pdfFonts.bold(10));
        labelCell.setBackgroundColor(BANNER_TAUPE);
        table.addCell(labelCell);

        table.addCell(cell(value, pdfFonts.regular(10)));
    }

    private void headerRow(PdfPTable table, String... labels) {

        for (String label : labels) {
            PdfPCell headerCell = cell(label, pdfFonts.bold(9));
            headerCell.setBackgroundColor(BANNER_TAUPE);
            headerCell.setHorizontalAlignment(Element.ALIGN_CENTER);
            table.addCell(headerCell);
        }
    }

    private PdfPCell centerCell(String text, Font font) {

        PdfPCell cell = cell(text, font);
        cell.setHorizontalAlignment(Element.ALIGN_CENTER);
        return cell;
    }

    /**
     * A table cell whose text is laid out right-to-left, which is what
     * makes OpenPDF shape Persian letters correctly.
     */
    private PdfPCell cell(String text, Font font) {

        PdfPCell cell = new PdfPCell(new Paragraph(text, font));
        cell.setRunDirection(PdfWriter.RUN_DIRECTION_RTL);
        cell.setPadding(6f);
        cell.setBorderColor(BORDER_TAUPE);
        return cell;
    }

    private void clinicHeader(Document document) throws DocumentException {

        Optional<ClinicSetting> settings = clinicSettingRepository
                .findFirstByOrderByIdAsc();

        if (settings.isEmpty()) {
            return;
        }

        ClinicSetting clinic = settings.get();

        PdfPTable table = new PdfPTable(1);
        table.setWidthPercentage(100);

        PdfPCell nameCell = cell(
                PersianText.orDash(clinic.getClinicName()),
                pdfFonts.bold(14)
        );
        nameCell.setHorizontalAlignment(Element.ALIGN_CENTER);
        nameCell.setBorder(Rectangle.NO_BORDER);
        nameCell.setBackgroundColor(BANNER_TAUPE);
        table.addCell(nameCell);

        PdfPCell dentistCell = cell(
                PersianText.orDash(clinic.getDentistName()),
                pdfFonts.regular(11)
        );
        dentistCell.setHorizontalAlignment(Element.ALIGN_CENTER);
        dentistCell.setBorder(Rectangle.NO_BORDER);
        table.addCell(dentistCell);

        PdfPCell contactCell = cell(
                PersianText.orDash(clinic.getAddress())
                        + (clinic.getPhoneNumber() == null ? "" : "  |  " + clinic.getPhoneNumber()),
                pdfFonts.muted(9)
        );
        contactCell.setHorizontalAlignment(Element.ALIGN_CENTER);
        contactCell.setBorder(Rectangle.NO_BORDER);
        contactCell.setPaddingBottom(6f);
        table.addCell(contactCell);

        document.add(table);
    }

    private void footer(Document document, String label) throws DocumentException {

        PdfPTable table = new PdfPTable(1);
        table.setWidthPercentage(100);
        table.setSpacingBefore(14f);

        PdfPCell cell = cell(
                label + ": " + PersianText.date(LocalDate.now()),
                pdfFonts.muted(9)
        );
        cell.setHorizontalAlignment(Element.ALIGN_CENTER);
        cell.setBorder(Rectangle.NO_BORDER);

        table.addCell(cell);
        document.add(table);
    }

    private String married(Boolean isMarried) {
        if (isMarried == null) {
            return "—";
        }
        return isMarried ? "متأهل" : "مجرد";
    }

    /**
     * Paints every report page with the full-page white background.
     * The rectangle is drawn on the layer <em>below</em> the report
     * content, so the white page covers the entire sheet while
     * text, tables and images stay exactly where they were.
     */
    private static class PageBackground extends PdfPageEventHelper {

        @Override
        public void onEndPage(PdfWriter writer, Document document) {
            Rectangle size = writer.getPageSize();
            PdfContentByte under = writer.getDirectContentUnder();
            under.setColorFill(PAGE_BACKGROUND);
            under.rectangle(size.getLeft(), size.getBottom(),
                    size.getWidth(), size.getHeight());
            under.fill();
        }
    }
}
