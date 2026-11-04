package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.TestData;
import ir.dentaldesk.dto.DashboardResponseDto;
import ir.dentaldesk.dto.MonthlyStatDto;
import ir.dentaldesk.dto.PatientResponseDto;
import ir.dentaldesk.model.TreatmentSession;
import ir.dentaldesk.repository.DentalRecordRepository;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.service.DashboardService;
import ir.dentaldesk.service.PatientService;
import ir.dentaldesk.service.TreatmentSessionService;
import ir.dentaldesk.util.JalaliCalendar;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

class DashboardServiceImplTests extends AbstractIntegrationTest {

    @Autowired
    private DashboardService dashboardService;

    @Autowired
    private PatientService patientService;

    @Autowired
    private TreatmentSessionService treatmentSessionService;

    @Autowired
    private TreatmentSessionRepository treatmentSessionRepository;

    @Autowired
    private DentalRecordRepository dentalRecordRepository;

    @Test
    void dashboardIsEmptyOnFreshDatabase() {

        DashboardResponseDto dashboard = dashboardService.getDashboard();

        assertThat(dashboard.getTotalPatients()).isZero();
        assertThat(dashboard.getNewPatientsThisMonth()).isZero();
        assertThat(dashboard.getTotalDebt()).isEqualByComparingTo("0");
        assertThat(dashboard.getMonthIncome()).isEqualByComparingTo("0");

        // Two twelve-month series, all months present, all empty.
        assertThat(dashboard.getMonthlyNewPatients()).hasSize(12);
        assertThat(dashboard.getMonthlyIncome()).hasSize(12);
        assertThat(dashboard.getMonthlyNewPatients())
                .allMatch(month -> month.getCount() == 0);
        assertThat(dashboard.getMonthlyIncome())
                .allMatch(month -> month.getAmount().compareTo(BigDecimal.ZERO) == 0);
    }

    @Test
    void monthlySeriesUsesJalaliMonthsNewestLast() {

        DashboardResponseDto dashboard = dashboardService.getDashboard();

        var today = JalaliCalendar.toJalali(java.time.LocalDate.now());

        assertThat(dashboard.getMonthlyNewPatients()).hasSize(12);
        assertThat(dashboard.getMonthlyIncome()).hasSize(12);

        // The current Jalali month is the last bucket.
        MonthlyStatDto current = dashboard.getMonthlyNewPatients().get(11);
        assertThat(current.getJalaliYear()).isEqualTo(today.year());
        assertThat(current.getJalaliMonth()).isEqualTo(today.month());

        // Eleven months back is the first bucket: the Jalali month
        // right after the current one, in the previous year cycle.
        MonthlyStatDto oldest = dashboard.getMonthlyNewPatients().get(0);
        assertThat(oldest.getJalaliMonth())
                .as("eleven months before the current Jalali month")
                .isEqualTo((today.month() % 12) + 1);
    }

    @Test
    void incomeCountsOnlyRealPaymentsNotCosts() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        // Cost 1,000,000, paid 600,000 → this month's income must be
        // 600,000 (the money that actually arrived), not the cost.
        treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .sessionCost(BigDecimal.valueOf(1_000_000))
                        .paidAmount(BigDecimal.valueOf(600_000))
                        .build());

        DashboardResponseDto dashboard = dashboardService.getDashboard();

        assertThat(dashboard.getTotalPatients()).isEqualTo(1);
        assertThat(dashboard.getNewPatientsThisMonth()).isEqualTo(1);
        assertThat(dashboard.getTotalDebt()).isEqualByComparingTo("400000");
        assertThat(dashboard.getMonthIncome()).isEqualByComparingTo("600000");

        MonthlyStatDto currentMonth =
                dashboard.getMonthlyIncome().get(dashboard.getMonthlyIncome().size() - 1);
        assertThat(currentMonth.getAmount()).isEqualByComparingTo("600000");
    }

    @Test
    void sessionsDatedOutsideCurrentJalaliMonthDoNotCountAsThisMonthIncome() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        // A session dated 40 days ago — always an earlier Jalali month:
        // its payment belongs to that month's bucket only. Past-dated
        // rows are persisted directly (the reservation API only allows
        // today/future dates).
        LocalDateTime backThen =
                java.time.LocalDate.now().minusDays(40).atTime(12, 0);

        var record = dentalRecordRepository.findByPatientId(patient.getId()).orElseThrow();
        treatmentSessionRepository.save(TreatmentSession.builder()
                .dentalRecord(record)
                .treatmentDate(backThen)
                .sessionCost(BigDecimal.valueOf(500_000))
                .paidAmount(BigDecimal.valueOf(500_000))
                .build());

        DashboardResponseDto dashboard = dashboardService.getDashboard();

        // This month's income stays zero, but the registration counts
        // for this month (the patient was created now).
        assertThat(dashboard.getMonthIncome()).isEqualByComparingTo("0");
        assertThat(dashboard.getNewPatientsThisMonth()).isEqualTo(1);

        // The payment landed in one of the earlier buckets.
        BigDecimal seriesTotal = dashboard.getMonthlyIncome().stream()
                .map(MonthlyStatDto::getAmount)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        assertThat(seriesTotal).isEqualByComparingTo("500000");
    }

    @Test
    void softDeletedSessionsDoNotCountAsIncomeAnymore() {

        PatientResponseDto patient = patientService.save(TestData.validRegistration());

        var session = treatmentSessionService.createSession(
                TestData.validSession(patient.getId())
                        .paidAmount(BigDecimal.valueOf(700_000))
                        .build());

        assertThat(dashboardService.getDashboard().getMonthIncome())
                .isEqualByComparingTo("700000");

        treatmentSessionService.deleteSession(session.getId());

        DashboardResponseDto dashboard = dashboardService.getDashboard();
        assertThat(dashboard.getMonthIncome()).isEqualByComparingTo("0");
        assertThat(dashboard.getTotalDebt()).isEqualByComparingTo("0");
    }
}
