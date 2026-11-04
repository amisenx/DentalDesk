package ir.dentaldesk;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class DentalDeskApplication {

    public static void main(String[] args) {
        SpringApplication.run(DentalDeskApplication.class, args);
    }

}
