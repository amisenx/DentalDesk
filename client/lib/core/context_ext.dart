import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'api/dentaldesk_api.dart';
import 'settings.dart';

/// Convenience accessors used across the feature pages.
extension DentalDeskContext on BuildContext {
  AppSettings get settings => watch<AppSettings>();

  DentalDeskApi get api => DentalDeskApi();

  String get baseUrl => settings.baseUrl;
}
