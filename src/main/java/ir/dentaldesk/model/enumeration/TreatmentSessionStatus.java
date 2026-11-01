package ir.dentaldesk.model.enumeration;

/**
 * Lifecycle state of a treatment session.
 *
 * <p>The session workflow has two separate parts: a <b>reservation</b>
 * (only date and time — no cost, no treatment data) and the later
 * <b>visit & treatment</b> (status, cost, payments, description,
 * treated teeth). A fresh reservation always starts as
 * {@link #SCHEDULED}; {@link #IN_PROGRESS} marks a patient who has
 * arrived and is being treated right now; the remaining states are
 * set when the visit is recorded.</p>
 */
public enum TreatmentSessionStatus {

    /** Reserved for a future date — treatment has not happened yet. */
    SCHEDULED,

    /**
     * The patient has arrived and the treatment is underway. Once a
     * session is in progress the automatic no-show sweep no longer
     * touches it — the state was set manually.
     */
    IN_PROGRESS,

    /** The visit happened and the treatment was performed. */
    COMPLETED,

    /** The reservation was cancelled (by the patient or the clinic). */
    CANCELLED,

    /** The patient did not show up for the reserved slot. */
    NO_SHOW
}
