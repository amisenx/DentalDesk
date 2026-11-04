package ir.dentaldesk.service.impl;

import ir.dentaldesk.dto.DashboardResponseDto;
import ir.dentaldesk.dto.MonthlyStatDto;
import ir.dentaldesk.repository.DentalRecordRepository;
import ir.dentaldesk.repository.PatientRepository;
import ir.dentaldesk.repository.TreatmentSessionRepository;
import ir.dentaldesk.service.DashboardService;
import ir.dentaldesk.util.JalaliCalendar;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class DashboardServiceImpl implements DashboardService {

    /**
     * How many months each dashboard chart spans (current month
     * included).
     */
    private static final int CHART_MONTHS = 12;

    private final PatientRepository patientRepository;
    private final DentalRecordRepository dentalRecordRepository;
    private final TreatmentSessionRepository treatmentSessionRepository;

    @Override
    @Transactional(readOnly = true)
    public DashboardResponseDto getDashboard() {

        LocalDate today = LocalDate.now();
        JalaliCalendar.JalaliDate jalaliToday = JalaliCalendar.toJalali(today);

        long totalPatients = patientRepository.countByIsDeletedFalse();

        long newPatientsThisMonth = patientRepository
                .countByIsDeletedFalseAndCreatedAtBetween(
                        monthStart(jalaliToday.year(), jalaliToday.month()),
                        monthEnd(jalaliToday.year(), jalaliToday.month())
                );

        BigDecimal totalDebt = dentalRecordRepository.sumTotalDebt();

        BigDecimal monthIncome = treatmentSessionRepository.sumPaidAmountBetween(
                monthStart(jalaliToday.year(), jalaliToday.month()),
                monthEnd(jalaliToday.year(), jalaliToday.month())
        );

        List<MonthlyStatDto> monthlyNewPatients = new ArrayList<>();
        List<MonthlyStatDto> monthlyIncome = new ArrayList<>();

        for (int back = CHART_MONTHS - 1; back >= 0; back--) {

            int[] yearMonth = shiftMonths(
                    jalaliToday.year(),
                    jalaliToday.month(),
                    -back
            );

            LocalDateTime start = monthStart(yearMonth[0], yearMonth[1]);
            LocalDateTime end = monthEnd(yearMonth[0], yearMonth[1]);

            monthlyNewPatients.add(MonthlyStatDto.builder()
                    .jalaliYear(yearMonth[0])
                    .jalaliMonth(yearMonth[1])
                    .count(patientRepository
                            .countByIsDeletedFalseAndCreatedAtBetween(start, end))
                    .build());

            monthlyIncome.add(MonthlyStatDto.builder()
                    .jalaliYear(yearMonth[0])
                    .jalaliMonth(yearMonth[1])
                    .amount(treatmentSessionRepository
                            .sumPaidAmountBetween(start, end))
                    .build());
        }

        return DashboardResponseDto.builder()
                .totalPatients(totalPatients)
                .newPatientsThisMonth(newPatientsThisMonth)
                .totalDebt(totalDebt)
                .monthIncome(monthIncome)
                .monthlyNewPatients(monthlyNewPatients)
                .monthlyIncome(monthlyIncome)
                .build();
    }

    /*
     * ------------------------------------------------------------------
     * Jalali month windows
     * ------------------------------------------------------------------
     */

    private LocalDateTime monthStart(int jalaliYear, int jalaliMonth) {
        return JalaliCalendar.fromJalali(jalaliYear, jalaliMonth, 1)
                .atStartOfDay();
    }

    private LocalDateTime monthEnd(int jalaliYear, int jalaliMonth) {

        int[] next = shiftMonths(jalaliYear, jalaliMonth, 1);
        LocalDate nextMonthFirstDay =
                JalaliCalendar.fromJalali(next[0], next[1], 1);

        return nextMonthFirstDay.minusDays(1).atTime(LocalTime.MAX);
    }

    /**
     * Shifts a Jalali year/month by the given (possibly negative)
     * number of months, wrapping years as needed.
     */
    private int[] shiftMonths(int jalaliYear, int jalaliMonth, int delta) {

        int zeroBased = jalaliYear * 12 + (jalaliMonth - 1) + delta;

        return new int[]{
                Math.floorDiv(zeroBased, 12),
                zeroBased % 12 + 1
        };
    }
}
