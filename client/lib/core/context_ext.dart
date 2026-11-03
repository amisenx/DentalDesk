import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'api/dentaldesk_api.dart';
import 'settings.dart';

/// Convenience accessors used across the feature pages.
extension DentalDeskContext on BuildContext {
  /// Watching accessor — only valid during build, like [BuildContext.watch].
  AppSettings get settings => watch<AppSettings>();

  /// Non-watching accessor — safe in event handlers and async callbacks
  /// (calling [settings] there throws a provider assertion in debug mode).
  AppSettings get settingsRead => read<AppSettings>();

  DentalDeskApi get api => DentalDeskApi();

  /// Always non-watching: the URL is only read to build API calls, never
  /// displayed, so it must be safe to call from any callback.
  String get baseUrl => read<AppSettings>().baseUrl;
}
