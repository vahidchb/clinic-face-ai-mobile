import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const ClinicApp());
}

/// مشاوره‌ی کلینیک زیبایی — تشخیص چهره.
/// Client only: all AI logic lives server-side (FastAPI on the doctor's PC).
class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تشخیص چهره',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ClinicColors.bg,
        fontFamily: 'Vazirmatn',
        colorScheme: const ColorScheme.dark(
          primary: ClinicColors.lavender,
          secondary: ClinicColors.lavender,
          surface: ClinicColors.cardBase,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: ClinicColors.text),
          bodyLarge: TextStyle(color: ClinicColors.text),
          titleMedium: TextStyle(color: ClinicColors.text),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: ClinicColors.text,
          elevation: 0,
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return ClinicColors.lavender;
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(ClinicColors.onLavender),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
