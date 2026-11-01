package ir.dentaldesk.service;

import ir.dentaldesk.model.ClinicSetting;

import java.util.Optional;

public interface ClinicSettingService {
    ClinicSetting save(ClinicSetting clinicSetting);

    /**
     * بروزرسانی تنظیمات مطب
     */
    ClinicSetting update(ClinicSetting clinicSetting);

    /**
     * دریافت تنظیمات مطب
     */
    Optional<ClinicSetting> getSetting();

    /**
     * بررسی وجود تنظیمات
     */
    boolean exists();

    /**
     * حذف تنظیمات
     */
    void delete();
}
