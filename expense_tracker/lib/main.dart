import 'package:animations/animations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'providers/expense_provider.dart';
import 'screens/main_shell.dart';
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

// Built once: rebuilding the theme (and its fonts) on every data change
// made the whole app stutter.
final _lightTheme = buildTheme(Brightness.light);
final _darkTheme = buildTheme(Brightness.dark);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  // Ink = the high-contrast "accent": black on light, white on dark.
  final ink = dark ? Colors.white : Colors.black;
  final onInk = dark ? Colors.black : Colors.white;
  final base = ThemeData(brightness: brightness);

  return ThemeData(
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: ink,
          brightness: brightness,
          // A black/white seed otherwise yields a pink-tinted palette.
          dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
          // Secondary = the one brand accent, kept to ~10% of the screen: the add
          // button, the selected tab and month, and budget progress.
        ).copyWith(
          primary: ink,
          onPrimary: onInk,
          // Calm indigo: reads as an accent without fighting category colours.
          secondary: dark ? const Color(0xFF7D7AFF) : const Color(0xFF5856D6),
          onSecondary: Colors.white,
        ),
    scaffoldBackgroundColor: dark
        ? const Color(0xFF121214)
        : const Color(0xFFF5F5F7),
    cardColor: dark ? const Color(0xFF1E1E21) : Colors.white,
    useMaterial3: true,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1E1E21) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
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
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    // Material shared-axis motion between pages; iOS keeps its swipe-back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SharedAxisPageTransitionsBuilder(
          transitionType: SharedAxisTransitionType.horizontal,
        ),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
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
      // Only the settings the app shell depends on: entries changing must not
      // rebuild every page.
      child: Selector<ExpenseProvider, (ThemeMode, bool, bool)>(
        selector: (_, p) => (p.themeMode, p.prefsLoaded, p.appLockEnabled),
        builder: (context, settings, child) {
          final (themeMode, prefsLoaded, appLockEnabled) = settings;
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: 'Harcama Takibi',
            debugShowCheckedModeBanner: false,
            locale: const Locale('tr', 'TR'),
            supportedLocales: const [Locale('tr', 'TR')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: themeMode,
            home: const MainShell(),
            builder: authenticator == null
                ? null
                : (context, child) => AppLockGate(
                    // Prefs load asynchronously; until then trust main().
                    enabled: prefsLoaded ? appLockEnabled : startLocked,
                    authenticator: authenticator!,
                    child: child!,
                  ),
          );
        },
      ),
    );
  }
}
