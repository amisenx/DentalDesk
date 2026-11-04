import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/settings.dart';
import 'core/theme/dd_theme.dart';
import 'shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  runApp(DentalDeskApp(settings: settings));
}

class DentalDeskApp extends StatelessWidget {
  const DentalDeskApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: settings,
      child: MaterialApp(
        title: 'دنتال‌دسک',
        debugShowCheckedModeBanner: false,
        theme: buildDDTheme(),
        supportedLocales: const [Locale('fa')],
        locale: const Locale('fa'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          );
        },
        home: const Shell(),
      ),
    );
  }
}
