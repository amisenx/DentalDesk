package ir.dentaldesk.dto;

import lombok.*;

/**
 * One month bucket of a dashboard chart. The bucket is identified by
 * its Jalali (Persian) year and month so the client can label it with
 * the proper month name; the value is either a patient count or an
 * income amount depending on the chart.
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class MonthlyStatDto {

    private int jalaliYear;

    private int jalaliMonth;

    private long count;

    private java.math.BigDecimal amount;
}
