import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/widgets/dd_widgets.dart';

/// Server connection settings + clinic information management.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _urlController = TextEditingController();
  final _clinicName = TextEditingController();
  final _dentistName = TextEditingController();
  final _specialty = TextEditingController();
  final _council = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  ClinicSetting? _currentSetting;
  bool? _connected;
  bool _busy = false;
  bool _loaded = false;

  @override
  void dispose() {
    for (final c in [
      _urlController,
      _clinicName,
      _dentistName,
      _specialty,
      _council,
      _phone,
      _address,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadClinic() async {
    setState(() => _busy = true);
    try {
      final setting = await context.api.getClinicSetting(context.baseUrl);
      if (mounted) {
        setState(() {
          _currentSetting = setting;
          if (setting != null) {
            _clinicName.text = setting.clinicName ?? '';
            _dentistName.text = setting.dentistName ?? '';
            _specialty.text = setting.specialty ?? '';
            _council.text = setting.medicalCouncilNumber ?? '';
            _phone.text = setting.phoneNumber ?? '';
            _address.text = setting.address ?? '';
          }
          _connected = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _connected = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _loaded = true;
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _urlController.text = context.settings.baseUrl;
      _loadClinic();
    }
  }

  Future<void> _testConnection() async {
    setState(() => _busy = true);
    final api = context.api;
    // read, not watch: this runs inside a tap handler, where a listening
    // provider access throws in debug mode.
    final settings = context.settingsRead;
    try {
      await api.dashboard(_urlController.text);
      if (mounted) {
        setState(() => _connected = true);
        await settings.setBaseUrl(_urlController.text);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(S.connected)));
        _loadClinic();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _connected = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveClinic() async {
    setState(() => _busy = true);
    final api = context.api;
    final baseUrl = context.baseUrl;
    try {
      final setting = ClinicSetting(
        id: _currentSetting?.id,
        clinicName: _clinicName.text.trim(),
        dentistName: _dentistName.text.trim(),
        specialty: _specialty.text.trim(),
        medicalCouncilNumber: _council.text.trim(),
        phoneNumber: _phone.text.trim(),
        address: _address.text.trim(),
      );
      final saved = _currentSetting == null
          ? await api.saveClinicSetting(baseUrl, setting)
          : await api.updateClinicSetting(baseUrl, setting);
      if (mounted) {
        setState(() => _currentSetting = saved);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(S.settingsSaved)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DDToolbar(title: S.settingsTitle, subtitle: S.settingsSubtitle),
        Expanded(
          child: ListView(
            padding: DDInsets.page,
            children: [
              // Connection card
              DDCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: DDColors.sky,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.dns_rounded,
                            size: 19,
                            color: DDColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            S.connection,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_connected != null)
                          DDChip(
                            label: _connected! ? S.connected : S.notConnected,
                            backgroundColor: _connected!
                                ? DDColors.mint
                                : DDColors.pink,
                            foregroundColor: _connected!
                                ? DDColors.success
                                : DDColors.error,
                            icon: _connected!
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.serverAddress),
                              TextField(
                                controller: _urlController,
                                decoration: const InputDecoration(
                                  hintText: 'http://localhost:8082',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.only(top: 26),
                          child: ElevatedButton.icon(
                            style: DDButtons.primary(height: 40),
                            onPressed: _busy ? null : _testConnection,
                            icon: _busy
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.wifi_tethering_rounded,
                                    size: 18,
                                  ),
                            label: const Text(S.testConnection),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Clinic info card
              DDCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: DDColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_hospital_rounded,
                            size: 19,
                            color: DDColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${S.clinicInfo}${_currentSetting == null ? ' (${S.add})' : ''}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.clinicName),
                              TextField(controller: _clinicName),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.dentistName),
                              TextField(controller: _dentistName),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.specialty),
                              TextField(controller: _specialty),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.medicalCouncil),
                              TextField(controller: _council),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel(S.phone),
                              TextField(controller: _phone),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel(S.clinicAddress),
                        TextField(
                          controller: _address,
                          minLines: 2,
                          maxLines: 3,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          style: DDButtons.primary(height: 40),
                          onPressed: _busy ? null : _saveClinic,
                          child: const Text(S.save),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // About card
              const DDCard(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    Text(
                      '${S.appName} — ${S.appTagline}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DDColors.textMuted,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'نسخه ۱.۰.۰',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DDColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
