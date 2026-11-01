/// Data models mirroring the DentalDesk backend DTOs.
///
/// JSON field names match the backend exactly (camelCase as produced by
/// Jackson on the server).
library;

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

enum Gender {
  male,
  female;

  static Gender? fromJson(String? value) {
    if (value == null) return null;
    return Gender.values.firstWhere(
      (e) => e.name.toUpperCase() == value.toUpperCase(),
      orElse: () => Gender.male,
    );
  }

  String toJson() => name.toUpperCase();
}

/// The four mouth quadrants, patient's perspective.
enum ToothQuadrant {
  upperRight,
  upperLeft,
  lowerRight,
  lowerLeft;

  static ToothQuadrant? fromJson(String? value) {
    if (value == null) return null;
    final v = value.toUpperCase();
    for (final q in ToothQuadrant.values) {
      if (q.toJson() == v) return q;
    }
    return ToothQuadrant.upperRight;
  }

  String toJson() => switch (this) {
        ToothQuadrant.upperRight => 'UPPER_RIGHT',
        ToothQuadrant.upperLeft => 'UPPER_LEFT',
        ToothQuadrant.lowerRight => 'LOWER_RIGHT',
        ToothQuadrant.lowerLeft => 'LOWER_LEFT',
      };

  /// Persian label used across the UI («بالا راست» …).
  String get faLabel => switch (this) {
        ToothQuadrant.upperRight => 'بالا راست',
        ToothQuadrant.upperLeft => 'بالا چپ',
        ToothQuadrant.lowerRight => 'پایین راست',
        ToothQuadrant.lowerLeft => 'پایین چپ',
      };

  /// Whether the tooth belongs to the upper jaw.
  bool get isUpper =>
      this == ToothQuadrant.upperRight || this == ToothQuadrant.upperLeft;
}

/// Classification of a tooth image: before or after the treatment.
enum ToothImageStage {
  before,
  after;

  static ToothImageStage? fromJson(String? value) {
    if (value == null) return null;
    return ToothImageStage.values.firstWhere(
      (e) => e.name.toUpperCase() == value.toUpperCase(),
      orElse: () => ToothImageStage.before,
    );
  }

  String toJson() => switch (this) {
        ToothImageStage.before => 'BEFORE',
        ToothImageStage.after => 'AFTER',
      };

  String get faLabel =>
      this == ToothImageStage.before ? 'قبل از درمان' : 'بعد از درمان';
}

enum FileType {
  image,
  xRay,
  pdf,
  other;

  String get json => switch (this) {
        FileType.image => 'IMAGE',
        FileType.xRay => 'X_RAY',
        FileType.pdf => 'PDF',
        FileType.other => 'OTHER',
      };

  static FileType fromJson(String value) {
    final v = value.toString().toUpperCase();
    for (final t in FileType.values) {
      if (t.json == v) return t;
    }
    return FileType.other;
  }
}

// ---------------------------------------------------------------------------
// Dental record
// ---------------------------------------------------------------------------

class DentalRecord {
  DentalRecord({
    required this.id,
    this.recordNumber,
    this.hasDrugAllergy,
    this.drugAllergyDescription,
    this.hasFoodAllergy,
    this.foodAllergyDescription,
    this.heartDisease,
    this.highBloodPressure,
    this.diabetes,
    this.hepatitis,
    this.hiv,
    this.thyroidDisease,
    this.bleedingDisorder,
    this.kidneyDisease,
    this.pregnancy,
    this.smoker,
    this.previousSurgery,
    this.specialDisease,
    this.medicalNotes,
    this.chiefComplaint,
    this.orthodonticHistory,
    this.implantHistory,
    this.prosthesisHistory,
    this.scalingHistory,
    this.rootCanalHistory,
    this.gumSurgeryHistory,
    this.jawJointProblem,
    this.teethGrinding,
    this.otherDentalHistory,
    this.consentText,
    this.currentMedication,
    this.consentDate,
    this.patientSignaturePath,
    this.pdfPath,
    this.totalCost,
    this.totalPaid,
    this.totalDebt,
  });

  final int? id;
  final String? recordNumber;
  final bool? hasDrugAllergy;
  final String? drugAllergyDescription;
  final bool? hasFoodAllergy;
  final String? foodAllergyDescription;
  final bool? heartDisease;
  final bool? highBloodPressure;
  final bool? diabetes;
  final bool? hepatitis;
  final bool? hiv;
  final bool? thyroidDisease;
  final bool? bleedingDisorder;
  final bool? kidneyDisease;
  final bool? pregnancy;
  final bool? smoker;
  final bool? previousSurgery;
  final String? specialDisease;
  final String? medicalNotes;
  final String? chiefComplaint;
  final bool? orthodonticHistory;
  final bool? implantHistory;
  final bool? prosthesisHistory;
  final bool? scalingHistory;
  final bool? rootCanalHistory;
  final bool? gumSurgeryHistory;
  final bool? jawJointProblem;
  final bool? teethGrinding;
  final String? otherDentalHistory;
  final String? consentText;
  final String? currentMedication;
  final DateTime? consentDate;
  final String? patientSignaturePath;
  final String? pdfPath;
  final num? totalCost;
  final num? totalPaid;
  final num? totalDebt;

  factory DentalRecord.fromJson(Map<String, dynamic> j) => DentalRecord(
        id: j['id'],
        recordNumber: j['recordNumber'],
        hasDrugAllergy: j['hasDrugAllergy'],
        drugAllergyDescription: j['drugAllergyDescription'],
        hasFoodAllergy: j['hasFoodAllergy'],
        foodAllergyDescription: j['foodAllergyDescription'],
        heartDisease: j['heartDisease'],
        highBloodPressure: j['highBloodPressure'],
        diabetes: j['diabetes'],
        hepatitis: j['hepatitis'],
        hiv: j['hiv'],
        thyroidDisease: j['thyroidDisease'],
        bleedingDisorder: j['bleedingDisorder'],
        kidneyDisease: j['kidneyDisease'],
        pregnancy: j['pregnancy'],
        smoker: j['smoker'],
        previousSurgery: j['previousSurgery'],
        specialDisease: j['specialDisease'],
        medicalNotes: j['medicalNotes'],
        chiefComplaint: j['chiefComplaint'],
        orthodonticHistory: j['orthodonticHistory'],
        implantHistory: j['implantHistory'],
        prosthesisHistory: j['prosthesisHistory'],
        scalingHistory: j['scalingHistory'],
        rootCanalHistory: j['rootCanalHistory'],
        gumSurgeryHistory: j['gumSurgeryHistory'],
        jawJointProblem: j['jawJointProblem'],
        teethGrinding: j['teethGrinding'],
        otherDentalHistory: j['otherDentalHistory'],
        consentText: j['consentText'],
        currentMedication: j['currentMedication'],
        consentDate: j['consentDate'] == null
            ? null
            : DateTime.tryParse('${j['consentDate']}'),
        patientSignaturePath: j['patientSignaturePath'],
        pdfPath: j['pdfPath'],
        totalCost: j['totalCost'],
        totalPaid: j['totalPaid'],
        totalDebt: j['totalDebt'],
      );

  /// The medical flags in display order with their Farsi labels,
  /// used by the patient detail page.
  List<(String, bool?, String?)> get medicalFlags => [
        ('hasDrugAllergy', hasDrugAllergy, drugAllergyDescription),
        ('hasFoodAllergy', hasFoodAllergy, foodAllergyDescription),
        ('heartDisease', heartDisease, null),
        ('highBloodPressure', highBloodPressure, null),
        ('diabetes', diabetes, null),
        ('hepatitis', hepatitis, null),
        ('hiv', hiv, null),
        ('thyroidDisease', thyroidDisease, null),
        ('bleedingDisorder', bleedingDisorder, null),
        ('kidneyDisease', kidneyDisease, null),
        ('pregnancy', pregnancy, null),
        ('smoker', smoker, null),
        ('previousSurgery', previousSurgery, null),
      ];

  List<(String, bool?)> get dentalFlags => [
        ('orthodonticHistory', orthodonticHistory),
        ('implantHistory', implantHistory),
        ('prosthesisHistory', prosthesisHistory),
        ('scalingHistory', scalingHistory),
        ('rootCanalHistory', rootCanalHistory),
        ('gumSurgeryHistory', gumSurgeryHistory),
        ('jawJointProblem', jawJointProblem),
        ('teethGrinding', teethGrinding),
      ];
}

// ---------------------------------------------------------------------------
// Patient
// ---------------------------------------------------------------------------

class Patient {
  Patient({
    required this.id,
    this.firstName,
    this.lastName,
    this.fullName,
    this.mobileNumber,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.isMarried,
    this.nationalCode,
    this.birthDate,
    this.gender,
    this.occupation,
    this.address,
    this.description,
    this.createdAt,
    this.updatedAt,
    this.dentalRecord,
  });

  final int id;
  final String? firstName;
  final String? lastName;
  final String? fullName;
  final String? mobileNumber;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final bool? isMarried;
  final String? nationalCode;
  final DateTime? birthDate;
  final Gender? gender;
  final String? occupation;
  final String? address;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DentalRecord? dentalRecord;

  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
        id: j['id'],
        firstName: j['firstName'],
        lastName: j['lastName'],
        fullName: j['fullName'],
        mobileNumber: j['mobileNumber'],
        emergencyContactName: j['emergencyContactName'],
        emergencyContactPhone: j['emergencyContactPhone'],
        isMarried: j['isMarried'],
        nationalCode: j['nationalCode'],
        birthDate:
            j['birthDate'] == null ? null : DateTime.tryParse('${j['birthDate']}'),
        gender: j['gender'] == null ? null : Gender.fromJson(j['gender']),
        occupation: j['occupation'],
        address: j['address'],
        description: j['description'],
        createdAt: j['createdAt'] == null
            ? null
            : DateTime.tryParse('${j['createdAt']}'),
        updatedAt: j['updatedAt'] == null
            ? null
            : DateTime.tryParse('${j['updatedAt']}'),
        dentalRecord: j['dentalRecord'] == null
            ? null
            : DentalRecord.fromJson(j['dentalRecord']),
      );

  String get displayName => fullName ?? '$firstName $lastName';
}

/// Spring `Page<T>` envelope returned by list endpoints.
class PageData<T> {
  PageData({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.number,
  });

  final List<T> content;
  final int totalElements;
  final int totalPages;
  final int number;

  factory PageData.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) itemFromJson,
  ) {
    return PageData<T>(
      content: (j['content'] as List<dynamic>? ?? [])
          .map((e) => itemFromJson(e as Map<String, dynamic>))
          .toList(),
      totalElements: j['totalElements'] ?? 0,
      totalPages: j['totalPages'] ?? 1,
      number: j['number'] ?? 0,
    );
  }
}

// ---------------------------------------------------------------------------
// Treatment session
// ---------------------------------------------------------------------------

/// Workflow state of a treatment session. A fresh reservation is
/// [scheduled]; the visit later records the outcome together with the
/// cost and treatment details.
enum TreatmentSessionStatus {
  scheduled,
  inProgress,
  completed,
  cancelled,
  noShow;

  static TreatmentSessionStatus? fromJson(String? value) {
    if (value == null) return null;
    final v = value.toUpperCase();
    for (final s in TreatmentSessionStatus.values) {
      if (s.toJson() == v) return s;
    }
    return scheduled;
  }

  String toJson() => switch (this) {
        scheduled => 'SCHEDULED',
        inProgress => 'IN_PROGRESS',
        completed => 'COMPLETED',
        cancelled => 'CANCELLED',
        noShow => 'NO_SHOW',
      };

  /// Persian label, e.g. «زمان‌بندی‌شده».
  String get faLabel => switch (this) {
        scheduled => 'زمان‌بندی‌شده',
        inProgress => 'در حال انجام',
        completed => 'انجام‌شده',
        cancelled => 'لغو شده',
        noShow => 'عدم حضور',
      };
}

class TreatmentSession {
  TreatmentSession({
    required this.id,
    this.patientId,
    this.patientFullName,
    this.recordNumber,
    this.dentalRecordId,
    this.sessionNumber,
    this.treatmentDate,
    this.status = TreatmentSessionStatus.scheduled,
    this.chiefComplaint,
    this.treatmentDescription,
    this.doctorNotes,
    this.sessionCost,
    this.paidAmount,
    this.remainingAmount,
    this.createdAt,
    this.teeth = const [],
  });

  final int id;
  final int? patientId;
  final String? patientFullName;
  final String? recordNumber;
  final int? dentalRecordId;
  final int? sessionNumber;
  final DateTime? treatmentDate;
  final TreatmentSessionStatus? status;
  final String? chiefComplaint;
  final String? treatmentDescription;
  final String? doctorNotes;
  final num? sessionCost;
  final num? paidAmount;
  final num? remainingAmount;
  final DateTime? createdAt;
  final List<TreatmentSessionTooth> teeth;

  factory TreatmentSession.fromJson(Map<String, dynamic> j) =>
      TreatmentSession(
        id: j['id'],
        patientId: j['patientId'],
        patientFullName: j['patientFullName'],
        recordNumber: j['recordNumber'],
        dentalRecordId: j['dentalRecordId'],
        sessionNumber: j['sessionNumber'],
        treatmentDate: j['treatmentDate'] == null
            ? null
            : DateTime.tryParse('${j['treatmentDate']}'),
        status:
            TreatmentSessionStatus.fromJson(j['status']) ??
                TreatmentSessionStatus.scheduled,
        chiefComplaint: j['chiefComplaint'],
        treatmentDescription: j['treatmentDescription'],
        doctorNotes: j['doctorNotes'],
        sessionCost: j['sessionCost'],
        paidAmount: j['paidAmount'],
        remainingAmount: j['remainingAmount'],
        createdAt: j['createdAt'] == null
            ? null
            : DateTime.tryParse('${j['createdAt']}'),
        teeth: (j['teeth'] as List<dynamic>? ?? [])
            .map((e) => TreatmentSessionTooth.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ---------------------------------------------------------------------------
// Treated tooth of a session
// ---------------------------------------------------------------------------

/// One treated tooth of one treatment session, with its before/after
/// images grouped by stage.
class TreatmentSessionTooth {
  TreatmentSessionTooth({
    required this.id,
    this.quadrant,
    this.toothNumber,
    this.description,
    this.notes,
    this.beforeImages = const [],
    this.afterImages = const [],
    this.sessionId,
    this.sessionNumber,
    this.sessionDate,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final ToothQuadrant? quadrant;
  final int? toothNumber;
  final String? description;
  final String? notes;
  final List<Attachment> beforeImages;
  final List<Attachment> afterImages;
  final int? sessionId;
  final int? sessionNumber;
  final DateTime? sessionDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory TreatmentSessionTooth.fromJson(Map<String, dynamic> j) =>
      TreatmentSessionTooth(
        id: j['id'],
        quadrant: ToothQuadrant.fromJson(j['quadrant']),
        toothNumber: j['toothNumber'],
        description: j['toothTreatmentDescription'],
        notes: j['toothNotes'],
        beforeImages: (j['beforeImages'] as List<dynamic>? ?? [])
            .map((e) => Attachment.fromJson(e as Map<String, dynamic>))
            .toList(),
        afterImages: (j['afterImages'] as List<dynamic>? ?? [])
            .map((e) => Attachment.fromJson(e as Map<String, dynamic>))
            .toList(),
        sessionId: j['sessionId'],
        sessionNumber: j['sessionNumber'],
        sessionDate: j['sessionDate'] == null
            ? null
            : DateTime.tryParse('${j['sessionDate']}'),
        createdAt: j['createdAt'] == null
            ? null
            : DateTime.tryParse('${j['createdAt']}'),
        updatedAt: j['updatedAt'] == null
            ? null
            : DateTime.tryParse('${j['updatedAt']}'),
      );

  /// «بالا راست ۳» — the Persian label of the tooth.
  String get faLabel {
    final number = toothNumber ?? 0;
    return '${quadrant?.faLabel ?? ''} ${_faDigits(number)}'.trim();
  }

  int get imageCount => beforeImages.length + afterImages.length;

  static String _faDigits(int value) {
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return value
        .toString()
        .split('')
        .map((d) => fa[int.parse(d)])
        .join();
  }
}

// ---------------------------------------------------------------------------
// Attachment (before/after tooth image)
// ---------------------------------------------------------------------------

class Attachment {
  Attachment({
    required this.id,
    this.title,
    this.fileName,
    this.fileSize,
    this.fileType,
    this.stage,
    this.toothId,
    this.sessionId,
    this.uploadedAt,
  });

  final int id;
  final String? title;
  final String? fileName;
  final num? fileSize;
  final FileType? fileType;
  final ToothImageStage? stage;
  final int? toothId;
  final int? sessionId;
  final DateTime? uploadedAt;

  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment(
        id: j['id'],
        title: j['title'],
        fileName: j['fileName'],
        fileSize: j['fileSize'],
        fileType: j['fileType'] == null ? null : FileType.fromJson(j['fileType']),
        stage: ToothImageStage.fromJson(j['stage']),
        toothId: j['toothId'],
        sessionId: j['sessionId'],
        uploadedAt: j['uploadedAt'] == null
            ? null
            : DateTime.tryParse('${j['uploadedAt']}'),
      );
}

// ---------------------------------------------------------------------------
// Clinic setting
// ---------------------------------------------------------------------------

class ClinicSetting {
  ClinicSetting({
    this.id,
    this.clinicName,
    this.dentistName,
    this.specialty,
    this.medicalCouncilNumber,
    this.phoneNumber,
    this.mobileNumber,
    this.address,
    this.logoPath,
    this.stampPath,
    this.signaturePath,
  });

  final int? id;
  final String? clinicName;
  final String? dentistName;
  final String? specialty;
  final String? medicalCouncilNumber;
  final String? phoneNumber;
  final String? mobileNumber;
  final String? address;
  final String? logoPath;
  final String? stampPath;
  final String? signaturePath;

  factory ClinicSetting.fromJson(Map<String, dynamic> j) => ClinicSetting(
        id: j['id'],
        clinicName: j['clinicName'],
        dentistName: j['dentistName'],
        specialty: j['specialty'],
        medicalCouncilNumber: j['medicalCouncilNumber'],
        phoneNumber: j['phoneNumber'],
        mobileNumber: j['mobileNumber'],
        address: j['address'],
        logoPath: j['logoPath'],
        stampPath: j['stampPath'],
        signaturePath: j['signaturePath'],
      );

  Map<String, dynamic> toRequestJson() => {
        'clinicName': clinicName,
        'dentistName': dentistName,
        'specialty': specialty,
        'medicalCouncilNumber': medicalCouncilNumber,
        'phoneNumber': phoneNumber,
        'mobileNumber': mobileNumber,
        'address': address,
      };
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

/// One Jalali month of a dashboard chart.
class MonthlyStat {
  MonthlyStat({
    required this.jalaliYear,
    required this.jalaliMonth,
    this.count,
    this.amount,
  });

  final int jalaliYear;
  final int jalaliMonth;
  final int? count;
  final num? amount;

  factory MonthlyStat.fromJson(Map<String, dynamic> j) => MonthlyStat(
        jalaliYear: j['jalaliYear'] ?? 0,
        jalaliMonth: j['jalaliMonth'] ?? 0,
        count: j['count'],
        amount: j['amount'],
      );
}

class DashboardStats {
  DashboardStats({
    required this.totalPatients,
    required this.newPatientsThisMonth,
    required this.totalDebt,
    required this.monthIncome,
    required this.monthlyNewPatients,
    required this.monthlyIncome,
  });

  final int totalPatients;
  final int newPatientsThisMonth;
  final num totalDebt;
  final num monthIncome;
  final List<MonthlyStat> monthlyNewPatients;
  final List<MonthlyStat> monthlyIncome;

  factory DashboardStats.fromJson(Map<String, dynamic> j) => DashboardStats(
        totalPatients: j['totalPatients'] ?? 0,
        newPatientsThisMonth: j['newPatientsThisMonth'] ?? 0,
        totalDebt: j['totalDebt'] ?? 0,
        monthIncome: j['monthIncome'] ?? 0,
        monthlyNewPatients: (j['monthlyNewPatients'] as List<dynamic>? ?? [])
            .map((e) => MonthlyStat.fromJson(e as Map<String, dynamic>))
            .toList(),
        monthlyIncome: (j['monthlyIncome'] as List<dynamic>? ?? [])
            .map((e) => MonthlyStat.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ---------------------------------------------------------------------------
// Debtors
// ---------------------------------------------------------------------------

class DebtorEntry {
  DebtorEntry({
    this.patientId,
    this.patientFullName,
    this.recordNumber,
    this.totalCost,
    this.totalPaid,
    this.totalDebt,
  });

  final int? patientId;
  final String? patientFullName;
  final String? recordNumber;
  final num? totalCost;
  final num? totalPaid;
  final num? totalDebt;

  factory DebtorEntry.fromJson(Map<String, dynamic> j) => DebtorEntry(
        patientId: j['patientId'],
        patientFullName: j['patientFullName'],
        recordNumber: j['recordNumber'],
        totalCost: j['totalCost'],
        totalPaid: j['totalPaid'],
        totalDebt: j['totalDebt'],
      );
}

/// Patients with an outstanding balance — the «debtors only» filter of
/// the patient directory (patient-management data, not a report).
class DebtorList {
  DebtorList({required this.entries, required this.grandTotalDebt});

  final List<DebtorEntry> entries;
  final num grandTotalDebt;

  factory DebtorList.fromJson(Map<String, dynamic> j) => DebtorList(
        entries: (j['entries'] as List<dynamic>? ?? [])
            .map((e) => DebtorEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        grandTotalDebt: j['grandTotalDebt'] ?? 0,
      );
}
