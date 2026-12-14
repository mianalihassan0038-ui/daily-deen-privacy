// Generates screenshots of the main screens (run with --update-goldens in CI).
import 'dart:io';

import 'package:dailydeen/screens/books_screen.dart';
import 'package:dailydeen/screens/routine_surah_screen.dart';
import 'package:dailydeen/services/books.dart';
import 'package:dailydeen/app_state.dart';
import 'package:dailydeen/data/azkar.dart';
import 'package:dailydeen/data/routine.dart';
import 'package:dailydeen/main.dart';
import 'package:dailydeen/screens/azkar_schedule_screen.dart';
import 'package:dailydeen/screens/azkar_screen.dart';
import 'package:dailydeen/screens/chilla_screen.dart';
import 'package:dailydeen/services/schedule.dart';
import 'package:dailydeen/screens/more_screen.dart';
import 'package:dailydeen/screens/quran_reader_screen.dart';
import 'package:dailydeen/screens/report_screen.dart';
import 'package:dailydeen/screens/routine_screen.dart';
import 'package:dailydeen/screens/settings_screen.dart';
import 'package:dailydeen/screens/shell.dart';
import 'package:dailydeen/services/prayer_times.dart';
import 'package:dailydeen/services/quran_repo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final dir = Directory('$root/bin/cache/artifacts/material_fonts');
    if (dir.existsSync()) {
      final roboto = FontLoader('Roboto');
      final icons = FontLoader('MaterialIcons');
      for (final f in dir.listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last;
        final data = Future.value(ByteData.sublistView(f.readAsBytesSync()));
        if (name.startsWith('Roboto-')) roboto.addFont(data);
        if (name.startsWith('MaterialIcons-Regular')) icons.addFont(data);
      }
      await roboto.load();
      await icons.load();
    }
  }
  final naskh = FontLoader('NotoNaskhArabic');
  for (final f in ['assets/fonts/NotoNaskhArabic-Regular.ttf', 'assets/fonts/NotoNaskhArabic-Bold.ttf']) {
    naskh.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await naskh.load();
  final urdu = FontLoader('NotoNastaliqUrdu');
  for (final f in ['assets/fonts/NotoNastaliqUrdu-Regular.ttf', 'assets/fonts/NotoNastaliqUrdu-Bold.ttf']) {
    urdu.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await urdu.load();
  final indoPak = FontLoader('KFGQPCNastaleeq');
  indoPak.addFont(Future.value(ByteData.sublistView(File('assets/fonts/KFGQPC-Nastaleeq.otf').readAsBytesSync())));
  await indoPak.load();
  // Serif headings fall back to Naskh's Latin glyphs in tests.
  final serif = FontLoader('serif');
  serif.addFont(Future.value(ByteData.sublistView(File('assets/fonts/NotoNaskhArabic-Bold.ttf').readAsBytesSync())));
  await serif.load();
}

void main() {
  setUpAll(_loadFonts);

  Future<AppState> setup(WidgetTester tester, {bool urdu = false, bool dark = false}) async {
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(1);
    });
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.settings
      ..urdu = urdu
      ..themeMode = dark ? ThemeMode.dark : ThemeMode.light
      ..onboarded = true
      ..userName = 'Hassan'
      ..cityIndex = 1;
    // Deterministic time: 20 minutes after Asr.
    clock = DateTime.now;
    final at = state.prayerTimes(state.today)[PrayerName.asr].toLocal().add(const Duration(minutes: 20));
    clock = () => at;
    addTearDown(() => clock = DateTime.now);
    final today = state.today;
    for (var i = 1; i <= 20; i++) {
      final d = today.subtract(Duration(days: i));
      for (final k in prayerKeys) {
        state.setPrayer(d, k, i % 7 == 0 ? PrayerStatus.qaza : (i.isEven ? PrayerStatus.jamaat : PrayerStatus.alone));
      }
      for (final item in defaultRoutine.take(6 + (i % 5) * 4)) {
        if (item.prayerKey == null) state.setDone(d, item.id, true);
      }
      state.day(d).quranPages = 2 + i % 4;
    }
    state.setPrayer(today, 'fajr', PrayerStatus.jamaat);
    state.setPrayer(today, 'dhuhr', PrayerStatus.alone);
    for (final id in ['wake', 'wudu', 'tahajjud', 'dua_istighfar', 'tilawat_fajr', 'morning_azkar', 'kursi_morning']) {
      state.setDone(today, id, true);
    }
    state.addPages(today, 3);
    for (var i = 0; i < 33; i++) {
      state.incrementDhikr(today, 'subhanallah');
    }
    state.setLastRead(2, 255);
    state.saveSettings();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    return state;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  Future<void> tab(WidgetTester tester, int index) async {
    shellTab.value = index;
    await tester.pumpAndSettle();
  }

  Future<void> push(WidgetTester tester, Widget w) async {
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => w));
    await tester.pumpAndSettle();
  }

  for (final dark in [false, true]) {
    final suffix = dark ? '_dark' : '';
    testWidgets('main tabs$suffix', (tester) async {
      final state = await setup(tester, dark: dark);
      await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
      await tab(tester, Tabs.home);
      await shot(tester, '01_home$suffix');
      await tab(tester, Tabs.namaz);
      await shot(tester, '02_namaz$suffix');
      await tab(tester, Tabs.quran);
      await shot(tester, '03_quran$suffix');
      azkarSubTab.value = 0;
      await tab(tester, Tabs.azkar);
      await shot(tester, '04_azkar$suffix');
      azkarSubTab.value = 1;
      await tester.pumpAndSettle();
      await shot(tester, '05_tasbeeh$suffix');
      await tab(tester, Tabs.progress);
      await shot(tester, '06_progress$suffix');
      await tab(tester, Tabs.home);
    });
  }

  // Dark mode: every screen with text that must stay readable.
  testWidgets('dark secondary screens', (tester) async {
    final state = await setup(tester, dark: true);
    state.startChilla(state.today.subtract(const Duration(days: 3)));
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tester.pumpAndSettle();
    await tab(tester, Tabs.home);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await shot(tester, '50_home_mid_dark');
    await push(tester, const AzkarDetailScreen(type: AzkarType.morning));
    await shot(tester, '51_morning_azkar_dark');
    await push(tester, const AzkarDetailScreen(type: AzkarType.anbiya));
    await shot(tester, '52_anbiya_dark');
    await push(tester, const RoutineScreen());
    await shot(tester, '53_routine_dark');
    await push(tester, const SettingsScreen());
    await shot(tester, '54_settings_dark');
    await push(tester, const MoreFeaturesScreen());
    await shot(tester, '55_more_dark');
    await push(tester, const ReportScreen());
    await shot(tester, '56_my_chilla_dark');
    await push(tester, const ChillaScreen());
    await shot(tester, '57_chilla_40_dark');
  });

  testWidgets('zawal time', (tester) async {
    final state = await setup(tester);
    final d = state.prayerTimes(state.today)[PrayerName.dhuhr].toLocal().subtract(const Duration(minutes: 4));
    clock = () => d;
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tab(tester, Tabs.home);
    await shot(tester, '58_zawal_home');
  });

  testWidgets('secondary screens', (tester) async {
    final state = await setup(tester);
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tester.pumpAndSettle();
    await push(tester, const RoutineScreen());
    await shot(tester, '07_routine');
    await push(tester, const SettingsScreen());
    await shot(tester, '08_settings');
    await push(tester, const MoreFeaturesScreen());
    await shot(tester, '09_more');
    await push(tester, const AzkarDetailScreen(type: AzkarType.morning));
    await shot(tester, '10_morning_azkar');
  });

  testWidgets('3.1 screens', (tester) async {
    final state = await setup(tester);
    state.startChilla(state.today.subtract(const Duration(days: 17)));
    state.setAzkarSchedule('morning_azkar', const AzkarSchedule.afterPrayer('fajr', offset: 15));
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tester.pumpAndSettle();
    await push(tester, const AzkarScheduleEditScreen(id: 'morning_azkar'));
    await shot(tester, '15_azkar_schedule');
    await push(tester, const ChillaScreen());
    await shot(tester, '16_chilla');
    await push(tester, const SettingsScreen());
    final notif = find.text('Notifications');
    if (notif.evaluate().isNotEmpty) await tester.tap(notif.first);
    await shot(tester, '17_notification_settings');
  });

  testWidgets('splash and onboarding', (tester) async {
    final state = await setup(tester);
    state.settings.onboarded = false;
    await tester.pumpWidget(DailyDeenApp(state: state));
    await tester.pump(const Duration(milliseconds: 1300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/00_splash.png'));
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '00_onboarding');
  });

  testWidgets('daily plan urdu', (tester) async {
    final state = await setup(tester, urdu: true);
    state.startChilla(state.today);
    for (final k in prayerKeys) {
      state.setPrayer(state.today, k, PrayerStatus.jamaat);
    }
    state.setDone(state.today, 'yaseen', true);
    state.setDone(state.today, 'm_istighfar', true);
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tester.pumpAndSettle();
    await push(tester, const ReportScreen());
    await shot(tester, '12_daily_plan_urdu');
  });

  testWidgets('quran reader', (tester) async {
    for (final urdu in [false, true]) {
      final state = await setup(tester, urdu: urdu);
      await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).push(
            MaterialPageRoute(builder: (_) => const QuranReaderScreen(surah: 1)),
          );
      await tester.pump();
      // Quran text future comes from a real-async zone; let it deliver.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await shot(tester, urdu ? '14_reader_urdu' : '13_reader');
      state.settings.quranMushaf = false;
      state.saveSettings();
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -260));
      await tester.pump();
      await shot(tester, urdu ? '16_translation_urdu' : '15_translation');
    }
  });

  testWidgets('mushaf baqarah', (tester) async {
    final state = await setup(tester, urdu: true);
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tester.pumpAndSettle();
    await tester.runAsync(() => QuranRepository.instance.ayahs(2));
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute(builder: (_) => const QuranReaderScreen(surah: 2)),
        );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await shot(tester, '18_mushaf_baqarah');
    state.settings.quranMushaf = false;
    state.saveSettings();
    await shot(tester, '19_translation_view');
  });

  testWidgets('urdu home', (tester) async {
    final state = await setup(tester, urdu: true);
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await shot(tester, '11_home_urdu');
  });
  // Urdu on a small phone with a large system font: must lay out cleanly.
  testWidgets('urdu screens small phone big font', (tester) async {
    final state = await setup(tester, urdu: true);
    tester.view.physicalSize = const Size(720, 1520);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
    await tab(tester, Tabs.home);
    await shot(tester, '20_home_urdu_small');
    await tab(tester, Tabs.namaz);
    await shot(tester, '21_namaz_urdu');
    azkarSubTab.value = 0;
    await tab(tester, Tabs.azkar);
    await shot(tester, '22_azkar_urdu');
    azkarSubTab.value = 1;
    await tester.pumpAndSettle();
    await shot(tester, '23_tasbeeh_urdu');
    await tab(tester, Tabs.progress);
    await shot(tester, '24_progress_urdu');
    await tab(tester, Tabs.home);
    await push(tester, const AzkarDetailScreen(type: AzkarType.morning));
    await shot(tester, '25_morning_azkar_urdu');
    await push(tester, const AzkarDetailScreen(type: AzkarType.evening));
    await tester.drag(find.byType(ListView).last, const Offset(0, -2600));
    await shot(tester, '26_evening_azkar_urdu_scrolled');
    await push(tester, const MoreFeaturesScreen());
    await shot(tester, '27_more_urdu');
    await tester.runAsync(() => BookRepository.instance.books());
    await push(tester, const BooksScreen());
    await shot(tester, '30_books_urdu');
    await tester.tap(find.byKey(const Key('book_shamail_nabawiyah')));
    await tester.pumpAndSettle();
    await shot(tester, '31_book_topics_urdu');
    await push(tester, const SettingsScreen());
    await shot(tester, '28_settings_urdu');
    await push(tester, const RoutineScreen());
    await shot(tester, '29_routine_urdu');
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(2);
    });
    state.settings.quranMushaf = false;
    state.saveSettings();
    tester.state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => const QuranReaderScreen(surah: 2, ayah: 2)));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await shot(tester, '32_translation_urdu_small');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() => QuranRepository.instance.ayahs(2));
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute(
        builder: (_) => RoutineSurahScreen(item: state.itemById('kursi_morning')!, date: state.today)));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await shot(tester, '34_routine_kursi_urdu');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 400));
    await push(tester, const ReportScreen());
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await shot(tester, '33_daily_plan_tilawat_urdu');
  });
  // v3.9 design: every sky phase, and each tab scrolled to the end, in
  // English (normal phone) and Urdu (small phone, big font).
  testWidgets('design phases and scrolled tabs', (tester) async {
    for (final urdu in [false, true]) {
      final state = await setup(tester, urdu: urdu);
      state.startChilla(state.today.subtract(const Duration(days: 11)));
      final tag = urdu ? '_ur' : '';
      if (urdu) {
        tester.view.physicalSize = const Size(720, 1520);
        tester.view.devicePixelRatio = 2.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      }
      await tester.pumpWidget(DailyDeenApp(state: state, showSplash: false));
      await tab(tester, Tabs.home);
      final t = state.prayerTimes(state.today);
      for (final (name, at) in [
        ('sunrise', t[PrayerName.fajr].toLocal().add(const Duration(minutes: 50))),
        ('noon', t[PrayerName.dhuhr].toLocal().add(const Duration(minutes: 30))),
        ('night', t[PrayerName.isha].toLocal().add(const Duration(minutes: 40))),
      ]) {
        clock = () => at;
        state.saveSettings();
        await tester.pump();
        await shot(tester, '40_sky_$name$tag');
      }
      final asr = t[PrayerName.asr].toLocal().add(const Duration(minutes: 20));
      clock = () => asr;
      state.saveSettings();
      await tester.pump();
      for (final (i, name) in [(Tabs.home, 'home'), (Tabs.namaz, 'namaz'), (Tabs.quran, 'quran'), (Tabs.progress, 'progress')]) {
        await tab(tester, i);
        final list = find.byType(Scrollable);
        await tester.drag(list.first, const Offset(0, -700));
        await tester.pumpAndSettle();
        await shot(tester, '41_${name}_mid$tag');
        await tester.drag(list.first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        await shot(tester, '42_${name}_end$tag');
        await tester.drag(list.first, const Offset(0, 5000));
        await tester.pumpAndSettle();
      }
      await tab(tester, Tabs.home);
      if (find.byKey(const Key('more_open')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('more_open')));
        await tester.pumpAndSettle();
      }
      await shot(tester, '43_home_more_open$tag');
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    }
  });
}
