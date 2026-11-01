package ir.dentaldesk.service.impl;

import ir.dentaldesk.AbstractIntegrationTest;
import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.ClinicSetting;
import ir.dentaldesk.service.ClinicSettingService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ClinicSettingServiceImplTests extends AbstractIntegrationTest {

    @Autowired
    private ClinicSettingService clinicSettingService;

    private ClinicSetting sampleSetting() {
        return ClinicSetting.builder()
                .clinicName("کلینیک مهر")
                .dentistName("دکتر محمدی")
                .specialty("عمومی")
                .medicalCouncilNumber("12345")
                .phoneNumber("02112345678")
                .build();
    }

    @Test
    void saveCreatesSingleSettingRow() {

        ClinicSetting saved = clinicSettingService.save(sampleSetting());

        assertThat(saved.getId()).isNotNull();
        assertThat(clinicSettingService.exists()).isTrue();

        assertThatThrownBy(() -> clinicSettingService.save(sampleSetting()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("clinic.setting.already.exists");
    }

    @Test
    void updateOverwritesSameRow() {

        clinicSettingService.save(sampleSetting());

        ClinicSetting updated = clinicSettingService.update(
                ClinicSetting.builder()
                        .clinicName("کلینیک جدید")
                        .build());

        Optional<ClinicSetting> loaded = clinicSettingService.getSetting();

        assertThat(loaded).isPresent();
        assertThat(loaded.get().getId()).isEqualTo(updated.getId());
        assertThat(loaded.get().getClinicName()).isEqualTo("کلینیک جدید");
        assertThat(clinicSettingService.exists()).isTrue();
    }

    @Test
    void updateFailsWhenNoSettingExists() {

        assertThatThrownBy(() -> clinicSettingService.update(sampleSetting()))
                .isInstanceOf(BusinessException.class)
                .extracting(ex -> ((BusinessException) ex).getErrorKey())
                .isEqualTo("clinic.setting.not.found");
    }

    @Test
    void deleteRemovesSetting() {

        clinicSettingService.save(sampleSetting());

        clinicSettingService.delete();

        assertThat(clinicSettingService.getSetting()).isEmpty();
        assertThat(clinicSettingService.exists()).isFalse();
    }
}
