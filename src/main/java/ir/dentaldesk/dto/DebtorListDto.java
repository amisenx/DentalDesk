package ir.dentaldesk.dto;

import lombok.*;

import java.math.BigDecimal;
import java.util.List;

/**
 * Patients with an outstanding balance — the data source of the
 * «debtors only» patient filter. This is patient-management data, not
 * a report; reports are downloaded from the Reports section.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class DebtorListDto {

    private List<DebtorEntry> entries;

    private BigDecimal grandTotalDebt;

    @Getter
    @Setter
    @NoArgsConstructor
    @AllArgsConstructor
    @Builder
    public static class DebtorEntry {

        private Long patientId;

        private String patientFullName;

        private String recordNumber;

        private BigDecimal totalCost;

        private BigDecimal totalPaid;

        private BigDecimal totalDebt;
    }
}
