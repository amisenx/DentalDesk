package ir.dentaldesk.dto;

import lombok.*;

import java.math.BigDecimal;
import java.util.List;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class DashboardResponseDto {

    private long totalPatients;

    /**
     * Patients newly registered in the current Jalali month.
     */
    private long newPatientsThisMonth;

    private BigDecimal totalDebt;

    /**
     * Payments received during the current Jalali month (the same
     * sum-of-paid-amounts rule used everywhere in the application,
     * bucketed by session treatment date).
     */
    private BigDecimal monthIncome;

    /**
     * Newly registered patients per month, oldest first, covering the
     * most recent 12 Jalali months.
     */
    private List<MonthlyStatDto> monthlyNewPatients;

    /**
     * Income per month, oldest first, covering the most recent 12
     * Jalali months.
     */
    private List<MonthlyStatDto> monthlyIncome;
}
