import 'package:dailydeen/app_state.dart';
import 'package:dailydeen/screens/navigation.dart';
import 'package:dailydeen/screens/azkar_screen.dart';
import 'package:dailydeen/data/azkar.dart';
import 'package:dailydeen/main.dart';
import 'package:dailydeen/screens/azkar_schedule_screen.dart';
import 'package:dailydeen/screens/chilla_screen.dart';
import 'package:dailydeen/screens/shell.dart';
import 'package:dailydeen/services/schedule.dart';
import 'package:dailydeen/services/prayer_times.dart';
import 'package:dailydeen/services/quran_repo.dart';
import 'package:dailydeen/services/books.dart';
import 'package:dailydeen/screens/books_screen.dart';
import 'package:dailydeen/screens/routine_surah_screen.dart';
import 'package:dailydeen/screens/quran_reader_screen.dart' show QuranReaderScreen;
import 'package:dailydeen/screens/muhasaba_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// Fixes the app clock at [after] + [minutes] today so the schedule state
  /// is deterministic (default: 30 minutes after Fajr).
  void setClock(AppState state, {PrayerName after = PrayerName.fajr, int minutes = 30}) {
    clock = DateTime.now;
    final t = state.prayerTimes(state.today)[after].toLocal().add(Duration(minutes: minutes));
    clock = () => t;
  }

  tearDown(() => clock = DateTime.now);

  Future<AppState> pumpApp(WidgetTester tester, {bool onboarded = true, bool splash = false, PrayerName after = PrayerName.fajr, int minutes = 30}) async {
    await tester.runAsync(() => QuranRepository.instance.ensureLoaded());
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    setClock(state, after: after, minutes: minutes);
    state.settings.onboarded = onboarded;
    state.settings.userName = 'Hassan';
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    shellTab.value = Tabs.home;
    await tester.pumpWidget(DailyDeenApp(state: state, showSplash: splash));
    await tester.pump();
    return state;
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
    await tester.pumpAndSettle();
  }

  /// Expands the "N more open" list under the Do-this-now card.
  Future<void> openMore(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('more_open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('more_open')));
    await tester.pumpAndSettle();
  }

  /// Opens My Chilla (daily plan) from its card on the Progress tab.
  Future<void> openPlan(WidgetTester tester) async {
    shellTab.value = Tabs.progress;
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
        find.byKey(const Key('progress_open_chilla')), find.byKey(const Key('reports_list')), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('progress_open_chilla')));
    await tester.pumpAndSettle();
  }

  testWidgets('Splash then onboarding on first launch', (tester) async {
    await pumpApp(tester, onboarded: false, splash: true);
    expect(find.text('Daily Deen'), findsWidgets);
    expect(find.byKey(const Key('splash_credit')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    // Still on the splash: it stays for 2 seconds.
    expect(find.text('Your Islamic Daily Companion'), findsNothing);
    await tester.pump(const Duration(seconds: 1, milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Your Islamic Daily Companion'), findsOneWidget);
  });

  testWidgets('Onboarding: skip opens the app', (tester) async {
    final state = await pumpApp(tester, onboarded: false);
    await tester.tap(find.byKey(const Key('onboarding_skip')));
    await tester.pumpAndSettle();
    expect(state.settings.onboarded, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Onboarding: name is saved', (tester) async {
    final state = await pumpApp(tester, onboarded: false);
    state.settings.userName = '';
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onboarding_next')));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byKey(const Key('onboarding_name')), 'Ali');
    await tester.tap(find.byKey(const Key('onboarding_next')));
    await tester.pumpAndSettle();
    expect(state.settings.userName, 'Ali');
    expect(state.settings.onboarded, isTrue);
    expect(find.textContaining('Ali'), findsWidgets);
  });

  testWidgets('Home shows greeting, score, current activity and sections', (tester) async {
    final state = await pumpApp(tester);
    expect(find.textContaining('Assalamu Alaikum, Hassan'), findsOneWidget);
    // Prayers, Quick Track and the score card live in their own tabs now.
    expect(find.byKey(const Key('score_card')), findsNothing);
    expect(find.byKey(const Key('now_card')), findsOneWidget);
    expect(find.byKey(const Key('countdown')), findsOneWidget);
    // 30 min after Fajr: Fajr is the current activity.
    expect(state.scheduleFor(state.today).where((e) => e.isOpen).map((e) => e.item.id), contains('fajr'));
    expect(find.descendant(of: find.byKey(const Key('now_card')), matching: find.byKey(const Key('now_cta'))), findsOneWidget);
    expect(find.byKey(const Key('home_prayer_fajr')), findsNothing);
    // Quick Track: Namaz, Quran, Morning and Evening azkar.
    for (final k in ['quick_namaz', 'quick_quran', 'quick_morning', 'quick_evening']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('next_line')), findsOneWidget);
    // No chilla running: the My Chilla card is not on Home.
    expect(find.byKey(const Key('open_daily_plan'), skipOffstage: false), findsNothing);
    // Morning azkar is available now, evening azkar is not shown as open.
    expect(find.byKey(const Key('now_section')), findsNothing);
    await openMore(tester);
    expect(find.descendant(of: find.byKey(const Key('now_section')), matching: find.byKey(const Key('routine_morning_azkar'))),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('now_section')), matching: find.byKey(const Key('routine_evening_azkar'))),
        findsNothing);
    expect(state.activityState(state.itemById('morning_azkar')!, state.today), ActivityState.active);
  });

  testWidgets('After Dhuhr: missed morning items are in the collapsible Earlier section', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.dhuhr, minutes: 30);
    expect(state.activityState(state.itemById('morning_azkar')!, state.today), ActivityState.missed);
    await tester.ensureVisible(find.byKey(const Key('earlier_toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('routine_morning_azkar')), findsNothing);
    await tester.tap(find.byKey(const Key('earlier_toggle')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('earlier_section')), matching: find.byKey(const Key('routine_morning_azkar'))),
        findsOneWidget);
  });

  testWidgets('Tapping a routine check marks it done and updates the score', (tester) async {
    final state = await pumpApp(tester);
    await openMore(tester);
    final before = state.scoreFor(state.today).done;
    await tester.ensureVisible(find.byKey(const Key('routine_check_morning_azkar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('routine_check_morning_azkar')));
    await tester.pumpAndSettle();
    expect(state.isDone(state.today, state.itemById('morning_azkar')!), isTrue);
    expect(state.scoreFor(state.today).done, before + 1);
    expect(state.completedTime(state.today, 'morning_azkar'), isNotNull);
  });

  testWidgets('Upcoming activities are locked and cannot be completed', (tester) async {
    final state = await pumpApp(tester);
    final evening = state.itemById('evening_azkar')!;
    expect(state.activityState(evening, state.today), ActivityState.upcoming);
    expect(state.toggleItem(state.today, evening), isFalse);
    expect(state.isDone(state.today, evening), isFalse);
    expect(find.byKey(const Key('next_line')), findsOneWidget);
  });

  testWidgets('Locked prayer cannot be recorded before its time', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Namaz');
    await tester.ensureVisible(find.byKey(const Key('prayer_asr')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('prayer_asr')));
    await tester.pumpAndSettle();
    final chip = find.byKey(const Key('status_asr_jamaat'));
    if (chip.evaluate().isNotEmpty) {
      await tester.tap(chip, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(state.day(state.today).prayer('asr'), PrayerStatus.none);
    expect(state.setPrayer(state.today, 'asr', PrayerStatus.jamaat), isFalse);
  });

  testWidgets('Evening: morning azkar missed, evening azkar active', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.asr, minutes: 20);
    expect(state.activityState(state.itemById('morning_azkar')!, state.today), ActivityState.missed);
    expect(state.activityState(state.itemById('evening_azkar')!, state.today), ActivityState.active);
    if (find.byKey(const Key('more_open')).evaluate().isNotEmpty) await openMore(tester);
    expect(find.descendant(of: find.byKey(const Key('now_section')), matching: find.byKey(const Key('routine_evening_azkar'))),
        findsOneWidget);
  });

  testWidgets('Urdu RTL and dark mode render the home screen', (tester) async {
    final state = await pumpApp(tester);
    state.settings.urdu = true;
    state.settings.themeMode = ThemeMode.dark;
    state.saveSettings();
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.byKey(const Key('now_card')))), TextDirection.rtl);
    expect(Theme.of(tester.element(find.byKey(const Key('now_card')))).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Counted tasks complete automatically and show progress', (tester) async {
    final state = await pumpApp(tester);
    final today = state.today;
    for (var i = 0; i < 50; i++) {
      state.incrementDhikr(today, 'durood@m');
    }
    await tester.pumpAndSettle();
    await openMore(tester);
    await tester.ensureVisible(find.byKey(const Key('routine_m_durood')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('routine_m_durood')), matching: find.text('50/100')), findsOneWidget);
    for (var i = 0; i < 50; i++) {
      state.incrementDhikr(today, 'durood@m');
    }
    state.addPages(today, state.settings.quranTarget);
    await tester.pumpAndSettle();
    expect(state.isDone(today, state.itemById('m_durood')!), isTrue);
    expect(state.isDone(today, state.itemById('quran_daily')!), isTrue);
  });

  testWidgets('All tabs open without errors', (tester) async {
    await pumpApp(tester);
    for (final label in ['Namaz', 'Quran', 'Azkar', 'Progress', 'Home']) {
      await openTab(tester, label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Namaz: recording a status', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Namaz');
    await tester.ensureVisible(find.byKey(const Key('prayer_fajr')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('prayer_fajr')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('status_fajr_jamaat')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).prayer('fajr'), PrayerStatus.jamaat);
    await tester.tap(find.byKey(const Key('header_tab_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('header_tab_2')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tasbeeh counter increments, decrements and changes target', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Azkar');
    await tester.tap(find.byKey(const Key('header_tab_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tasbeeh_tap')));
    await tester.tap(find.byKey(const Key('tasbeeh_plus')));
    await tester.pump();
    expect(state.day(state.today).dhikr['subhanallah'], 2);
    await tester.tap(find.byKey(const Key('tasbeeh_minus')));
    await tester.pump();
    expect(state.day(state.today).dhikr['subhanallah'], 1);
    await tester.tap(find.byKey(const Key('target_33')));
    await tester.pump();
    expect(state.dhikrTarget('subhanallah', 100), 33);
  });

  testWidgets('Quran: page counter and surah list', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Quran');
    await tester.runAsync(() => QuranRepository.instance.ensureLoaded());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quran_plus')));
    await tester.pump();
    expect(state.day(state.today).quranPages, 1);
    expect(find.byKey(const Key('surah_1')), findsOneWidget);
  });

  testWidgets('Quran reader opens Al-Fatihah with Arabic and translations', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Quran');
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(1);
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('surah_1')));
    await tester.pump();
    // The Quran text future was created in a real-async zone; let it deliver.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'reader still loading');
    // Default: mushaf view (continuous text with ayah medallions).
    expect(find.byKey(const Key('mushaf_view')), findsOneWidget);
    expect(find.byKey(const Key('mushaf_1_1')), findsOneWidget);
    expect(find.byKey(const Key('ayah_marker_7')), findsOneWidget);
    expect(state.lastRead, const QuranRef(1, 1));
    // Tapping an ayah opens its translation.
    await tester.tap(find.byKey(const Key('ayah_marker_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ayah_1_2')), findsOneWidget);
    expect(find.textContaining('praise is [due] to Allah'), findsOneWidget);
    expect(state.lastRead, const QuranRef(1, 2));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    // Switch to the ayah-by-ayah translation view.
    await tester.tap(find.byKey(const Key('reader_mode')));
    await tester.pumpAndSettle();
    expect(state.settings.quranMushaf, isFalse);
    // The translation view continues at the ayah being read (1:2).
    expect(find.byKey(const Key('ayah_1_2')), findsOneWidget);
  });

  testWidgets('Quran data: 114 surahs, 30 juz, 604 pages', (tester) async {
    await tester.runAsync(() async {
      final repo = QuranRepository.instance;
      await repo.ensureLoaded();
      expect(repo.surahs.length, 114);
      expect(repo.juzStarts.length, 30);
      expect(repo.pageStarts.length, 604);
      expect(repo.juzOf(2, 142), 2);
      expect(repo.pageOf(2, 255), 42);
      expect(repo.pageOf(114, 6), 604);
      final baqarah = await repo.ayahs(2);
      expect(baqarah.length, 286);
      expect(baqarah[254].indoPak, isNotEmpty);
      expect(baqarah[0].text(true), isNot(baqarah[0].text(false)));
      expect(repo.rukuOf(2, 8), (2, 3)); // 2nd ruku of Baqarah, 3rd ruku of Para 1
      expect(repo.rukuOf(1, 1), (1, 1));
      expect(repo.rukuCount(2), 40);
      expect(repo.isRukuEnd(2, 7), isTrue);
      expect(repo.isRukuEnd(2, 6), isFalse);
      expect(repo.isRukuEnd(1, 7), isTrue);
      var total = 0;
      for (final s in repo.surahs) {
        total += s.ayahs;
      }
      expect(total, 6236);
    });
  });

  testWidgets('Switching to Urdu works and is RTL', (tester) async {
    final state = await pumpApp(tester);
    state.settings.urdu = true;
    state.saveSettings();
    await tester.pumpAndSettle();
    expect(find.textContaining('السلام علیکم'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.textContaining('السلام علیکم')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('Settings screen and sub-screens open', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('settings_button')));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Language'), findsOneWidget);
    for (final key in ['settings_notifications', 'settings_prayer', 'settings_backup']) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Routine planner: add an activity', (tester) async {
    final state = await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Routine Planner'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('routine_add')), findsOneWidget);
    await tester.tap(find.byKey(const Key('routine_add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity_name')), findsOneWidget);
    expect(find.byKey(const Key('activity_save'), skipOffstage: false), findsOneWidget);
    // Validation: empty name is rejected
    await tester.ensureVisible(find.byKey(const Key('activity_save'), skipOffstage: false));
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(find.byKey(const Key('activity_save'), skipOffstage: false)).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Required', skipOffstage: false), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('activity_name'), skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('activity_name')), 'Morning walk');
    await tester.ensureVisible(find.byKey(const Key('activity_save'), skipOffstage: false));
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(find.byKey(const Key('activity_save'), skipOffstage: false)).onPressed!();
    await tester.pumpAndSettle();
    expect(state.allItems.any((i) => i.en == 'Morning walk'), isTrue);
    await tester.tap(find.byKey(const Key('routine_edit_toggle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('More features screens open', (tester) async {
    await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    for (final label in ['Islamic Calendar', 'Sadaqah Tracker', 'Habit Goals', 'Daily Muhasaba', 'Dua Library']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Muhasaba saves notes', (tester) async {
    final state = await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('more_features')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily Muhasaba'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('muhasaba_good_deeds')), 'Helped a neighbour');
    await tester.pump();
    expect(state.day(state.today).muhasaba['good_deeds'], 'Helped a neighbour');
    await tester.tap(find.byKey(const Key('rating_4')));
    await tester.pump();
    expect(state.day(state.today).muhasaba['rating'], '4');
  });

  testWidgets('Daily plan screen: mark items and start chilla', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.isha, minutes: 30);
    await openPlan(tester);
    expect(find.text('My Chilla'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('report_check_waqiah')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report_check_waqiah')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('waqiah'), isTrue);
    await tester.ensureVisible(find.byKey(const Key('report_check_e_kalima1')));
    await tester.tap(find.byKey(const Key('report_check_e_kalima1')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('e_kalima1'), isTrue);
    state.startChilla(state.today);
    await tester.pumpAndSettle();
    expect(find.text('Chilla: 01'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Daily plan fits a small screen in Urdu', (tester) async {
    final state = await pumpApp(tester);
    state.settings.urdu = true;
    state.saveSettings();
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    await openPlan(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dark mode renders home', (tester) async {
    final state = await pumpApp(tester);
    state.settings.themeMode = ThemeMode.dark;
    state.saveSettings();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Small screen has no overflow on main tabs', (tester) async {
    await pumpApp(tester);
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    // Any overflow is reported by the framework with the offending widget.
    for (final label in ['Namaz', 'Quran', 'Azkar', 'Progress', 'Home']) {
      await openTab(tester, label);
    }
  });

  testWidgets('Azkar schedule: choose a time window and save', (tester) async {
    final state = await pumpApp(tester);
    await openTab(tester, 'Azkar');
    await tester.tap(find.byKey(const Key('azkar_schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('azkar_sched_morning_azkar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('azkar_schedule_info')), findsOneWidget);
    await tester.tap(find.byKey(const Key('azkar_mode_window')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('azkar_window_start')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('azkar_sched_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('azkar_sched_save')));
    await tester.pumpAndSettle();
    expect(AzkarSchedule.of(state.itemById('morning_azkar')!)?.mode, AzkarMode.window);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Routine completion shows Undo and Undo restores it', (tester) async {
    final state = await pumpApp(tester);
    await openMore(tester);
    await tester.ensureVisible(find.byKey(const Key('routine_check_morning_azkar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('routine_check_morning_azkar')));
    await tester.pumpAndSettle();
    expect(state.isDone(state.today, state.itemById('morning_azkar')!), isTrue);
    expect(find.byKey(const Key('undo_action')), findsOneWidget);
    await tester.tap(find.byKey(const Key('undo_action')));
    await tester.pumpAndSettle();
    expect(state.isDone(state.today, state.itemById('morning_azkar')!), isFalse);
    expect(state.completedTime(state.today, 'morning_azkar'), isNull);
  });

  testWidgets('Reports dashboard: Day, Week and Month filters', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Progress');
    for (final tab in [0, 1, 2, 3]) {
      await tester.tap(find.byKey(Key('header_tab_$tab')));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
          find.byKey(const Key('tile_farz')), find.byKey(const Key('reports_list')), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tile_farz')), findsOneWidget);
      await tester.dragUntilVisible(
          find.byKey(const Key('prayer_stats_card')), find.byKey(const Key('reports_list')), const Offset(0, -200));
      expect(find.byKey(const Key('prayer_stats_card')), findsOneWidget);
      await tester.drag(find.byKey(const Key('reports_list')), const Offset(0, 3000));
      await tester.pumpAndSettle();
    }
    for (final sec in [1, 2, 3, 0]) {
      await tester.dragUntilVisible(
          find.byKey(Key('section_$sec')), find.byKey(const Key('reports_list')), const Offset(0, -200));
      await tester.tap(find.byKey(Key('section_$sec')));
      await tester.pumpAndSettle();
      if (sec == 2) {
        await tester.dragUntilVisible(
            find.byKey(const Key('weekly_chart')), find.byKey(const Key('reports_list')), const Offset(0, -300));
        expect(find.byKey(const Key('weekly_chart')), findsOneWidget);
      }
      if (sec == 1) expect(find.byKey(const Key('quran_azkar_card')), findsOneWidget);
      // Only one section is built at a time, so the page stays light.
      expect(find.byKey(const Key('prayer_stats_card')), sec == 0 ? findsOneWidget : findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Chilla screen: grid, states and selected day', (tester) async {
    final state = await pumpApp(tester);
    state.startChilla(state.today.subtract(const Duration(days: 2)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('open_chilla')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_chilla')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chilla_overview')), findsOneWidget);
    expect(find.text('Day 3 of 40'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('chilla_cell_1')));
    await tester.tap(find.byKey(const Key('chilla_cell_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chilla_day_detail')), findsOneWidget);
    expect(state.settings.chillaStart, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New screens fit a small screen in Urdu dark mode', (tester) async {
    final state = await pumpApp(tester);
    state.settings.urdu = true;
    state.settings.themeMode = ThemeMode.dark;
    state.startChilla(state.today);
    state.saveSettings();
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    for (final page in [const ChillaScreen(), const AzkarScheduleScreen(), const AzkarScheduleEditScreen(id: 'morning_azkar')]) {
      nav.push(MaterialPageRoute(builder: (_) => page));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$page');
      nav.pop();
      await tester.pumpAndSettle();
    }
    await openTab(tester, 'پیش رفت');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Azkar: morning has all 40 items, sleep extras optional, Namaz and Kalima sets open', (tester) async {
    await pumpApp(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.morning)));
    await tester.pumpAndSettle();
    expect(find.text('0/40'), findsOneWidget);
    expect(find.byKey(const Key('extra_azkar_header')), findsNothing);
    nav.pop();
    await tester.pumpAndSettle();
    nav.push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.sleep)));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(find.byKey(const Key('extra_azkar_header')), find.byType(ListView).last, const Offset(0, -600));
    expect(find.byKey(const Key('extra_azkar_header')), findsOneWidget);
    nav.pop();
    await tester.pumpAndSettle();
    // After-salah and Namaz azkar: one tap completes the whole set, with undo.
    for (final t in [AzkarType.afterSalah, AzkarType.salah]) {
      nav.push(MaterialPageRoute(builder: (_) => AzkarDetailScreen(type: t)));
      await tester.pumpAndSettle();
      final st = AppScope.of(tester.element(find.byType(AzkarDetailScreen)));
      final n = azkar[t]!.length;
      await tester.tap(find.byKey(const Key('azkar_complete_all')));
      await tester.pumpAndSettle();
      for (var i = 0; i < n; i++) {
        expect(st.azkarCount(st.today, '${t.name}_$i'), azkar[t]![i].count);
      }
      expect(tester.widget<FilledButton>(find.byKey(const Key('azkar_complete_all'))).onPressed, isNull);
      await tester.tap(find.byKey(const Key('undo_action')));
      await tester.pumpAndSettle();
      expect(st.azkarCount(st.today, '${t.name}_0'), 0);
      nav.pop();
      await tester.pumpAndSettle();
    }
    nav.push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.morning)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('azkar_complete_all')), findsNothing);
    nav.pop();
    await tester.pumpAndSettle();
    for (final t in [AzkarType.salah, AzkarType.kalimas]) {
      nav.push(MaterialPageRoute(builder: (_) => AzkarDetailScreen(type: t)));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('zikr_${t.name}_0')), findsOneWidget);
      expect(tester.takeException(), isNull);
      nav.pop();
      await tester.pumpAndSettle();
    }
  });

  Future<void> settleReader(WidgetTester tester) async {
    // Quran text futures complete in a real-async zone: give them time twice
    // (the route may be pushed only after the first round).
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    }
    await tester.pumpAndSettle();
  }

  for (final mushaf in [false, true]) {
    testWidgets('Quran resumes at the exact ayah per surah (mushaf: $mushaf)', (tester) async {
      final state = await pumpApp(tester);
      state.settings.quranMushaf = mushaf;
      state.saveSettings();
      await tester.runAsync(() async {
        await QuranRepository.instance.ensureLoaded();
        await QuranRepository.instance.ayahs(1);
        await QuranRepository.instance.ayahs(2);
      });
      await openTab(tester, 'Quran');
      await tester.tap(find.byKey(const Key('surah_2')));
      await settleReader(tester);
      // Read (scroll) down.
      await tester.fling(find.byType(CustomScrollView).last, const Offset(0, -5000), 4000);
      await tester.pumpAndSettle();
      final pos = state.resumeAyah(2);
      expect(pos, greaterThan(5), reason: 'scrolling saves the ayah on screen');
      expect(state.lastRead, QuranRef(2, pos));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
          find.byKey(const Key('surah_progress_2')), find.byType(CustomScrollView).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surah_progress_2')), findsOneWidget);
      // Another surah keeps its own position.
      await tester.dragUntilVisible(
          find.byKey(const Key('surah_1')), find.byType(CustomScrollView).first, const Offset(0, 150));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('surah_1')));
      await settleReader(tester);
      expect(state.resumeAyah(2), pos);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Baqarah opens again exactly where it was left.
      await tester.dragUntilVisible(
          find.byKey(const Key('surah_2')), find.byType(CustomScrollView).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('surah_2')));
      await settleReader(tester);
      expect(find.byKey(const Key('resume_banner')), findsOneWidget);
      expect(find.textContaining('$pos'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tilawat session: read, come back, log pages and mark done', (tester) async {
    final state = await pumpApp(tester);
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(2);
    });
    state.setLastRead(2, 30);
    final item = state.itemById('quran_daily')!;
    final ctx = tester.element(find.byKey(const Key('home_list')));
    openTilawatSession(ctx, item, state.today);
    await settleReader(tester);
    expect(find.byKey(const Key('resume_banner')), findsOneWidget);
    await tester.fling(find.byType(CustomScrollView).last, const Offset(0, -4000), 3000);
    await tester.pumpAndSettle();
    expect(state.resumeAyah(2), greaterThan(30));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tilawat_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tilawat_pages_plus')));
    await tester.pump();
    final pages = int.parse(tester.widget<Text>(find.byKey(const Key('tilawat_pages'))).data!);
    expect(pages, greaterThan(0));
    await tester.tap(find.byKey(const Key('tilawat_mark_done')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).quranPages, pages);
    expect(state.isDone(state.today, item), isTrue);
  });

  testWidgets('Tilawat session: continue later keeps place, logs nothing', (tester) async {
    final state = await pumpApp(tester);
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(18);
    });
    final item = state.itemById('kahf')!;
    final ctx = tester.element(find.byKey(const Key('home_list')));
    openTilawatSession(ctx, item, state.today, surah: 18, ayah: 1);
    await settleReader(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tilawat_later')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).quranPages, 0);
    expect(state.isDone(state.today, item), isFalse);
    // A routine surah never moves the tilawat bookmark; its own place is kept.
    expect(state.lastRead, isNull);
    expect(state.taskPosOn(ReadingTask('kahf', 18, 1), state.today)?.surah, 18);
  });

  testWidgets('Tilawat and routine surahs are separate', (tester) async {
    final state = await pumpApp(tester);
    await tester.runAsync(() async {
      await QuranRepository.instance.ensureLoaded();
      await QuranRepository.instance.ayahs(2);
      await QuranRepository.instance.ayahs(36);
    });
    state.setLastRead(2, 50); // daily tilawat is in Al-Baqarah
    final ctx = tester.element(find.byKey(const Key('home_list')));

    // Routine surahs/ayat open in their own reader, not in the Quran.
    final last2 = state.itemById('baqarah_last2')!;
    openActivity(ctx, last2, state.today);
    await settleReader(tester);
    expect(find.byType(RoutineSurahScreen), findsOneWidget);
    expect(find.byType(QuranReaderScreen), findsNothing);
    expect(find.byKey(const Key('routine_surah_title')), findsOneWidget);
    expect(find.byKey(const Key('ayah_marker_285')), findsNothing);
    await tester.dragUntilVisible(find.byKey(const Key('routine_surah_done')), find.byKey(const Key('routine_surah_list')), const Offset(0, -400));
    await tester.tap(find.byKey(const Key('routine_surah_done')));
    await tester.pumpAndSettle();
    expect(state.isDone(state.today, last2), state.canComplete(last2, state.today) ? isTrue : isFalse);
    expect(state.lastRead, const QuranRef(2, 50), reason: 'tilawat bookmark untouched');
    if (find.byType(RoutineSurahScreen).evaluate().isNotEmpty) {
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    // Yaseen: only Yaseen, with its own Mark-as-complete at the end.
    openActivity(ctx, state.itemById('yaseen')!, state.today);
    await settleReader(tester);
    expect(find.byKey(const Key('routine_surah_text')), findsOneWidget);
    await tester.dragUntilVisible(find.byKey(const Key('routine_surah_done')), find.byKey(const Key('routine_surah_list')), const Offset(0, -800));
    await tester.tap(find.byKey(const Key('routine_surah_done')));
    await tester.pumpAndSettle();
    expect(state.isDone(state.today, state.itemById('yaseen')!), isTrue);
    expect(state.day(state.today).quranPages, 0, reason: 'routine surahs do not count as Quran pages');
    expect(state.lastRead, const QuranRef(2, 50));

    // Daily tilawat continues exactly where the tilawat stopped.
    openTilawatSession(ctx, state.itemById('quran_daily')!, state.today);
    await settleReader(tester);
    expect(find.textContaining('50'), findsWidgets);
    expect(state.readingTask, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tilawat_later')));
    await tester.pumpAndSettle();
  });
  testWidgets('Books: topics list, reader resumes where reading stopped', (tester) async {
    BookRepository.debugBooks = [
      Book('test_book', 'شمائل نبویہ ﷺ', 'Shamail', 'اصحاب الرسول ﷺ', 'مولانا خلیق احمد', [
        for (var i = 1; i <= 56; i++)
          BookChapter(i, 'باب نمبر $i', i <= 2 ? List.filled(60, 'یہ ایک لمبا پیراگراف ہے جو پڑھنے کے لیے ہے۔').join('\n\n') : ''),
      ]),
    ];
    addTearDown(() => BookRepository.debugBooks = null);
    final state = await pumpApp(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const BooksScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_test_book')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('book_continue')), findsNothing);
    await tester.enterText(find.byKey(const Key('chapter_search')), '56');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chapter_56')), findsOneWidget);
    expect(find.byKey(const Key('chapter_1')), findsNothing);
    await tester.enterText(find.byKey(const Key('chapter_search')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chapter_1')));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('book_reader_1')), const Offset(0, -1500));
    await tester.pumpAndSettle();
    final saved = state.chapterOffset('test_book', 1);
    expect(saved, greaterThan(500));
    await tester.pageBack();
    await tester.pumpAndSettle();
    // Reopen: continues at chapter 1, at the same place.
    await tester.tap(find.byKey(const Key('book_continue')));
    await tester.pumpAndSettle();
    final list = tester.widget<ListView>(find.byKey(const Key('book_reader_1')));
    expect(list.controller!.offset, closeTo(saved, 1));
    // Next topic; an empty topic shows the "coming soon" note.
    await tester.dragUntilVisible(find.byKey(const Key('chapter_next')), find.byKey(const Key('book_reader_1')), const Offset(0, -800));
    await tester.tap(find.byKey(const Key('chapter_next')));
    await tester.pumpAndSettle();
    expect(state.bookChapter('test_book'), 2);
    expect(state.chaptersRead('test_book'), contains(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.9 Home: sky phase, Quick Track counts and chilla card only when active', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.dhuhr, minutes: 30);
    expect(find.text('Midday'), findsOneWidget);
    state.setPrayer(state.today, 'fajr', PrayerStatus.jamaat);
    state.setPrayer(state.today, 'dhuhr', PrayerStatus.alone);
    state.setQuranTarget(1);
    state.addPages(state.today, 8);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('quick_namaz')), matching: find.textContaining('2/5')), findsOneWidget);
    // 8 pages with a target of 1: no "8/1".
    expect(find.descendant(of: find.byKey(const Key('quick_quran')), matching: find.textContaining('8/1')), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('quick_quran')), matching: find.textContaining('✓')), findsOneWidget);
    expect(find.byKey(const Key('open_daily_plan'), skipOffstage: false), findsNothing);
    state.startChilla(state.today);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
        find.byKey(const Key('open_daily_plan')), find.byKey(const Key('home_list')), const Offset(0, -200));
    expect(find.byKey(const Key('open_daily_plan')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.9 Namaz hero records the current prayer with Jamaat', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.asr, minutes: 10);
    await openTab(tester, 'Namaz');
    expect(find.byKey(const Key('namaz_hero')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hero_jamaat')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).prayer('asr'), PrayerStatus.jamaat);
    expect(find.byKey(const Key('hero_jamaat')), findsNothing);
    await tester.dragUntilVisible(find.byKey(const Key('namaz_qibla')), find.byType(Scrollable).first, const Offset(0, -200));
    expect(find.byKey(const Key('nafl_tahajjud'), skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.9 Urdu small phone: every tab scrolls without overflow', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.asr, minutes: 20);
    state.settings.urdu = true;
    state.startChilla(state.today.subtract(const Duration(days: 4)));
    state.saveSettings();
    tester.view.physicalSize = const Size(720, 1400);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    for (final t in [Tabs.home, Tabs.namaz, Tabs.quran, Tabs.azkar, Tabs.progress]) {
      shellTab.value = t;
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'tab $t');
    }
  });

  testWidgets('My Chilla shows only the optional ibadat that were done', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.isha, minutes: 30);
    state.startChilla(state.today);
    await tester.pumpAndSettle();
    await openPlan(tester);
    expect(find.byKey(const Key('chilla_extras'), skipOffstage: false), findsNothing);
    state.setDone(state.today, 'ishraq', true);
    state.addPages(state.today, 3);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
        find.byKey(const Key('chilla_extras')), find.byType(Scrollable).first, const Offset(0, -200));
    expect(find.byKey(const Key('extra_ishraq')), findsOneWidget);
    expect(find.byKey(const Key('extra_quran')), findsOneWidget);
    expect(find.byKey(const Key('extra_tahajjud')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Duas of the prophets: cards, background and Quran context', (tester) async {
    await pumpApp(tester);
    azkarSubTab.value = 0;
    await openTab(tester, 'Azkar');
    await tester.dragUntilVisible(
        find.byKey(const Key('azkar_cat_anbiya')), find.byKey(const Key('azkar_list')), const Offset(0, -200));
    await tester.ensureVisible(find.byKey(const Key('azkar_cat_anbiya')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('azkar_cat_anbiya')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('anbiya_note')), findsOneWidget);
    expect(find.byKey(const Key('anbiya_anbiya_adam')), findsOneWidget);
    await tester.dragUntilVisible(
        find.byKey(const Key('anbiya_info_anbiya_yunus')), find.byKey(const Key('anbiya_list')), const Offset(0, -200));
    expect(find.textContaining('Tirmidhi 3505'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('anbiya_context_anbiya_yunus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('anbiya_context_anbiya_yunus')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.13: evening azkar locked on Home before Asr, wake-up dua marks Wake up', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.fajr, minutes: 30);
    // Early morning (after the 4:00 wake-up time, before Asr).
    final d = state.today;
    clock = () => DateTime(d.year, d.month, d.day, 6, 30);
    state.saveSettings();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('quick_evening')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('quick_evening')), matching: find.byKey(const Key('quick_locked'))),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('quick_evening')));
    await tester.pumpAndSettle();
    expect(find.byType(AzkarDetailScreen), findsNothing);
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await tester.pumpAndSettle();
    // Wake-up dua: completing it marks "Wake up".
    // Tapping "Wake up" opens the wake-up dua.
    openActivity(tester.element(find.byKey(const Key('home_list'))), state.itemById('wake')!, state.today);
    await tester.pumpAndSettle();
    expect(find.byType(AzkarDetailScreen), findsOneWidget);
    await tester.dragUntilVisible(find.byKey(const Key('azkar_mark_complete')),
        find.descendant(of: find.byType(AzkarDetailScreen), matching: find.byType(Scrollable)).first, const Offset(0, -200));
    await tester.ensureVisible(find.byKey(const Key('azkar_mark_complete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('azkar_mark_complete')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('wake'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.13: Friday Dhuhr row is Jumu\'ah with an editable jamaat time', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.dhuhr, minutes: 20);
    if (state.today.weekday != DateTime.friday) return; // only meaningful on Fridays
    await openTab(tester, 'Namaz');
    expect(find.text("Jumu'ah"), findsWidgets);
  });

  testWidgets('v3.14: zawal banner with countdown; only namaz is locked', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.dhuhr, minutes: -4);
    final now = clock();
    expect(state.isZawal(now), isTrue);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('zawal_banner')), findsOneWidget);
    expect(find.byKey(const Key('zawal_countdown')), findsOneWidget);
    expect(find.textContaining('Sahih Muslim 831'), findsWidgets);
    // Namaz items are locked, dhikr is not.
    expect(state.zawalBlocks(state.itemById('chasht')!), isTrue);
    expect(state.zawalBlocks(state.itemById('dhuhr')!), isTrue);
    expect(state.zawalBlocks(state.itemById('morning_azkar')!), isFalse);
    expect(state.zawalBlocks(state.itemById('quran_daily')!), isFalse);
    expect(state.canComplete(state.itemById('chasht')!, state.today), isFalse);
    await openTab(tester, 'Namaz');
    expect(find.byKey(const Key('zawal_row')), findsOneWidget);
    expect(tester.takeException(), isNull);
    // After Dhuhr starts the banner goes away.
    expect(state.isZawal(now.add(const Duration(minutes: 5))), isFalse);
  });

  testWidgets('v3.15: Muhasaba is marked done on leaving after writing, or with the button', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.isha, minutes: 30);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => MuhasabaScreen(date: state.today)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('muhasaba_improve')), 'Pray Fajr on time');
    await tester.pump();
    expect(state.day(state.today).done.contains('muhasaba'), isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('muhasaba'), isTrue);
    // Button: undo, then mark again.
    nav.push(MaterialPageRoute(builder: (_) => MuhasabaScreen(date: state.today)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('muhasaba_done')), 300,
        scrollable: find.descendant(of: find.byType(MuhasabaScreen), matching: find.byType(Scrollable)).first);
    await tester.tap(find.byKey(const Key('muhasaba_done')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('muhasaba'), isFalse);
    await tester.tap(find.byKey(const Key('muhasaba_mark_done')));
    await tester.pumpAndSettle();
    expect(state.day(state.today).done.contains('muhasaba'), isTrue);
  });

  testWidgets('v3.16: chilla tasbeeh counts are editable (100 / 200 / 300 / custom)', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.isha, minutes: 30);
    await openPlan(tester);
    await tester.dragUntilVisible(
        find.byKey(const Key('edit_targets_morning')), find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_targets_morning')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('all_target_200')));
    await tester.pumpAndSettle();
    for (final id in ['m_istighfar', 'm_durood', 'm_kalima1', 'm_kalima3', 'm_lailaha']) {
      final it = state.itemById(id)!;
      expect(state.dhikrTarget(it.dhikrKey!, it.dhikrTarget), 200, reason: id);
    }
    // Evening stays at its own count.
    final e = state.itemById('e_durood')!;
    expect(state.dhikrTarget(e.dhikrKey!, e.dhikrTarget), 100);
    // One item: a custom number.
    await tester.ensureVisible(find.byKey(const Key('target_item_m_durood')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target_item_m_durood')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '313');
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect(state.dhikrTarget('durood@m', 100), 313);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.17: finished azkar glide down, the next pending one comes on top', (tester) async {
    final state = await pumpApp(tester, after: PrayerName.fajr, minutes: 30);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.morning)));
    await tester.pumpAndSettle();
    final list = azkar[AzkarType.morning]!;
    final first = coreAzkarIndices(AzkarType.morning).first;
    final second = coreAzkarIndices(AzkarType.morning)[1];
    expect(find.byKey(const Key('azkar_next_chip')), findsOneWidget);
    for (var n = 0; n < list[first].count; n++) {
      await tester.tap(find.byKey(Key('zikr_morning_$first')));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(state.azkarCount(state.today, 'morning_$first'), list[first].count);
    expect(find.byKey(const Key('azkar_done_header'), skipOffstage: false), findsOneWidget);
    // The next pending zikr is now the first card, above the finished one.
    final nextY = tester.getTopLeft(find.byKey(Key('zikr_morning_$second'))).dy;
    final doneY = tester.getTopLeft(find.byKey(Key('zikr_morning_$first'), skipOffstage: false)).dy;
    expect(nextY < doneY, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('v3.17: raising a tasbeeh count never changes finished days', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs);
    final it = state.itemById('m_durood')!;
    final key = it.dhikrKey!;
    final today = state.today;
    final yesterday = today.subtract(const Duration(days: 1));
    state.setDhikrTarget(key, 10);
    state.incrementDhikr(yesterday, key, by: 10);
    expect(state.isDone(yesterday, it), isTrue);
    state.incrementDhikr(today, key, by: 10);
    state.setDhikrTarget(key, 500);
    expect(state.isDone(yesterday, it), isTrue, reason: 'past day keeps its own count');
    expect(state.dhikrTargetOn(yesterday, key, 100), 10);
    expect(state.isDone(today, it), isTrue, reason: 'today was already finished');
    final tomorrow = today.add(const Duration(days: 1));
    expect(state.dhikrTargetOn(tomorrow, key, 100), 500, reason: 'new count applies ahead');
  });
}
