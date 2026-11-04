package ir.dentaldesk.util;

import ir.dentaldesk.model.Patient;
import ir.dentaldesk.util.PersianDigits;
import jakarta.persistence.criteria.JoinType;
import org.springframework.data.jpa.domain.Specification;

public class PatientSpecification {


    public static Specification<Patient> isNotDeleted() {

        return (root, query, cb) ->
                cb.isFalse(root.get("isDeleted"));
    }


    /**
     * One keyword, every searchable field: first name, last name, the
     * full name as typed (first + space + last), mobile number,
     * national code and the dental record number. Persian/Arabic digits
     * in the keyword are normalized to English digits first, because
     * numbers are stored digit-normalized.
     */
    public static Specification<Patient> search(
            String keyword
    ) {

        return (root, query, cb) -> {

            if (keyword == null || keyword.isBlank()) {
                return cb.conjunction();
            }

            String raw = keyword.trim();
            String normalized = PersianDigits.toEnglish(raw);

            String value = "%" + normalized.toLowerCase() + "%";
            String digitsValue = "%" + normalized + "%";

            return cb.or(

                    cb.like(
                            cb.lower(
                                    root.get("firstName")
                            ),
                            value
                    ),

                    cb.like(
                            cb.lower(
                                    root.get("lastName")
                            ),
                            value
                    ),

                    // Full name as typed: "علی رضایی".
                    cb.like(
                            cb.lower(
                                    cb.concat(
                                            cb.concat(root.get("firstName"), " "),
                                            root.get("lastName")
                                    )
                            ),
                            value
                    ),

                    cb.like(
                            root.get("mobileNumber"),
                            digitsValue
                    ),

                    cb.like(
                            root.get("nationalCode"),
                            digitsValue
                    ),

                    cb.like(
                            root.join("dentalRecord", JoinType.LEFT).get("recordNumber"),
                            digitsValue
                    )

            );
        };
    }

    /**
     * Field-scoped search: one of "name", "mobile", "nationalCode",
     * "recordNumber" — anything else falls back to searching every field.
     */
    public static Specification<Patient> searchBy(String keyword, String field) {

        return (root, query, cb) -> {

            if (keyword == null || keyword.isBlank()) {
                return cb.conjunction();
            }

            String raw = keyword.trim();
            String normalized = PersianDigits.toEnglish(raw);

            String value = "%" + normalized.toLowerCase() + "%";
            String digitsValue = "%" + normalized + "%";

            if ("mobile".equals(field)) {
                return cb.like(root.get("mobileNumber"), digitsValue);
            }

            if ("nationalCode".equals(field)) {
                return cb.like(root.get("nationalCode"), digitsValue);
            }

            if ("recordNumber".equals(field)) {
                return cb.like(
                        root.join("dentalRecord", JoinType.LEFT).get("recordNumber"),
                        digitsValue
                );
            }

            if ("name".equals(field)) {
                return cb.or(
                        cb.like(cb.lower(root.get("firstName")), value),
                        cb.like(cb.lower(root.get("lastName")), value),
                        cb.like(
                                cb.lower(
                                        cb.concat(
                                                cb.concat(root.get("firstName"), " "),
                                                root.get("lastName")
                                        )
                                ),
                                value
                        )
                );
            }

            return search(keyword).toPredicate(root, query, cb);
        };
    }
}
