package ir.dentaldesk.service.impl;

import ir.dentaldesk.exception.BusinessException;
import ir.dentaldesk.model.ClinicSetting;
import ir.dentaldesk.repository.ClinicSettingRepository;
import ir.dentaldesk.service.ClinicSettingService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

@Service
@RequiredArgsConstructor
@Transactional
public class ClinicSettingServiceImpl implements ClinicSettingService {

    private final ClinicSettingRepository clinicSettingRepository;

    @Override
    public ClinicSetting save(ClinicSetting clinicSetting) {

        if (exists()) {
            throw new BusinessException(
                    "clinic.setting.already.exists"
            );
        }

        return clinicSettingRepository.save(clinicSetting);
    }

    @Override
    public ClinicSetting update(ClinicSetting clinicSetting) {

        ClinicSetting current = clinicSettingRepository
                .findFirstByOrderByIdAsc()
                .orElseThrow(() ->
                        new BusinessException(
                                "clinic.setting.not.found"
                        ));

        clinicSetting.setId(current.getId());

        return clinicSettingRepository.save(clinicSetting);
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<ClinicSetting> getSetting() {

        return clinicSettingRepository
                .findFirstByOrderByIdAsc();
    }

    @Override
    @Transactional(readOnly = true)
    public boolean exists() {

        return clinicSettingRepository.count() > 0;
    }

    @Override
    public void delete() {

        clinicSettingRepository
                .findFirstByOrderByIdAsc()
                .ifPresent(clinicSettingRepository::delete);
    }
}