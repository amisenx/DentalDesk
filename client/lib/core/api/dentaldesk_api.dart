import 'api_client.dart';
import 'models.dart';
import '../utils/fa.dart';

/// Typed access to every DentalDesk backend endpoint.
///
/// A singleton: shares one [ApiClient] (and its HTTP connection pool)
/// across the whole app.
class DentalDeskApi {
  DentalDeskApi._({ApiClient? client}) : _client = client ?? ApiClient();

  static final DentalDeskApi instance = DentalDeskApi._();

  factory DentalDeskApi() => instance;

  final ApiClient _client;

  // ---------------------------------------------------------------- patients

  /// [field] scopes the search server-side: name / mobile /
  /// nationalCode / recordNumber. Null searches every field.
  Future<PageData<Patient>> listPatients(
    String baseUrl, {
    int page = 0,
    int size = 20,
    String? keyword,
    String? field,
  }) async {
    final query = <String, String>{'page': '$page', 'size': '$size'};
    final path = keyword == null || keyword.trim().isEmpty
        ? '/api/patients'
        : '/api/patients/search';
    if (keyword != null && keyword.trim().isNotEmpty) {
      query['keyword'] = keyword.trim();
      if (field != null) {
        query['field'] = field;
      }
    }
    final json = await _client.getJson(baseUrl, path, query: query);
    return PageData.fromJson(json, Patient.fromJson);
  }

  Future<Patient> getPatient(String baseUrl, int id) async {
    final json = await _client.getJson(baseUrl, '/api/patients/$id');
    return Patient.fromJson(json);
  }

  Future<Patient> registerPatient(
    String baseUrl, {
    required Map<String, dynamic> patient,
    required Map<String, dynamic> dentalRecord,
  }) async {
    final json = await _client.postJson(baseUrl, '/api/patients', {
      'patient': patient,
      'dentalRecord': dentalRecord,
    });
    return Patient.fromJson(json);
  }

  Future<Patient> updatePatient(
    String baseUrl, {
    required int patientId,
    required Map<String, dynamic> patient,
    Map<String, dynamic>? dentalRecord,
  }) async {
    final body = <String, dynamic>{
      'patientId': patientId,
      'patient': patient,
    };
    if (dentalRecord != null) {
      body['dentalRecord'] = dentalRecord;
    }
    final json =
        await _client.putJson(baseUrl, '/api/patients/$patientId', body);
    return Patient.fromJson(json);
  }

  Future<void> deletePatient(String baseUrl, int id) =>
      _client.delete(baseUrl, '/api/patients/$id');

  /// Patients with an outstanding balance — the «debtors only»
  /// filter of the patient directory.
  Future<DebtorList> debtors(String baseUrl) async {
    final json = await _client.getJson(baseUrl, '/api/patients/debtors');
    return DebtorList.fromJson(json);
  }

  // -------------------------------------------------------------- sessions

  Future<List<TreatmentSession>> patientSessions(
      String baseUrl, int patientId) async {
    final items = await _client
        .getJsonList(baseUrl, '/api/treatment-sessions/patient/$patientId');
    return items
        .map((e) => TreatmentSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// One session with its teeth and their images.
  Future<TreatmentSession> getSession(String baseUrl, int sessionId) async {
    final json =
        await _client.getJson(baseUrl, '/api/treatment-sessions/$sessionId');
    return TreatmentSession.fromJson(json);
  }

  /// Reserves a new session: only patient + date + time are needed.
  /// The cost and treatment details are recorded later, when the
  /// patient actually visits ([updateSession]).
  Future<TreatmentSession> createSession(
    String baseUrl, {
    required int patientId,
    required DateTime treatmentDate,
    num? sessionCost,
    num? paidAmount,
    String? chiefComplaint,
    String? treatmentDescription,
    String? doctorNotes,
  }) async {
    final json = await _client.postJson(baseUrl, '/api/treatment-sessions', {
      'patientId': patientId,
      'treatmentDate': treatmentDate.toIso8601String(),
      if (sessionCost != null) 'sessionCost': sessionCost,
      if (paidAmount != null) 'paidAmount': paidAmount,
      if (_has(chiefComplaint)) 'chiefComplaint': chiefComplaint!.trim(),
      if (_has(treatmentDescription))
        'treatmentDescription': treatmentDescription!.trim(),
      if (_has(doctorNotes)) 'doctorNotes': doctorNotes!.trim(),
    });
    return TreatmentSession.fromJson(json);
  }

  /// Records the visit: status, cost, payment and treatment details
  /// of an existing session.
  Future<TreatmentSession> updateSession(
    String baseUrl, {
    required int sessionId,
    DateTime? treatmentDate,
    TreatmentSessionStatus? status,
    num? sessionCost,
    num? paidAmount,
    String? chiefComplaint,
    String? treatmentDescription,
    String? doctorNotes,
  }) async {
    final json =
        await _client.putJson(baseUrl, '/api/treatment-sessions/$sessionId', {
      if (treatmentDate != null) 'treatmentDate': treatmentDate.toIso8601String(),
      if (status != null) 'status': status.toJson(),
      if (sessionCost != null) 'sessionCost': sessionCost,
      if (paidAmount != null) 'paidAmount': paidAmount,
      if (chiefComplaint != null) 'chiefComplaint': chiefComplaint,
      if (treatmentDescription != null)
        'treatmentDescription': treatmentDescription,
      if (doctorNotes != null) 'doctorNotes': doctorNotes,
    });
    return TreatmentSession.fromJson(json);
  }

  Future<void> deleteSession(String baseUrl, int id) =>
      _client.delete(baseUrl, '/api/treatment-sessions/$id');

  /// Cross-patient session search (the management page). Every
  /// criterion is optional; the record number is digit-normalized,
  /// the patient name matches first/last name substrings.
  Future<List<TreatmentSession>> searchSessions(
    String baseUrl, {
    DateTime? from,
    DateTime? to,
    String? recordNumber,
    String? patientName,
    TreatmentSessionStatus? status,
  }) async {
    final items = await _client.getJsonList(
      baseUrl,
      '/api/treatment-sessions/search',
      query: {
        if (from != null)
          'from': '${from.year}-${_two(from.month)}-${_two(from.day)}',
        if (to != null)
          'to': '${to.year}-${_two(to.month)}-${_two(to.day)}',
        if (_has(recordNumber)) 'recordNumber': enDigits(recordNumber!.trim()),
        if (_has(patientName)) 'patientName': patientName!.trim(),
        if (status != null) 'status': status.toJson(),
      },
    );
    return items
        .map((e) => TreatmentSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// All sessions of one calendar day, chronologically — the
  /// dashboard's "today's sessions" section.
  Future<List<TreatmentSession>> daySessions(
      String baseUrl, DateTime day) async {
    final items = await _client.getJsonList(
      baseUrl,
      '/api/treatment-sessions/day/${day.year}-${_two(day.month)}-${_two(day.day)}',
    );
    return items
        .map((e) => TreatmentSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  // ------------------------------------------------------------------- teeth

  /// Treated teeth of one session.
  Future<List<TreatmentSessionTooth>> sessionTeeth(
      String baseUrl, int sessionId) async {
    final items =
        await _client.getJsonList(baseUrl, '/api/treatment-sessions/$sessionId/teeth');
    return items
        .map((e) => TreatmentSessionTooth.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Adds one or several teeth to a session in one request. The
  /// backend answers with a JSON array — [postJsonList] keeps the
  /// list intact (the map-typed [ApiClient.postJson] would swallow
  /// it and break the cast here).
  Future<List<TreatmentSessionTooth>> addTeeth(
    String baseUrl,
    int sessionId, {
    required List<({ToothQuadrant quadrant, int toothNumber, String? description, String? notes})> teeth,
  }) async {
    final json = await _client.postJsonList(
      baseUrl,
      '/api/treatment-sessions/$sessionId/teeth',
      teeth
          .map((t) => {
                'quadrant': t.quadrant.toJson(),
                'toothNumber': t.toothNumber,
                if (_has(t.description))
                  'toothTreatmentDescription': t.description!.trim(),
                if (_has(t.notes)) 'toothNotes': t.notes!.trim(),
              })
          .toList(),
    );
    return json
        .map((e) => TreatmentSessionTooth.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Updates the description / notes of one treated tooth. Quadrant and
  /// tooth number are immutable.
  Future<TreatmentSessionTooth> updateTooth(
    String baseUrl, {
    required int sessionId,
    required int toothId,
    required ToothQuadrant quadrant,
    required int toothNumber,
    String? description,
    String? notes,
  }) async {
    final json = await _client.putJson(
      baseUrl,
      '/api/treatment-sessions/$sessionId/teeth/$toothId',
      {
        'quadrant': quadrant.toJson(),
        'toothNumber': toothNumber,
        if (description != null) 'toothTreatmentDescription': description,
        if (notes != null) 'toothNotes': notes,
      },
    );
    return TreatmentSessionTooth.fromJson(json);
  }

  Future<void> deleteTooth(String baseUrl, int sessionId, int toothId) =>
      _client.delete(baseUrl, '/api/treatment-sessions/$sessionId/teeth/$toothId');

  /// Treatment history of one tooth of one patient.
  Future<List<TreatmentSessionTooth>> toothHistory(
    String baseUrl, {
    required int patientId,
    required ToothQuadrant quadrant,
    required int toothNumber,
  }) async {
    final items = await _client.getJsonList(
      baseUrl,
      '/api/treatment-sessions/tooth-history',
      query: {
        'patientId': '$patientId',
        'quadrant': quadrant.toJson(),
        'toothNumber': '$toothNumber',
      },
    );
    return items
        .map((e) => TreatmentSessionTooth.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------------------------------------------------- tooth images

  Future<List<Attachment>> patientAttachments(
      String baseUrl, int patientId) async {
    final items =
        await _client.getJsonList(baseUrl, '/api/attachments/patient/$patientId');
    return items
        .map((e) => Attachment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Uploads one before/after image of a treated tooth. The server
  /// validates the real image content (JPEG / PNG only).
  Future<Attachment> uploadToothImage(
    String baseUrl, {
    required int sessionId,
    required int toothId,
    required ToothImageStage stage,
    required List<int> fileBytes,
    required String fileName,
    String? title,
  }) async {
    final json = await _client.uploadMultipart(
      baseUrl,
      '/api/treatment-sessions/$sessionId/teeth/$toothId/images',
      fieldName: 'file',
      fileName: fileName,
      fileBytes: fileBytes,
      fields: {
        'stage': stage.toJson(),
        if (_has(title)) 'title': title!.trim(),
      },
    );
    return Attachment.fromJson(json);
  }

  Future<void> deleteAttachment(String baseUrl, int id) =>
      _client.delete(baseUrl, '/api/attachments/$id');

  /// Raw image bytes for a thumbnail or download.
  Future<List<int>> downloadAttachment(String baseUrl, int id) async {
    final response =
        await _client.download(baseUrl, '/api/attachments/$id/download');
    return response.bodyBytes;
  }

  // ---------------------------------------------------------------- reports

  /// Comprehensive medical record report of one patient (PDF bytes).
  Future<List<int>> patientRecordReport(String baseUrl, int patientId) =>
      reportPdf(baseUrl, '/api/reports/patient-record/$patientId');

  /// Comprehensive report of one treatment session (PDF bytes).
  Future<List<int>> sessionReport(String baseUrl, int sessionId) =>
      reportPdf(baseUrl, '/api/reports/session/$sessionId');

  /// Downloads report PDF bytes.
  Future<List<int>> reportPdf(String baseUrl, String path) async {
    final response = await _client.download(baseUrl, path);
    return response.bodyBytes;
  }

  // --------------------------------------------------------------- dashboard

  Future<DashboardStats> dashboard(String baseUrl) async {
    final json = await _client.getJson(baseUrl, '/api/dashboard');
    return DashboardStats.fromJson(json);
  }

  // ---------------------------------------------------------- clinic setting

  /// Returns null when no clinic setting exists yet (HTTP 404).
  Future<ClinicSetting?> getClinicSetting(String baseUrl) async {
    try {
      final json = await _client.getJson(baseUrl, '/api/clinic-settings');
      return ClinicSetting.fromJson(json);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  Future<ClinicSetting> saveClinicSetting(
      String baseUrl, ClinicSetting setting) async {
    final json = await _client.postJson(
        baseUrl, '/api/clinic-settings', setting.toRequestJson());
    return ClinicSetting.fromJson(json);
  }

  Future<ClinicSetting> updateClinicSetting(
      String baseUrl, ClinicSetting setting) async {
    final json = await _client.putJson(
        baseUrl, '/api/clinic-settings', setting.toRequestJson());
    return ClinicSetting.fromJson(json);
  }

  // ----------------------------------------------------------------- backup

  static const _backupTimeout = Duration(minutes: 5);

  Future<BackupStatusInfo> backupStatus(String baseUrl) async {
    final json = await _client.getJson(baseUrl, '/api/backup/status');
    return BackupStatusInfo.fromJson(json);
  }

  Future<BackupSettingsInfo> backupSettings(String baseUrl) async {
    final json = await _client.getJson(baseUrl, '/api/backup/settings');
    return BackupSettingsInfo.fromJson(json);
  }

  Future<BackupSettingsInfo> updateBackupSettings(
    String baseUrl,
    Map<String, dynamic> body,
  ) async {
    final json = await _client.putJson(baseUrl, '/api/backup/settings', body);
    return BackupSettingsInfo.fromJson(json);
  }

  Future<BackupJob> createBackup(String baseUrl) async {
    final json = await _client.postJson(baseUrl, '/api/backup', const {});
    return BackupJob.fromJson(json);
  }

  Future<BackupJob> backupJob(String baseUrl, String id) async {
    final json = await _client.getJson(baseUrl, '/api/backup/jobs/$id');
    return BackupJob.fromJson(json);
  }

  Future<List<BackupRecordInfo>> backupHistory(String baseUrl) async {
    final items = await _client.getJsonList(baseUrl, '/api/backup/history');
    return items
        .map((e) => BackupRecordInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteBackup(String baseUrl, int id) =>
      _client.delete(baseUrl, '/api/backup/history/$id');

  Future<BackupJob> inspectBackup(
    String baseUrl, {
    required String path,
    String? passphrase,
  }) async {
    final json = await _client.postJson(
      baseUrl,
      '/api/backup/inspect',
      {
        'path': path,
        if (passphrase != null && passphrase.isNotEmpty) 'passphrase': passphrase,
      },
      timeout: _backupTimeout,
    );
    return BackupJob.fromJson(json);
  }

  Future<BackupJob> restoreBackup(
    String baseUrl, {
    required String path,
    required String passphrase,
  }) async {
    final json = await _client.postJson(
      baseUrl,
      '/api/backup/restore',
      {
        'path': path,
        'passphrase': passphrase,
        'confirm': true,
      },
      timeout: _backupTimeout,
    );
    return BackupJob.fromJson(json);
  }

  // ----------------------------------------------------------------- helpers

  static bool _has(String? s) => s != null && s.trim().isNotEmpty;
}
