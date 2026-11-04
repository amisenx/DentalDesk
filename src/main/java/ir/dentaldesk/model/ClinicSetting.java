package ir.dentaldesk.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "TBL_CLINIC_SETTING")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ClinicSetting {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String clinicName;

    private String dentistName;

    private String specialty;

    private String medicalCouncilNumber;

    private String phoneNumber;

    private String mobileNumber;

    @Column(columnDefinition = "TEXT")
    private String address;

    private String logoPath;

    private String stampPath;

    private String signaturePath;

    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;
}