package ir.dentaldesk.util;

import ir.dentaldesk.model.Patient;
import jakarta.persistence.criteria.JoinType;
import org.springframework.data.jpa.domain.Specification;

public class PatientSpecification {


    public static Specification<Patient> isNotDeleted() {

        return (root, query, cb) ->
                cb.isFalse(root.get("isDeleted"));
    }


    public static Specification<Patient> search(
            String keyword
    ) {

        return (root, query, cb) -> {

            if (keyword == null || keyword.isBlank()) {
                return cb.conjunction();
            }


            String value = "%" + keyword.toLowerCase() + "%";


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

                    cb.like(
                            root.get("mobileNumber"),
                            "%" + keyword + "%"
                    ),

                    cb.like(
                            root.get("nationalCode"),
                            "%" + keyword + "%"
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

            String value = "%" + keyword.toLowerCase() + "%";

            if ("mobile".equals(field)) {
                return cb.like(root.get("mobileNumber"), "%" + keyword + "%");
            }

            if ("nationalCode".equals(field)) {
                return cb.like(root.get("nationalCode"), "%" + keyword + "%");
            }

            if ("recordNumber".equals(field)) {
                return cb.like(
                        root.join("dentalRecord", JoinType.LEFT).get("recordNumber"),
                        "%" + keyword + "%"
                );
            }

            if ("name".equals(field)) {
                return cb.or(
                        cb.like(cb.lower(root.get("firstName")), value),
                        cb.like(cb.lower(root.get("lastName")), value)
                );
            }

            return search(keyword).toPredicate(root, query, cb);
        };
    }
}
