// Renders the README screenshots with demo data, without touching a device.
//
// Run from the expense_tracker folder:
//   flutter test screenshots/readme_screenshots_test.dart
//
// Images are written to ../docs/screenshots/.

// This file lives outside test/ so it doesn't run with the regular suite.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageByteFormat;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:expense_tracker/database/expense_database.dart';
import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/models/expense.dart';

const _outDir = '../docs/screenshots';
// Matches a 1080x2400 phone at 2.75 device pixel ratio.
const _physicalSize = Size(1080, 2400);
const _dpr = 2.75;
// Screenshots are saved at half resolution to keep the repo small.
const _outputScale = 0.5;

// Colors from the app's own palette (sky, sage, coral, violet, rose, teal).
const _categories = {
  'Kira': (0xFF4A90C9, 18000.0, 18000.0, 1),
  'Market': (0xFF5FA777, 600.0, 2400.0, 4),
  'Yeme-İçme': (0xFFE07A5F, 250.0, 1200.0, 4),
  'Ulaşım': (0xFF8B6BD1, 150.0, 900.0, 3),
  'Eğlence': (0xFFD9668A, 200.0, 1600.0, 2),
  'Faturalar': (0xFF3E9C9C, 1200.0, 2800.0, 1),
};

Future<void> _seedDemoData() async {
  final dbPath = await databaseFactory.getDatabasesPath();
  await databaseFactory.deleteDatabase('$dbPath/expenses_v4.db');

  final random = Random(4);
  final now = DateTime.now();
  for (var month = 1; month <= now.month; month++) {
    final scale = 0.7 + random.nextDouble() * 0.5;
    await ExpenseDatabase.instance.create(
      Expense(
        category: 'Maaş',
        amount: 45000,
        date: DateTime(now.year, month, 1),
        color: 0xFF5FA777,
        isIncome: true,
      ),
    );
    for (final entry in _categories.entries) {
      final (color, low, high, perMonth) = entry.value;
      for (var i = 0; i < perMonth; i++) {
        final amount = low == high
            ? low
            : ((low + random.nextDouble() * (high - low)) * scale * 100)
                      .roundToDouble() /
                  100;
        final day = 1 + random.nextInt(27);
        // No entries after today, as in real use.
        if (month == now.month && day > now.day) continue;
        await ExpenseDatabase.instance.create(
          Expense(
            category: entry.key,
            amount: amount,
            date: DateTime(now.year, month, day),
            color: color,
          ),
        );
      }
    }
  }
}

Future<void> _loadMaterialIcons() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  final font = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final loader = FontLoader('MaterialIcons')
    ..addFont(font.readAsBytes().then((b) => ByteData.view(b.buffer)));
  await loader.load();
}

Future<void> _pumpApp(WidgetTester tester, {bool dark = false}) async {
  SharedPreferences.setMockInitialValues({
    'isDarkMode': dark,
    'monthlyBudget': 30000.0,
    'categoryBudgets': '{"Market":3000,"Yeme-İçme":1500}',
  });
  tester.view.physicalSize = _physicalSize;
  tester.view.devicePixelRatio = _dpr;
  tester.view.padding = const FakeViewPadding(top: 24 * _dpr);
  addTearDown(tester.view.reset);

  await tester.runAsync(() async {
    await tester.pumpWidget(const MyApp());
    // Let sqflite and the bundled fonts finish loading in real time.
    await Future<void>.delayed(const Duration(seconds: 1));
  });
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final image = await layer.toImage(
      Offset.zero & _physicalSize,
      pixelRatio: _outputScale,
    );
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    final file = File('$_outDir/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadMaterialIcons();
    await _seedDemoData();
  });

  testWidgets('home light', (tester) async {
    await _pumpApp(tester);
    await _capture(tester, 'home_light');
  });

  testWidgets('home dark', (tester) async {
    await _pumpApp(tester, dark: true);
    await _capture(tester, 'home_dark');
  });

  testWidgets('monthly profile', (tester) async {
    await _pumpApp(tester);
    final label = DateFormat('MMM', 'tr_TR').format(DateTime.now());
    // The yearly chart sits below the budgets; bring it above the tab bar.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await _capture(tester, 'monthly_profile');
  });

  testWidgets('add expense', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Kayıt ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '42,50');
    await tester.enterText(find.byType(TextField).at(1), 'Market');
    FocusManager.instance.primaryFocus?.unfocus();
    await _capture(tester, 'add_expense');
  });

  testWidgets('search', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Ara'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'market');
    FocusManager.instance.primaryFocus?.unfocus();
    await _capture(tester, 'search');
  });

  testWidgets('search filters', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Ara'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Market'));
    await tester.enterText(find.widgetWithText(TextField, 'En az'), '100');
    FocusManager.instance.primaryFocus?.unfocus();
    await _capture(tester, 'search_filters');
  });

  for (final (tab, name) in [
    ('Analiz', 'trend'),
    ('Gelir-Gider', 'cash_flow'),
    ('Tasarruf', 'savings'),
    ('Planlama', 'planning'),
  ]) {
    testWidgets(name, (tester) async {
      await _pumpApp(tester);
      // Analysis opens from the home page's top bar, the rest are tabs.
      await tester.tap(
        tab == 'Analiz' ? find.byTooltip(tab) : find.text(tab).last,
      );
      await _capture(tester, name);
    });
  }
}
