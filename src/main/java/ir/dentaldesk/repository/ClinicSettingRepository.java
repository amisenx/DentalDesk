package ir.dentaldesk.repository;

import ir.dentaldesk.model.ClinicSetting;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface ClinicSettingRepository extends JpaRepository<ClinicSetting, Long> {

    /**
     * The clinic settings table holds a single row; fetch the first one.
     */
    Optional<ClinicSetting> findFirstByOrderByIdAsc();
}
