import 'package:animations/animations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'providers/expense_provider.dart';
import 'screens/home_page.dart';
import 'services/app_lock.dart';
import 'services/month_widget.dart';
import 'services/notification_service.dart';
import 'services/shortcuts.dart';
import 'widgets/app_lock_gate.dart';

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
  // Read before the first frame so a locked app never shows its data.
  final prefs = await SharedPreferences.getInstance();
  final navigatorKey = GlobalKey<NavigatorState>();
  runApp(
    MyApp(
      navigatorKey: navigatorKey,
      notifier: notifier,
      authenticator: DeviceAuthenticator(),
      startLocked: prefs.getBool(ExpenseProvider.appLockKey) ?? false,
      monthWidget: MonthWidgetUpdater(),
      pruneReceipts: true,
    ),
  );
  try {
    await setUpShortcuts(navigatorKey);
  } catch (e) {
    debugPrint('Shortcuts unavailable: $e');
  }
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
    // Material shared-axis motion between pages; iOS keeps its swipe-back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SharedAxisPageTransitionsBuilder(
          transitionType: SharedAxisTransitionType.horizontal,
        ),
        TargetPlatform.linux: SharedAxisPageTransitionsBuilder(
          transitionType: SharedAxisTransitionType.horizontal,
        ),
        TargetPlatform.windows: SharedAxisPageTransitionsBuilder(
          transitionType: SharedAxisTransitionType.horizontal,
        ),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppNotifier? notifier;

  /// Null turns the app lock off (tests, screenshots).
  final Authenticator? authenticator;
  final bool startLocked;
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Keeps the Android home screen widget current; null in tests.
  final MonthWidgetUpdater? monthWidget;

  /// Deletes orphaned receipt photos at launch; off in tests.
  final bool pruneReceipts;

  const MyApp({
    super.key,
    this.navigatorKey,
    this.notifier,
    this.authenticator,
    this.startLocked = false,
    this.monthWidget,
    this.pruneReceipts = false,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<Authenticator?>.value(value: authenticator),
        ChangeNotifierProvider(
          create: (_) {
            final provider = ExpenseProvider(notifier: notifier)
              ..start(pruneReceipts: pruneReceipts);
            if (monthWidget case final widget?) {
              provider.addListener(() => widget(provider));
            }
            return provider;
          },
        ),
      ],
      child: Consumer<ExpenseProvider>(
        builder: (context, provider, child) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: 'Harcama Takibi',
            debugShowCheckedModeBanner: false,
            locale: const Locale('tr', 'TR'),
            supportedLocales: const [Locale('tr', 'TR')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: provider.themeMode,
            home: const HomePage(),
            builder: authenticator == null
                ? null
                : (context, child) => AppLockGate(
                    // Prefs load asynchronously; until then trust main().
                    enabled: provider.prefsLoaded
                        ? provider.appLockEnabled
                        : startLocked,
                    authenticator: authenticator!,
                    child: child!,
                  ),
          );
        },
      ),
    );
  }
}
