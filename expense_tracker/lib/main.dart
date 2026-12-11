import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'providers/expense_provider.dart';
import 'screens/home_page.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  Intl.defaultLocale = 'tr_TR';
  await initializeDateFormatting('tr_TR');
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService? notifier = NotificationService();
  try {
    await notifier.init();
  } catch (e) {
    // e.g. desktop builds without a notification backend.
    debugPrint('Notifications unavailable: $e');
    notifier = null;
  }
  runApp(MyApp(notifier: notifier));
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  // Ink = the high-contrast "accent": black on light, white on dark.
  final ink = dark ? Colors.white : Colors.black;
  final onInk = dark ? Colors.black : Colors.white;
  final base = ThemeData(brightness: brightness);

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: ink,
      brightness: brightness,
      // A black/white seed otherwise yields a pink-tinted palette.
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    ).copyWith(primary: ink, onPrimary: onInk),
    scaffoldBackgroundColor: dark
        ? const Color(0xFF1C1C1E)
        : const Color(0xFFF2F2F7),
    cardColor: dark ? const Color(0xFF2C2C2E) : Colors.white,
    useMaterial3: true,
    textTheme: GoogleFonts.interTextTheme(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: ink),
      titleTextStyle: GoogleFonts.inter(
        color: ink,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ink,
      foregroundColor: onInk,
      shape: const CircleBorder(),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: onInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class MyApp extends StatelessWidget {
  final AppNotifier? notifier;

  const MyApp({super.key, this.notifier});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(notifier: notifier)..loadExpenses(),
        ),
      ],
      child: Consumer<ExpenseProvider>(
        builder: (context, provider, child) {
          return MaterialApp(
            title: 'Harcama Takibi',
            debugShowCheckedModeBanner: false,
            locale: const Locale('tr', 'TR'),
            supportedLocales: const [Locale('tr', 'TR')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: provider.themeMode,
            home: const HomePage(),
          );
        },
      ),
    );
  }
}
