# DentalDesk

DentalDesk is a clinic management product for dentists: patients, dental/medical
records, treatment sessions with per-tooth management (teeth + before/after
images), financials, Persian PDF reports (RTL) and a Jalali-calendar dashboard.

The product has two layers:

- **[`client/`](client/)** — the **Flutter desktop client** (Linux + Windows):
  Farsi RTL UI with Vazirmatn, Jalali date pickers, Persian money/number
  formatting, and full coverage of every backend feature. See
  [client/README.md](client/README.md).
- **backend (this directory)** — a **Spring Boot 4.1 (Java 17)** REST server
  built as a **self-contained, lightweight** application:


- **Storage:** a single SQLite file (`dentaldesk.db`) — no database server,
  no installation, trivially backed up by copying one file. Hibernate talks
  to it through the official community SQLite dialect.
- **Files:** attachments are stored under `uploads/attachments/`.
- **PDF reports:** generated in-process with OpenPDF using the embedded
  **Vazirmatn** font (Persian letters are shaped correctly through
  ArabicLigaturizer + RTL cells) and **Jalali (Shamsi) calendar** dates.

This layer is finished and is the stable foundation for the
[desktop client](client/README.md).

---

## Running

```bash
./mvnw spring-boot:run          # development
# or, for a single self-contained jar:
./mvnw package -DskipTests
java -jar target/DentalDesk-0.0.1-SNAPSHOT.jar
```

The server listens on **http://localhost:8082**. On first start it creates:

- `dentaldesk.db` — the SQLite database (schema auto-updated by Hibernate)
- `uploads/attachments/` — uploaded files

Both paths can be overridden via the standard Spring environment mechanisms,
e.g. `SPRING_DATASOURCE_URL=jdbc:sqlite:/data/dental.db`.

### Upgrading a database from the old version

On the first start with a pre-teeth database the `LegacyDataMigrator`
(`migration/`) runs automatically and idempotently:

- `treated_teeth` values that parse as FDI numbers (e.g. `36 46`) become
  normalized `TreatmentSessionTooth` rows, each noting
  `انتقال‌یافته از متن قدیمی: …`; the legacy text stays in its column as
  an archive.
- Unparseable values (e.g. `6, 8, 9`) are **kept as-is** and only logged
  (WARN with the session ids) for manual review — no data is ever guessed.
- Sessions recorded before the reservation/visit split get their
  `status` backfilled: sessions with a cost or treatment text become
  `COMPLETED`, bare future bookings stay `SCHEDULED`. Idempotent — a
  status that is already set is never touched.
- Because SQLite cannot add `NOT NULL` columns to existing tables, run this
  once against an existing `tbl_attachment` before the first new-version
  start: `ALTER TABLE tbl_attachment ADD COLUMN treatment_session_tooth_id
  bigint;` and `ADD COLUMN stage varchar(10)` (both nullable — legacy
  attachments keep their NULL tooth link and stay invisible in the new
  image flows). Likewise add the nullable session status column once:
  `ALTER TABLE tbl_treatment_session ADD COLUMN status varchar(20);`.

### Configuration (`src/main/resources/application.yaml`)

| Property | Default | Description |
| --- | --- | --- |
| `spring.datasource.url` | `jdbc:sqlite:dentaldesk.db` | SQLite connection |
| `spring.servlet.multipart.max-file-size` | `10MB` | Attachment size limit |
| `dentaldesk.storage.attachment-dir` | `./uploads/attachments` | Attachment storage directory |
| `dentaldesk.storage.max-image-bytes` | `8388608` | Tooth image validation limit (8 MiB) |

### Testing

```bash
./mvnw test      # 147 tests: unit + SQLite-backed integration + WebMvc slices
```

Integration tests boot the full application against a throwaway SQLite
database in a temp folder and roll back after every test; controller tests run
on `@WebMvcTest` slices with mocked services.

---

## Domain rules implemented in the logic layer

- **Record numbers:** every dental record gets a sequential number
  (`REC-000001`, …) unless the client provides a unique one (3–50 chars,
  trimmed; duplicates rejected — also under concurrent inserts thanks to a
  database unique constraint). Persian/Arabic digits typed by the user are
  normalized to English digits before storing (`PersianDigits.toEnglish`),
  and record numbers are always *stored and displayed* with English digits.
- **Session numbers:** treatment sessions are numbered per record
  (auto-increment when omitted).
- **Two-part session workflow:** a session is created in two separate
  steps.
  1. **Reservation** — only date and time are booked (`POST
     /api/treatment-sessions` without a cost; any date and time is fine).
     The session starts as `SCHEDULED` with zero cost, so it adds
     nothing to the record debt.
  2. **Visit & treatment** — when the patient arrives, the visit is
     recorded via `PUT /api/treatment-sessions/{id}` with a status
     (`SCHEDULED` / `IN_PROGRESS` / `COMPLETED` / `CANCELLED` /
     `NO_SHOW`), the real cost, the payment and the treatment
     description. Transitions between the five states are free (a
     rebooking can go back to `SCHEDULED`); `IN_PROGRESS` marks a
     patient who has arrived and is being treated right now. Both
     PDF reports show the session status.
- **Automatic no-show:** a scheduler (`SessionStatusScheduler`, enabled by
  `@EnableScheduling`) sweeps the sessions at startup and then every
  minute. A `SCHEDULED` session whose treatment time passed more
  than 30 minutes ago is flipped to `NO_SHOW` automatically — a
  10:00 reservation is swept at about 10:30, keeping a courtesy
  window for the patient. Sessions in any manually set state
  (`IN_PROGRESS`, `COMPLETED`, `CANCELLED`, `NO_SHOW`) are never
  touched.
- **Financials:** the record's `totalCost` / `totalPaid` / `totalDebt` are
  recalculated from its sessions after every session create/update/delete.
  A session's remaining amount (and the record debt) never goes below zero.
  Dashboard income counts real payments (`paidAmount` by treatment date),
  never planned costs.
- **Treated teeth:** every session carries its treated teeth in four
  quadrants (`UPPER_RIGHT`, `UPPER_LEFT`, `LOWER_RIGHT`, `LOWER_LEFT`),
  tooth numbers 1–8 (FDI style, quadrant + position). Each
  `(session, quadrant, tooth number)` combination appears at most once;
  the same tooth can be treated again in other sessions (full history per
  tooth). Teeth never influence session financials.
- **Tooth images:** before/after images attach **only** to a session tooth
  with a mandatory stage (`BEFORE` / `AFTER`). Uploads are validated by
  magic bytes **and** decoded (JPEG/PNG only, extension derived from the
  content, not from the file name). Tooth rows keep their legacy
  free-text archive after the automatic migration.
- **Appointments:** removed — treatment sessions carry both date and time,
  so a separate appointment calendar was redundant data.
- **Soft delete:** patients (and their record) are soft-deleted
  (`isDeleted` flag) and excluded from every query and listing.
- **Messages/errors:** all validation and business error messages are
  localized (`messages_fa.properties` for Persian, `messages.properties` as
  the English fallback) and selected by the request's `Accept-Language`.
  Errors are returned as a structured JSON body:

```json
{
  "error": "dental.record.number.exists",
  "message": "…",
  "status": 400,
  "path": "/api/patients",
  "timestamp": 1790267845539,
  "traceId": null
}
```

---

## REST API

### Patients — `/api/patients`

| Method | Path | Description |
| --- | --- | --- |
| POST | `/` | Register patient + dental record (record number auto-generated) |
| PUT | `/{id}` | Update patient and/or record (partial, nulls ignored) |
| DELETE | `/{id}` | Soft delete patient + record |
| GET | `/{id}` | Fetch one patient (with record + financials) |
| GET | `/` | Paged list (`?page=&size=`) |
| GET | `/search?keyword=` | Search by name/mobile/national code |
| GET | `/record?recordNumber=` | Look up patient by record number |
| GET | `/{id}/exists` | Existence check |
| GET | `/debtors` | Patients with outstanding debt + grand total (JSON) |

### Treatment sessions — `/api/treatment-sessions`

| Method | Path | Description |
| --- | --- | --- |
| POST | `/` | Reserve a session — patient + date **and time** only; cost optional (reservation stays at zero) |
| PUT | `/{id}` | Record the visit / update fields: `status` (`SCHEDULED`/`IN_PROGRESS`/`COMPLETED`/`CANCELLED`/`NO_SHOW`), cost, paid, texts (totals recalculated; omitted fields keep their stored values) |
| DELETE | `/{id}` | Remove session + its teeth + image metadata (totals recalculated) |
| GET | `/patient/{patientId}` | Sessions of a patient (newest first, with teeth) |
| GET | `/record/{recordId}` | Sessions of a record (by session number) |
| GET | `/{id}` | Fetch one session (with teeth + image metadata) |
| GET | `/{id}/debt` | Outstanding amount of one session |
| GET | `/search?from&to&recordNumber&patientName&status` | Cross-patient search (sessions page) — all criteria optional and ANDed; record number exact (Persian digits normalized), patient name substring of first/last name, from/to inclusive; ordered by treatment date descending |
| GET | `/day/{date}` | All sessions of one calendar day, chronologically (dashboard's "today's sessions") |

### Session teeth — `/api/treatment-sessions/{sessionId}/teeth`

| Method | Path | Description |
| --- | --- | --- |
| POST | `/` | Add one or several teeth (quadrant + 1–8 number + description/notes) |
| GET | `/` | Teeth of the session with before/after image metadata |
| PUT | `/{toothId}` | Update description/notes (quadrant + number immutable) |
| DELETE | `/{toothId}` | Remove tooth + its images |
| GET | `/{toothId}/images` | Tooth images grouped by stage (`beforeImages[]` / `afterImages[]`) |
| GET | `/tooth-history?patientId&quadrant&toothNumber` | All sessions that treated this tooth |

### Tooth images — `/api/treatment-sessions/{sessionId}/teeth/{toothId}/images`

| Method | Path | Description |
| --- | --- | --- |
| POST | `/` | Multipart upload (`stage=BEFORE|AFTER`, `file`; magic-byte + decode validated, JPEG/PNG only, ≤ 8 MiB) |
| GET | `/` | Images grouped by stage |

### Attachments — `/api/attachments`

| Method | Path | Description |
| --- | --- | --- |
| GET | `/patient/{patientId}` | All tooth images of a patient |
| GET | `/{id}` | Metadata |
| GET | `/{id}/download` | Download the stored image bytes |
| DELETE | `/{id}` | Remove image + metadata |

### Clinic settings — `/api/clinic-settings` (single row)

| Method | Path | Description |
| --- | --- | --- |
| GET | `/` | Current settings (404 until first created) |
| POST | `/` | Create (fails if already present) |
| PUT | `/` | Update |
| DELETE | `/` | Remove |

### Reports — `/api/reports` (exactly two, Persian RTL PDFs)

Both are **download-only** (`Content-Disposition: attachment`, no preview):
clinic header, Vazirmatn font, natural RTL column order, Jalali dates.

| Method | Path | Description |
| --- | --- | --- |
| GET | `/patient-record/{patientId}` | Patient medical record: identity, medical + dental history, every session (teeth + costs) and financial summary |
| GET | `/session/{sessionId}` | Treatment session: patient context, session info, treated-teeth table, per-tooth before/after images and financials |

### Dashboard — `/api/dashboard`

`totalPatients`, `newPatientsThisMonth`, `totalDebt`, `monthIncome`, plus
two twelve-month Jalali series: `monthlyNewPatients[]` (registrations per
Jalali month, oldest→newest) and `monthlyIncome[]` (real `paidAmount`
income by `treatmentDate`).

---

## Project layout

```
src/main/java/ir/dentaldesk/
├── controller/       REST controllers (patients, sessions, session teeth,
│                     attachments, clinic settings, reports, dashboard)
├── dto/               request/response DTOs (validated)
│   └── mapper/       MapStruct mappers
├── model/            JPA entities + enumerations
├── repository/       Spring Data JPA repositories
├── report/           PDF support (fonts, Persian text helpers)
├── service/          service interfaces
│   └── impl/         business logic
├── exception/       BusinessException + global handler
├── migration/       LegacyDataMigrator (treatedTeeth → normalized teeth)
├── storage/         AttachmentFileStore (UUID keys, traversal-safe)
└── util/             specifications, Jalali calendar, ToothLabelParser (FDI)

src/main/resources/
├── application.yaml
├── messages*.properties   fa + en bundles
└── fonts/                 embedded Vazirmatn TTFs for PDFs
```

## Notes for the desktop client

The client (see [client/](client/)) follows these contract points:

- All endpoints speak JSON (`Content-Type: application/json`), except the
  attachment upload (multipart) and report downloads (PDF bytes).
- Error bodies always carry a stable machine-readable `error` key — the client
  maps it through its own `S` string table for Persian messages.
- `Accept-Language: fa` is sent on every request for Persian error texts.
- Persian search keywords are URL-encoded by the client's HTTP layer.
- The client's Jalali calendar (`client/lib/core/utils/jalali.dart`) is a
  faithful port of the same `jalaali-js` algorithm the backend uses — the two
  never disagree on a date.
