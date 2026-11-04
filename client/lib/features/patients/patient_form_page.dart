import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/utils/fa.dart';
import '../../core/widgets/dd_widgets.dart';

/// Registration / edit form for a patient and their dental record.
///
/// When [existing] is null a new patient is registered; otherwise the
/// given patient is updated.
class PatientFormPage extends StatefulWidget {
  const PatientFormPage({super.key, this.existing});

  final Patient? existing;

  @override
  State<PatientFormPage> createState() => _PatientFormPageState();
}

class _PatientFormPageState extends State<PatientFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _mobile;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyPhone;
  late final TextEditingController _nationalCode;
  late final TextEditingController _occupation;
  late final TextEditingController _address;
  late final TextEditingController _description;
  late final TextEditingController _drugAllergy;
  late final TextEditingController _foodAllergy;
  late final TextEditingController _specialDisease;
  late final TextEditingController _medication;
  late final TextEditingController _chiefComplaint;
  late final TextEditingController _otherDental;

  late Gender? _gender;
  late bool? _married;

  /// New registrations: whether the operator types a custom record
  /// number. Otherwise the backend generates a sequential one.
  bool _customRecordNumber = false;
  late final TextEditingController _recordNumber;

  // Medical flags
  late bool _heart, _bp, _diabetes, _hepatitis, _hiv, _thyroid,
      _bleeding, _kidney, _pregnancy, _smoker, _surgery, _drugAllergyFlag,
      _foodAllergyFlag;
  // Dental flags
  late bool _ortho, _implant, _prosthesis, _scaling, _rootCanal, _gumSurgery,
      _jawJoint, _grinding;

  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    final r = p?.dentalRecord;
    _firstName = TextEditingController(text: p?.firstName ?? '');
    _lastName = TextEditingController(text: p?.lastName ?? '');
    _mobile = TextEditingController(text: p?.mobileNumber ?? '');
    _emergencyName = TextEditingController(text: p?.emergencyContactName ?? '');
    _emergencyPhone = TextEditingController(text: p?.emergencyContactPhone ?? '');
    _nationalCode = TextEditingController(text: p?.nationalCode ?? '');
    _occupation = TextEditingController(text: p?.occupation ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _drugAllergy = TextEditingController(text: r?.drugAllergyDescription ?? '');
    _foodAllergy = TextEditingController(text: r?.foodAllergyDescription ?? '');
    _specialDisease = TextEditingController(text: r?.specialDisease ?? '');
    _medication = TextEditingController(text: r?.currentMedication ?? '');
    _chiefComplaint = TextEditingController(text: r?.chiefComplaint ?? '');
    _otherDental = TextEditingController(text: r?.otherDentalHistory ?? '');

    _gender = p?.gender;
    _married = p?.isMarried;

    _recordNumber = TextEditingController(
      text: _isEdit ? (p?.dentalRecord?.recordNumber ?? '') : '',
    );

    _heart = r?.heartDisease ?? false;
    _bp = r?.highBloodPressure ?? false;
    _diabetes = r?.diabetes ?? false;
    _hepatitis = r?.hepatitis ?? false;
    _hiv = r?.hiv ?? false;
    _thyroid = r?.thyroidDisease ?? false;
    _bleeding = r?.bleedingDisorder ?? false;
    _kidney = r?.kidneyDisease ?? false;
    _pregnancy = r?.pregnancy ?? false;
    _smoker = r?.smoker ?? false;
    _surgery = r?.previousSurgery ?? false;
    _drugAllergyFlag = r?.hasDrugAllergy ?? false;
    _foodAllergyFlag = r?.hasFoodAllergy ?? false;

    _ortho = r?.orthodonticHistory ?? false;
    _implant = r?.implantHistory ?? false;
    _prosthesis = r?.prosthesisHistory ?? false;
    _scaling = r?.scalingHistory ?? false;
    _rootCanal = r?.rootCanalHistory ?? false;
    _gumSurgery = r?.gumSurgeryHistory ?? false;
    _jawJoint = r?.jawJointProblem ?? false;
    _grinding = r?.teethGrinding ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _firstName, _lastName, _mobile, _emergencyName, _emergencyPhone,
      _nationalCode, _occupation, _address, _description, _drugAllergy,
      _foodAllergy, _specialDisease, _medication, _chiefComplaint,
      _otherDental, _recordNumber,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await context.api.updatePatient(
          context.baseUrl,
          patientId: widget.existing!.id,
          patient: _patientJson(),
          dentalRecord: _recordJson(),
        );
      } else {
        await context.api.registerPatient(
          context.baseUrl,
          patient: _patientJson(),
          dentalRecord: _recordJson(),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(S.patientSaved)));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Map<String, dynamic> _patientJson() => {
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'mobileNumber': _mobile.text.trim(),
        if (_emergencyName.text.trim().isNotEmpty)
          'emergencyContactName': _emergencyName.text.trim(),
        if (_emergencyPhone.text.trim().isNotEmpty)
          'emergencyContactPhone': _emergencyPhone.text.trim(),
        if (_married != null) 'isMarried': _married,
        if (_nationalCode.text.trim().isNotEmpty)
          'nationalCode': _nationalCode.text.trim(),
        if (_gender != null) 'gender': _gender!.toJson(),
        if (_occupation.text.trim().isNotEmpty)
          'occupation': _occupation.text.trim(),
        if (_address.text.trim().isNotEmpty) 'address': _address.text.trim(),
        if (_description.text.trim().isNotEmpty)
          'description': _description.text.trim(),
      };

  Map<String, dynamic> _recordJson() => {
        if (_isEdit) 'dentalRecordId': widget.existing!.dentalRecord!.id,
        // The record number is permanent once assigned; only a new
        // registration may set a custom one.
        if (!_isEdit && _customRecordNumber)
          // Record numbers are always stored in English digits even
          // when typed with a Persian keyboard layout.
          'recordNumber': enDigits(_recordNumber.text.trim()),
        'hasDrugAllergy': _drugAllergyFlag,
        if (_drugAllergyFlag && _drugAllergy.text.trim().isNotEmpty)
          'drugAllergyDescription': _drugAllergy.text.trim(),
        'hasFoodAllergy': _foodAllergyFlag,
        if (_foodAllergyFlag && _foodAllergy.text.trim().isNotEmpty)
          'foodAllergyDescription': _foodAllergy.text.trim(),
        'heartDisease': _heart,
        'highBloodPressure': _bp,
        'diabetes': _diabetes,
        'hepatitis': _hepatitis,
        'hiv': _hiv,
        'thyroidDisease': _thyroid,
        'bleedingDisorder': _bleeding,
        'kidneyDisease': _kidney,
        'pregnancy': _pregnancy,
        'smoker': _smoker,
        'previousSurgery': _surgery,
        if (_specialDisease.text.trim().isNotEmpty)
          'specialDisease': _specialDisease.text.trim(),
        if (_medication.text.trim().isNotEmpty)
          'currentMedication': _medication.text.trim(),
        if (_chiefComplaint.text.trim().isNotEmpty)
          'chiefComplaint': _chiefComplaint.text.trim(),
        'orthodonticHistory': _ortho,
        'implantHistory': _implant,
        'prosthesisHistory': _prosthesis,
        'scalingHistory': _scaling,
        'rootCanalHistory': _rootCanal,
        'gumSurgeryHistory': _gumSurgery,
        'jawJointProblem': _jawJoint,
        'teethGrinding': _grinding,
        if (_otherDental.text.trim().isNotEmpty)
          'otherDentalHistory': _otherDental.text.trim(),
      };

  InputDecoration _dec(String hint) =>
      InputDecoration(hintText: hint);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DDColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_isEdit ? S.editPatient : S.registerPatient,
            style: const TextStyle(fontSize: 16)),
        leading: BackButton(color: DDColors.text),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(26, 8, 26, 40),
              children: [
                DDFormSection(
                  title: S.personalInfo,
                  icon: Icons.person_rounded,
                  child: Column(
                    children: [
                      Row(children: [
                        Expanded(
                          child: _LabeledField(
                            label: S.firstName,
                            required: true,
                            child: TextFormField(
                              controller: _firstName,
                              decoration: _dec(S.firstName),
                              validator: (v) =>
                                  v == null || v.trim().isEmpty
                                      ? S.required
                                      : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: S.lastName,
                            required: true,
                            child: TextFormField(
                              controller: _lastName,
                              decoration: _dec(S.lastName),
                              validator: (v) =>
                                  v == null || v.trim().isEmpty
                                      ? S.required
                                      : null,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _LabeledField(
                            label: S.mobile,
                            required: true,
                            child: TextFormField(
                              controller: _mobile,
                              keyboardType: TextInputType.phone,
                              decoration: _dec('۰۹۱۲…'),
                              validator: (v) {
                                final t = v?.trim() ?? '';
                                if (t.isEmpty) return S.required;
                                if (!RegExp(r'^09\d{9}$').hasMatch(t)) {
                                  return 'شماره موبایل معتبر نیست';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: S.nationalCode,
                            child: TextFormField(
                              controller: _nationalCode,
                              keyboardType: TextInputType.number,
                              decoration: _dec('کد ۱۰ رقمی'),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      // Record number: permanent in edit mode, optional
                      // custom value on registration.
                      if (_isEdit) ...[
                        _LabeledField(
                          label: S.recordNumber,
                          child: TextFormField(
                            controller: _recordNumber,
                            readOnly: true,
                            decoration: _dec(S.recordNumber).copyWith(
                              fillColor: DDColors.surfaceLavender,
                              filled: true,
                              helperText: S.customRecordNumberHint,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ] else ...[
                        Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _customRecordNumber,
                                onChanged: (v) => setState(
                                    () => _customRecordNumber = v ?? false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              S.customRecordNumber,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        if (_customRecordNumber) ...[
                          const SizedBox(height: 10),
                          _LabeledField(
                            label: S.recordNumber,
                            required: true,
                            child: TextFormField(
                              controller: _recordNumber,
                              decoration:
                                  _dec('مثلاً DD-۱۴۰۴-۰۷'),
                              validator: (v) {
                                final t = v?.trim() ?? '';
                                if (t.isEmpty) return S.required;
                                if (t.length < 3 || t.length > 50) {
                                  return 'شماره پرونده باید بین ۳ تا ۵۰ کاراکتر باشد';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                      ],
                      Row(children: [
                        Expanded(
                          child: _LabeledField(
                            label: S.gender,
                            child: SegmentedButton<Gender?>(
                              segments: const [
                                ButtonSegment(
                                  value: Gender.female,
                                  label: Text(S.female),
                                ),
                                ButtonSegment(
                                  value: Gender.male,
                                  label: Text(S.male),
                                ),
                              ],
                              selected: {_gender},
                              onSelectionChanged: (s) =>
                                  setState(() => _gender = s.first),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: S.married,
                            child: SegmentedButton<bool?>(
                              segments: const [
                                ButtonSegment(value: true, label: Text(S.yes)),
                                ButtonSegment(value: false, label: Text(S.no)),
                              ],
                              selected: {_married},
                              onSelectionChanged: (s) =>
                                  setState(() => _married = s.first),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _LabeledField(
                            label: S.emergencyContact,
                            child: TextFormField(
                              controller: _emergencyName,
                              decoration: _dec(S.emergencyContact),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: '${S.emergencyContact} — ${S.mobile}',
                            child: TextFormField(
                              controller: _emergencyPhone,
                              keyboardType: TextInputType.phone,
                              decoration: _dec('۰۹۱۲…'),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      _LabeledField(
                        label: S.occupation,
                        child: TextFormField(
                          controller: _occupation,
                          decoration: _dec(S.occupation),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _LabeledField(
                        label: S.address,
                        child: TextFormField(
                          controller: _address,
                          decoration: _dec(S.address),
                          minLines: 2,
                          maxLines: 3,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _LabeledField(
                        label: S.description,
                        child: TextFormField(
                          controller: _description,
                          decoration: _dec(S.description),
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                DDFormSection(
                  title: S.medicalSection,
                  icon: Icons.monitor_heart_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FlagChip(
                            label: S.drugAllergy,
                            value: _drugAllergyFlag,
                            onChanged: (v) =>
                                setState(() => _drugAllergyFlag = v ?? false),
                          ),
                          FlagChip(
                            label: S.foodAllergy,
                            value: _foodAllergyFlag,
                            onChanged: (v) =>
                                setState(() => _foodAllergyFlag = v ?? false),
                          ),
                          FlagChip(
                            label: S.heartDisease,
                            value: _heart,
                            onChanged: (v) => setState(() => _heart = v ?? false),
                          ),
                          FlagChip(
                            label: S.highBloodPressure,
                            value: _bp,
                            onChanged: (v) => setState(() => _bp = v ?? false),
                          ),
                          FlagChip(
                            label: S.diabetes,
                            value: _diabetes,
                            onChanged: (v) => setState(() => _diabetes = v ?? false),
                          ),
                          FlagChip(
                            label: S.hepatitis,
                            value: _hepatitis,
                            onChanged: (v) => setState(() => _hepatitis = v ?? false),
                          ),
                          FlagChip(
                            label: S.hiv,
                            value: _hiv,
                            onChanged: (v) => setState(() => _hiv = v ?? false),
                          ),
                          FlagChip(
                            label: S.thyroidDisease,
                            value: _thyroid,
                            onChanged: (v) => setState(() => _thyroid = v ?? false),
                          ),
                          FlagChip(
                            label: S.bleedingDisorder,
                            value: _bleeding,
                            onChanged: (v) => setState(() => _bleeding = v ?? false),
                          ),
                          FlagChip(
                            label: S.kidneyDisease,
                            value: _kidney,
                            onChanged: (v) => setState(() => _kidney = v ?? false),
                          ),
                          FlagChip(
                            label: S.pregnancy,
                            value: _pregnancy,
                            onChanged: (v) => setState(() => _pregnancy = v ?? false),
                          ),
                          FlagChip(
                            label: S.smoker,
                            value: _smoker,
                            onChanged: (v) => setState(() => _smoker = v ?? false),
                          ),
                          FlagChip(
                            label: S.previousSurgery,
                            value: _surgery,
                            onChanged: (v) => setState(() => _surgery = v ?? false),
                          ),
                        ],
                      ),
                      if (_drugAllergyFlag) ...[
                        const SizedBox(height: 12),
                        _LabeledField(
                          label: '${S.drugAllergy} — ${S.allergyDescription}',
                          child: TextFormField(
                            controller: _drugAllergy,
                            decoration: _dec(S.allergyDescription),
                          ),
                        ),
                      ],
                      if (_foodAllergyFlag) ...[
                        const SizedBox(height: 12),
                        _LabeledField(
                          label: '${S.foodAllergy} — ${S.allergyDescription}',
                          child: TextFormField(
                            controller: _foodAllergy,
                            decoration: _dec(S.allergyDescription),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _LabeledField(
                            label: S.specialDisease,
                            child: TextFormField(
                              controller: _specialDisease,
                              decoration: _dec(S.specialDisease),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _LabeledField(
                            label: S.currentMedication,
                            child: TextFormField(
                              controller: _medication,
                              decoration: _dec(S.currentMedication),
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      _LabeledField(
                        label: S.chiefComplaint,
                        child: TextFormField(
                          controller: _chiefComplaint,
                          decoration: _dec(S.chiefComplaint),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                DDFormSection(
                  title: S.dentalSection,
                  icon: Icons.medical_services_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FlagChip(
                            label: S.orthodontic,
                            value: _ortho,
                            onChanged: (v) => setState(() => _ortho = v ?? false),
                          ),
                          FlagChip(
                            label: S.implant,
                            value: _implant,
                            onChanged: (v) => setState(() => _implant = v ?? false),
                          ),
                          FlagChip(
                            label: S.prosthesis,
                            value: _prosthesis,
                            onChanged: (v) => setState(() => _prosthesis = v ?? false),
                          ),
                          FlagChip(
                            label: S.scaling,
                            value: _scaling,
                            onChanged: (v) => setState(() => _scaling = v ?? false),
                          ),
                          FlagChip(
                            label: S.rootCanal,
                            value: _rootCanal,
                            onChanged: (v) => setState(() => _rootCanal = v ?? false),
                          ),
                          FlagChip(
                            label: S.gumSurgery,
                            value: _gumSurgery,
                            onChanged: (v) => setState(() => _gumSurgery = v ?? false),
                          ),
                          FlagChip(
                            label: S.jawJointProblem,
                            value: _jawJoint,
                            onChanged: (v) => setState(() => _jawJoint = v ?? false),
                          ),
                          FlagChip(
                            label: S.teethGrinding,
                            value: _grinding,
                            onChanged: (v) => setState(() => _grinding = v ?? false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _LabeledField(
                        label: S.otherDentalHistory,
                        child: TextFormField(
                          controller: _otherDental,
                          decoration: _dec(S.otherDentalHistory),
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(S.cancel),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DDColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 34, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(S.save),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: required),
        child,
      ],
    );
  }
}
