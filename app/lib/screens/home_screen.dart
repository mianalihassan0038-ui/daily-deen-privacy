import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/azkar.dart';
import '../data/routine.dart';
import '../services/hijri.dart';
import '../strings.dart';
import '../widgets/common.dart';
import '../widgets/islamic_art.dart';
import '../widgets/sky.dart';
import 'azkar_screen.dart';
import 'chilla_screen.dart';
import 'more_screen.dart';
import 'navigation.dart';
import 'report_screen.dart';
import '../services/report.dart';
import 'settings_screen.dart';
import 'shell.dart';
import '../services/schedule.dart';
import '../services/notifications.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _now = clock();
  bool _showEarlier = false;
  bool _showOpen = false;
  bool _resumed = true;

  bool get _visible => shellTab.value == Tabs.home && _resumed;

  /// Ticks every second only while Home is visible and the app is in the
  /// foreground (for countdowns); otherwise no timer runs.
  void _syncTimer() {
    if (_visible) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = clock());
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _onTab() {
    _syncTimer();
    if (_visible && mounted) setState(() => _now = clock());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    shellTab.addListener(_onTab);
    _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _resumed = s == AppLifecycleState.resumed;
    _syncTimer();
    if (!mounted) return;
    final state = AppScope.of(context);
    if (_resumed) {
      setState(() => _now = clock());
      state.onResume();
    } else if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive) {
      state.flush(); // make sure pending writes reach disk
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    shellTab.removeListener(_onTab);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final entries = state.scheduleFor(today, now: now);
    final open = [...state.carriedOver(now: now), ...entries.where((e) => e.isOpen)];
    final upcoming = entries.where((e) => e.state == ActivityState.upcoming).toList();
    final earlier = entries
        .where((e) =>
            e.state == ActivityState.completed || e.state == ActivityState.missed || e.state == ActivityState.skipped)
        .toList()
        .reversed
        .toList();

    // Current focus: an open prayer first, then the earliest open mandatory
    // activity, then optional; otherwise the next upcoming activity (locked).
    ScheduledActivity? current;
    for (final e in open) {
      if (e.item.prayerKey != null) {
        current = e;
        break;
      }
    }
    current ??= open.where((e) => !e.item.optional).firstOrNull ?? open.firstOrNull;
    final isUpcoming = current == null && upcoming.isNotEmpty;
    current ??= upcoming.firstOrNull;
    final otherOpen = open.where((e) => e != current).toList();
    final nextUp = upcoming.where((e) => e != current).take(4).toList();

    final missedCount = earlier.where((e) => e.state == ActivityState.missed).length;
    final chillaActive = state.chillaOn(today) != null;

    return ListView(
      key: const Key('home_list'),
      padding: EdgeInsets.zero,
      children: [
        _Header(now: now),
        Transform.translate(
          offset: const Offset(0, -30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!state.prayerTimes(today).reliable) ...[
                  Card(
                    color: AppColors.delayed.withValues(alpha: 0.15),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber, color: AppColors.delayed),
                      title: Text(s.t('times_unreliable')),
                      onTap: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrayerSettingsScreen())),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ValueListenableBuilder<bool>(
                  valueListenable: NotificationService.instance.exactBlocked,
                  builder: (context, blocked, _) => !blocked
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            key: const Key('exact_banner'),
                            child: ListTile(
                              leading: const Icon(Icons.alarm_on, color: AppColors.gold),
                              title: Text(s.t('exact_banner'), style: const TextStyle(fontSize: 13)),
                              trailing: FilledButton(
                                onPressed: () async {
                                  await NotificationService.instance.requestExactAlarms();
                                  await NotificationService.instance.reschedule(state);
                                },
                                child: Text(s.t('allow')),
                              ),
                            ),
                          ),
                        ),
                ),
                if (state.isZawal(now)) ...[
                  _ZawalBanner(now: now),
                  const SizedBox(height: 12),
                ],
                if (current != null)
                  _NowCard(
                    entry: current,
                    upcoming: isUpcoming,
                    now: now,
                    next: nextUp.firstOrNull,
                    moreOpen: otherOpen.length,
                    showingMore: _showOpen,
                    onMore: () => setState(() => _showOpen = !_showOpen),
                  ),
                if (current == null && entries.isNotEmpty)
                  Card3D(
                    child: Row(children: [
                      const Orb(icon: Icons.celebration, colors: Jewel.gold, size: 42, radius: 14),
                      const SizedBox(width: 12),
                      Expanded(child: Text(s.t('all_done'), style: const TextStyle(fontWeight: FontWeight.w800))),
                    ]),
                  ),
                if (_showOpen && otherOpen.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DecoratedBox(
                    key: const Key('now_section'),
                    decoration: card3d(context, radius: 22),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(children: [
                        for (var i = 0; i < otherOpen.length; i++) ...[
                          RoutineTile(item: otherOpen[i].item, date: otherOpen[i].date, now: now),
                          if (i < otherOpen.length - 1) const Divider(indent: 60),
                        ],
                      ]),
                    ),
                  ),
                ],
                _SectionHead(s.t('quick_track')),
                const _QuickGrid(),
                if (earlier.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _EarlierPill(
                    missed: missedCount,
                    open: _showEarlier,
                    onTap: () => setState(() => _showEarlier = !_showEarlier),
                  ),
                  if (_showEarlier) ...[
                    const SizedBox(height: 10),
                    DecoratedBox(
                      key: const Key('earlier_section'),
                      decoration: card3d(context, radius: 22),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(children: [
                          for (final e in earlier) RoutineTile(item: e.item, date: e.date, now: now),
                        ]),
                      ),
                    ),
                  ],
                ],
                _SectionHead(s.t('dua_of_day')),
                const _DuaOfDayCard(),
                // My Chilla only while a chilla is running; otherwise the
                // page ends after the dua.
                if (chillaActive) ...[
                  _SectionHead(s.t('my_daily_plan')),
                  const _PlanCard(),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHead extends StatelessWidget {
  final String text;
  const _SectionHead(this.text);

  @override
  Widget build(BuildContext context) {
    final urdu = AppScope.of(context).settings.urdu;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Text(text,
          style: urdu
              ? const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)
              : displayStyle(size: 19, weight: FontWeight.w700)),
    );
  }
}

/// Collapsed "Earlier today · N missed ›" pill.
class _EarlierPill extends StatelessWidget {
  final int missed;
  final bool open;
  final VoidCallback onTap;
  const _EarlierPill({required this.missed, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Card3D(
      key: const Key('earlier_toggle'),
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Row(children: [
        const Orb(icon: Icons.history, colors: Jewel.sky, size: 30, radius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Text(s.t('earlier_today'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (missed > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: AppColors.missed.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text('${ltr('$missed')} ${s.t('missed')}',
                style: const TextStyle(color: AppColors.missed, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        Icon(open ? Icons.expand_less : Icons.chevron_right, color: Theme.of(context).colorScheme.outline),
      ]),
    );
  }
}

/// Quick Track: Namaz, Quran, Morning and Evening azkar at a glance.
class _QuickGrid extends StatelessWidget {
  const _QuickGrid();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    final rec = state.day(today);
    final target = state.settings.quranTarget <= 0 ? 1 : state.settings.quranTarget;
    const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final prayed = prayers.where((k) => rec.prayer(k) != PrayerStatus.none && rec.prayer(k) != PrayerStatus.missed).length;
    int azkarDone(AzkarType t) => coreAzkarDone(t, (k) => state.azkarCount(today, k));
    final mTotal = coreAzkarIndices(AzkarType.morning).length;
    final eTotal = coreAzkarIndices(AzkarType.evening).length;
    final mDone = rec.done.contains('morning_azkar');
    final eDone = rec.done.contains('evening_azkar');
    final eItem = state.itemById('evening_azkar') ?? defaultRoutine.firstWhere((e) => e.id == 'evening_azkar');
    final eWindow = state.windowOf(eItem, today);
    final eLocked = !eDone && state.activityState(eItem, today) == ActivityState.upcoming;
    final pages = rec.quranPages;

    Widget tile(Widget t) => Expanded(child: t);
    return Column(children: [
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tile(_QuickCard(
            key: const Key('quick_namaz'),
            icon: Icons.mosque,
            colors: Jewel.blue,
            title: s.t('namaz'),
            value: ltr('$prayed/5'),
            progress: prayed / 5,
            onTap: () => ShellScope.go(context, Tabs.namaz),
          )),
          const SizedBox(width: 12),
          tile(_QuickCard(
            key: const Key('quick_quran'),
            icon: Icons.menu_book,
            colors: Jewel.green,
            title: s.t('quran'),
            // Never show "8/1": once the target is met, show pages read.
            value: pages >= target ? '${ltr('$pages')} ${s.t('pages')} ✓' : '${ltr('$pages/$target')} ${s.t('pages')}',
            progress: pages / target,
            onTap: () => ShellScope.go(context, Tabs.quran),
          )),
        ]),
      ),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tile(_QuickCard(
            key: const Key('quick_morning'),
            icon: Icons.wb_sunny,
            colors: Jewel.gold,
            title: s.t('morning_azkar'),
            value: mDone ? s.t('completed') : ltr('${azkarDone(AzkarType.morning)}/$mTotal'),
            progress: mDone ? 1 : azkarDone(AzkarType.morning) / mTotal,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.morning))),
          )),
          const SizedBox(width: 12),
          tile(_QuickCard(
            key: const Key('quick_evening'),
            icon: Icons.nights_stay,
            colors: Jewel.violet,
            title: s.t('evening_azkar'),
            locked: eLocked,
            value: eDone
                ? s.t('completed')
                : eLocked
                    ? ltr('${s.t('starts_at')} ${formatTime(eWindow.start, urdu: urdu)}')
                    : ltr('${azkarDone(AzkarType.evening)}/$eTotal'),
            progress: eDone ? 1 : (eLocked ? 0 : azkarDone(AzkarType.evening) / eTotal),
            // Evening azkar stay locked until their time (after Asr).
            onTap: eLocked
                ? () => ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                      content: Text('${s.t('evening_locked')} • ${formatTime(eWindow.start, urdu: urdu)}')))
                : () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const AzkarDetailScreen(type: AzkarType.evening))),
          )),
        ]),
      ),
      if (urdu) const SizedBox(height: 2),
    ]);
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final String title;
  final String value;
  final double progress;
  final VoidCallback onTap;
  final bool locked;
  const _QuickCard({
    this.locked = false,
    super.key,
    required this.icon,
    required this.colors,
    required this.title,
    required this.value,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0).toDouble();
    final done = p >= 1;
    return Card3D(
      radius: 22,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Orb(icon: icon, colors: locked ? const [Color(0xFFB9C2BD), Color(0xFF7D8A83)] : colors, size: 42, radius: 14),
          const Spacer(),
          locked
              ? Icon(Icons.lock_clock, key: const Key('quick_locked'), color: Theme.of(context).colorScheme.outline, size: 26)
              : done
              ? const Orb(icon: Icons.check, colors: Jewel.green, size: 30, radius: 15)
              : ProgressRing(
                  value: p,
                  size: 32,
                  stroke: 4,
                  color: colors.first,
                  trackColor: colors.first.withValues(alpha: 0.15),
                ),
        ]),
        const SizedBox(height: 10),
        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700, color: tone(context, colors.last, 0.55), fontSize: 13)),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  final DateTime now;
  const _Header({required this.now});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    final hijri = HijriDate.fromGregorian(today, adjustDays: state.settings.hijriAdjust);
    final name = state.settings.userName.trim();
    final dateLine = urdu
        ? '${weekdaysUr[today.weekday - 1]}، ${today.day} ${monthsUr[today.month - 1]}  •  ${hijri.format(true)}'
        : '${weekdaysEn[today.weekday - 1].substring(0, 3)}, ${today.day} ${monthsEn[today.month - 1].substring(0, 3)}  •  ${hijri.format(false)}';
    final photo = state.settings.profileImage;
    final phase = skyPhaseFor(state);
    final phaseLabel = s.t('phase_${phase.name}');
    final phaseIcon = switch (phase) {
      SkyPhase.sunrise => Icons.wb_twilight,
      SkyPhase.noon => Icons.wb_sunny,
      SkyPhase.sunset => Icons.wb_twilight,
      SkyPhase.night => Icons.nightlight_round,
    };

    Widget roundBtn(Key key, String tip, IconData icon, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: IconButton(
            key: key,
            tooltip: tip,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
            ),
            icon: Icon(icon, color: Colors.white),
            onPressed: onTap,
          ),
        );

    return IslamicHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 92),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(phaseIcon, size: 14, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(phaseLabel,
                      key: const Key('sky_phase'),
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
              const Spacer(),
              if (photo != null && File(photo).existsSync())
                CircleAvatar(radius: 18, backgroundImage: FileImage(File(photo))),
              roundBtn(const Key('more_features'), s.t('more_features'), Icons.apps_rounded,
                  () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MoreFeaturesScreen()))),
              roundBtn(const Key('settings_button'), s.t('settings'), Icons.settings_outlined,
                  () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
            ]),
            const SizedBox(height: 10),
            Text(
              name.isEmpty ? s.t('salam') : '${s.t('salam_comma')} $name',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: urdu
                  ? const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)
                  : displayStyle(size: 25, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(dateLine,
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.location_on, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(state.settings.locationName,
                    overflow: TextOverflow.ellipsis,
                    // Coordinates / Latin names must not be reordered in RTL.
                    textDirection:
                        RegExp(r'^[\x00-\x7F]*$').hasMatch(state.settings.locationName) ? TextDirection.ltr : null,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// The activity the user should focus on now (or the next one, locked).
class _NowCard extends StatelessWidget {
  final ScheduledActivity entry;
  final bool upcoming;
  final DateTime now;
  final ScheduledActivity? next;
  final int moreOpen;
  final bool showingMore;
  final VoidCallback onMore;
  const _NowCard({
    required this.entry,
    required this.upcoming,
    required this.now,
    required this.next,
    required this.moreOpen,
    required this.showingMore,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final item = entry.item;
    final w = entry.window;
    final progress = state.countedProgress(item, entry.date);
    final remaining = (upcoming ? w.start : w.end).difference(now);
    final (icon, color) = categoryVisual(item.category);
    final yesterday = entry.date.isBefore(DateTime(now.year, now.month, now.day));

    String cta;
    VoidCallback? onCta;
    if (upcoming) {
      cta = '${s.t('locked_until')} ${formatTime(w.start, urdu: urdu)}';
    } else if (item.prayerKey != null) {
      cta = s.t('mark_prayed');
      onCta = () => showPrayerStatusSheet(context, state, entry.date, item.prayerKey!);
    } else if (progress != null) {
      cta = progress.$1 > 0 ? '${s.t('continue')} (${progress.$1}/${progress.$2})' : s.t('start_now');
      onCta = () => openActivity(context, item, entry.date);
    } else if (hasOwnScreen(item)) {
      cta = s.t('start_now');
      onCta = () => openActivity(context, item, entry.date);
    } else {
      cta = s.t('mark_completed');
      onCta = () => tryToggle(context, state, entry.date, item);
    }
    final orbColors = [Color.lerp(color, Colors.white, 0.25)!, Color.lerp(color, Colors.black, 0.35)!];
    final muted = theme.colorScheme.outline;

    return Container(
      key: const Key('now_card'),
      decoration: card3d(context, radius: 26, tint: const Color(0xFF064E36)),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(upcoming ? s.t('next_activity') : s.t('do_this_now'),
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.emeraldMid, fontSize: 13, letterSpacing: urdu ? 0 : 0.6)),
          ),
          StateChip(state: upcoming ? ActivityState.upcoming : entry.state),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Orb(icon: icon, colors: orbColors, size: 50, radius: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(itemNameOn(item, urdu, entry.date) + (yesterday ? ' (${s.t('yesterday')})' : ''),
                  key: const Key('now_title'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: urdu ? const TextStyle(fontSize: 19, fontWeight: FontWeight.w800) : displayStyle(size: 21)),
              Text(ltr('${formatTime(w.start, urdu: urdu)} – ${formatTime(w.end, urdu: urdu)}'),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.emeraldLight.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            Icon(upcoming ? Icons.lock_clock : Icons.timer_outlined, size: 18, color: AppColors.emeraldMid),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '${upcoming ? s.t('starts_in') : s.t('time_left')}  ${formatDuration(remaining.isNegative ? Duration.zero : remaining)}',
                  key: const Key('countdown'),
                  style: urdu
                      ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.emeraldMid)
                      : displayStyle(size: 19, weight: FontWeight.w700, color: AppColors.emeraldMid),
                ),
              ),
            ),
          ]),
        ),
        if (progress != null && !upcoming) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.$2 == 0 ? 0 : (progress.$1 / progress.$2).clamp(0.0, 1.0).toDouble(),
              minHeight: 7,
              color: AppColors.emeraldLight,
              backgroundColor: AppColors.emeraldLight.withValues(alpha: 0.15),
            ),
          ),
        ],
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: onCta == null ? null : jewelGreen,
            boxShadow: onCta == null ? null : raisedShadow(const Color(0xFF064E36)),
          ),
          child: FilledButton(
            key: const Key('now_cta'),
            onPressed: onCta,
            style: FilledButton.styleFrom(
              backgroundColor: onCta == null ? null : Colors.transparent,
              shadowColor: Colors.transparent,
              minimumSize: const Size.fromHeight(50),
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(cta, style: const TextStyle(fontWeight: FontWeight.w800))),
          ),
        ),
        if (next != null || moreOpen > 0) ...[
          const SizedBox(height: 8),
          Row(children: [
            if (next != null)
              Expanded(
                child: Text(
                  '${s.t('next')}: ${itemNameOn(next!.item, urdu, next!.date)} • ${ltr(formatTime(next!.window.start, urdu: urdu))}',
                  key: const Key('next_line'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              )
            else
              const Spacer(),
            if (moreOpen > 0)
              TextButton(
                key: const Key('more_open'),
                onPressed: onMore,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.emeraldMid,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: Text('${ltr('$moreOpen')} ${s.t('more_open')} ${showingMore ? '˄' : '›'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
          ]),
        ],
      ]),
    );
  }
}

/// Small coloured label for an activity state.
class StateChip extends StatelessWidget {
  final ActivityState state;
  const StateChip({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final (label, color, icon) = stateVisual(s, state, Theme.of(context).colorScheme.outline);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

(String, Color, IconData) stateVisual(S s, ActivityState st, Color neutral) => switch (st) {
      ActivityState.upcoming => (s.t('upcoming'), neutral, Icons.lock_clock),
      ActivityState.active => (s.t('active'), AppColors.onTime, Icons.play_circle_outline),
      ActivityState.inProgress => (s.t('in_progress'), AppColors.pending, Icons.timelapse),
      ActivityState.completed => (s.t('completed'), AppColors.onTime, Icons.check_circle),
      ActivityState.missed => (s.t('missed'), AppColors.missed, Icons.warning_amber),
      ActivityState.skipped => (s.t('skipped'), AppColors.delayed, Icons.skip_next),
    };

/// Icon + colour per prayer.
(IconData, Color) prayerVisual(String key) => switch (key) {
      'fajr' => (Icons.wb_twilight, const Color(0xFF3E7BC4)),
      'sunrise' => (Icons.wb_sunny_outlined, const Color(0xFFE0A030)),
      'dhuhr' => (Icons.wb_sunny, const Color(0xFFE09A2D)),
      'asr' => (Icons.light_mode, const Color(0xFFD9822B)),
      'maghrib' => (Icons.wb_twilight, const Color(0xFFD45A3A)),
      _ => (Icons.nightlight_round, const Color(0xFF5B4BB7)),
    };

/// Gradient for each prayer's orb.
List<Color> prayerOrb(String key) => switch (key) {
      'fajr' => Jewel.sky,
      'sunrise' => Jewel.gold,
      'dhuhr' => Jewel.gold,
      'asr' => Jewel.orange,
      'maghrib' => Jewel.rose,
      _ => Jewel.violet,
    };

/// Prayer name on [date] (Friday's Dhuhr is Jumu'ah).
String prayerTitle(S s, String key, DateTime date) => isJummah(key, date) ? s.t('jummah') : s.t(key);

/// Status label on [date]: on Friday, with jamaat means Jumu'ah was prayed,
/// alone means Dhuhr was prayed instead.
String statusLabelOn(S s, PrayerStatus st, String key, DateTime date) {
  if (isJummah(key, date)) {
    if (st == PrayerStatus.jamaat) return s.t('jummah_prayed');
    if (st == PrayerStatus.alone) return s.t('dhuhr_alone');
  }
  return statusLabel(s, st);
}

/// Lets the user set their masjid's Jumu'ah jamaat time.
Future<void> editJummahTime(BuildContext context, AppState state) async {
  final m = state.settings.jummahMinutes;
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    helpText: state.s.t('jummah_time'),
  );
  if (t == null) return;
  state.settings.jummahMinutes = t.hour * 60 + t.minute;
  state.saveSettings();
}

String statusLabel(S s, PrayerStatus st) => switch (st) {
      PrayerStatus.none => s.t('pending'),
      PrayerStatus.alone => s.t('on_time'),
      PrayerStatus.jamaat => s.t('with_jamaat'),
      PrayerStatus.qaza => s.t('delayed'),
      PrayerStatus.missed => s.t('missed'),
    };

Color statusColor(PrayerStatus st) => switch (st) {
      PrayerStatus.none => AppColors.pending,
      PrayerStatus.alone => AppColors.onTime,
      PrayerStatus.jamaat => AppColors.jamaat,
      PrayerStatus.qaza => AppColors.delayed,
      PrayerStatus.missed => AppColors.missed,
    };

/// Bottom sheet to set a prayer's status manually.
Future<void> showPrayerStatusSheet(BuildContext context, AppState state, DateTime date, String key) {
  final s = state.s;
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (c) {
      final current = state.day(date).prayer(key);
      final canRecord = state.canRecordPrayer(date, key);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(prayerTitle(s, key, date), style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            if (date.isBefore(state.today))
              Text(s.t('editing_past_day'), style: Theme.of(c).textTheme.bodySmall?.copyWith(color: AppColors.delayed)),
            if (!canRecord) Text(s.t('not_started_yet'), style: Theme.of(c).textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final st in [PrayerStatus.jamaat, PrayerStatus.alone, PrayerStatus.qaza, PrayerStatus.missed, PrayerStatus.none])
              ListTile(
                key: Key('sheet_status_${st.name}'),
                enabled: canRecord || st == PrayerStatus.none,
                leading: Icon(st == current ? Icons.radio_button_checked : Icons.radio_button_off, color: statusColor(st)),
                title: Text(st == PrayerStatus.none ? s.t('not_recorded') : statusLabelOn(s, st, key, date)),
                onTap: () {
                  Navigator.pop(c);
                  trySetPrayer(context, state, date, key, st);
                },
              ),
          ],
        ),
      );
    },
  );
}

class _DuaOfDayCard extends StatelessWidget {
  const _DuaOfDayCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final urdu = state.settings.urdu;
    final pool = dailyDuaPool;
    final today = state.today;
    final dayOfYear = today.difference(DateTime(today.year)).inDays;
    final dua = pool[dayOfYear % pool.length];
    final title = urdu ? dua.titleUr : dua.titleEn;
    return Card3D(
      key: const Key('dua_card'),
      gradient: jewelGreen,
      tint: const Color(0xFF064E36),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ZikrDetailScreen(zikr: dua))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Orb(icon: Icons.auto_awesome, colors: Jewel.gold, size: 34, radius: 12),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title.isEmpty ? AppScope.of(context).s.t('dua_of_day') : title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.goldLight)),
            ),
          ]),
          const SizedBox(height: 10),
          Text(dua.arabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: arabicStyle(context, size: 22).copyWith(color: Colors.white)),
          const SizedBox(height: 8),
          Text(urdu ? urduText(dua.ur) : dua.en,
              maxLines: urdu ? 4 : 3,
              overflow: TextOverflow.ellipsis,
              style: (urdu ? urduStyle(context) : const TextStyle()).copyWith(color: Colors.white.withValues(alpha: 0.92))),
          const SizedBox(height: 6),
          Text(dua.reference,
              style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.goldLight)),
        ],
      ),
    );
  }
}

/// One routine checklist row, aware of the schedule state: upcoming items
/// are locked, missed ones are flagged, completed ones show their time. The
/// check button toggles completion, the row opens the related screen and a
/// long-press offers skip / edit.
class RoutineTile extends StatelessWidget {
  final RoutineItem item;
  final DateTime date;
  final DateTime? now;
  const RoutineTile({super.key, required this.item, required this.date, this.now});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final urdu = state.settings.urdu;
    final s = state.s;
    final t = now ?? clock();
    final st = state.activityState(item, date, now: t);
    final done = st == ActivityState.completed;
    final skipped = st == ActivityState.skipped;
    final missed = st == ActivityState.missed;
    final locked = st == ActivityState.upcoming;
    final theme = Theme.of(context);
    final w = state.windowOf(item, date);

    String timing;
    if (done) {
      final at = state.completedTime(date, item.id);
      timing = at == null ? s.t('completed') : '${s.t('completed_at')} ${formatTime(at, urdu: urdu)}';
    } else if (locked) {
      final d = w.start.difference(t);
      timing = '${formatTime(w.start, urdu: urdu)} • ${s.t('starts_in')} ${formatDuration(d.isNegative ? Duration.zero : d)}';
    } else if (missed) {
      timing = '${s.t('missed')} • ${formatTime(w.start, urdu: urdu)} – ${formatTime(w.end, urdu: urdu)}';
    } else if (skipped) {
      timing = s.t('skipped');
    } else {
      timing = '${s.t('until')} ${formatTime(w.end, urdu: urdu)}';
    }
    final subtitle = [timing, state.targetLabel(item, urdu), if (item.optional) s.t('optional')]
        .where((e) => e.isNotEmpty)
        .join(' • ');
    final progress = state.countedProgress(item, date);
    final (icon, color) = categoryVisual(item.category);
    final faded = done || skipped || locked;

    return ListTile(
      key: Key('routine_${item.id}'),
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      onTap: () => openActivity(context, item, date),
      onLongPress: () => showActivitySheet(context, item, date),
      leading: IconBadge(locked ? Icons.lock_clock : icon, color: missed ? AppColors.missed : color, size: 38),
      title: Text(
        itemNameOn(item, urdu, date),
        style: TextStyle(
          fontWeight: FontWeight.w600,
          decoration: done || skipped ? TextDecoration.lineThrough : null,
          color: faded ? theme.colorScheme.onSurface.withValues(alpha: 0.55) : (missed ? AppColors.missed : null),
        ),
      ),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: missed ? AppColors.missed : null)),
        if (progress != null && !done && !locked) ...[
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.$2 == 0 ? 0 : (progress.$1 / progress.$2).clamp(0.0, 1.0).toDouble(),
                  minHeight: 5,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.14),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('${progress.$1}/${progress.$2}',
                style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ],
      ]),
      trailing: IconButton(
        key: Key('routine_check_${item.id}'),
        tooltip: locked ? s.t('locked') : (done ? s.t('mark_not_done') : s.t('mark_done')),
        iconSize: 32,
        onPressed: () => tryToggle(context, state, date, item),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: done
              ? const Seal(key: ValueKey('done'), size: 30)
              : locked
                  ? Icon(Icons.lock_outline, key: const ValueKey('locked'), color: theme.colorScheme.outline)
                  : SealOutline(key: const ValueKey('todo'), size: 30, color: missed ? AppColors.missed : null),
        ),
      ),
    );
  }
}

/// "My Chilla" card: day x/40 and today's chilla tasks.
class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final chilla = state.chillaOn(state.today);
    final (done, total) = chillaProgress(state, state.today);
    void open() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReportScreen()));
    return DecoratedBox(
      decoration: card3d(context, gradient: jewelGreen, tint: const Color(0xFF064E36), radius: 24),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
        key: const Key('open_daily_plan'),
        onTap: open,
        child: Ink(
          child: Stack(children: [
            const Positioned(
              right: 0,
              bottom: 0,
              width: 150,
              height: 70,
              child: CustomPaint(painter: MosqueSkylinePainter(color: Color(0x33000000))),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                ProgressRing(
                  value: chilla == null ? 0 : chilla.$2 / 40,
                  size: 70,
                  stroke: 7,
                  color: AppColors.gold,
                  trackColor: Colors.white24,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(chilla == null ? '—' : '${chilla.$2}',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    const Text('/ 40', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ]),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('my_daily_plan'),
                        style: const TextStyle(color: AppColors.goldLight, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      chilla == null
                          ? s.t('daily_plan_sub')
                          : '${s.t('chilla')} ${chilla.$1.toString().padLeft(2, '0')} • ${s.t('day')} ${chilla.$2.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    if (chilla != null) ...[
                      Text('${s.t('chilla_today')}: $done/$total', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 6,
                          color: AppColors.gold,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('open_chilla'),
                          style: TextButton.styleFrom(foregroundColor: AppColors.goldLight, padding: EdgeInsets.zero),
                          onPressed: () =>
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChillaScreen())),
                          icon: const Icon(Icons.grid_view, size: 16),
                          label: Text(s.t('chilla_40_view')),
                        ),
                      ),
                    ] else
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: AppColors.emerald,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        ),
                        onPressed: () => state.startChilla(state.today),
                        child: Text(s.t('start_chilla')),
                      ),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: AppColors.goldLight),
              ]),
            ),
          ]),
        ),
      ),
      ),
    );
  }
}


/// Zawal: no namaz until Dhuhr, with a live countdown (Sahih Muslim 831).
class _ZawalBanner extends StatelessWidget {
  final DateTime now;
  const _ZawalBanner({required this.now});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final (start, end) = state.zawalWindow(state.today);
    final left = end.difference(now);
    final total = end.difference(start).inSeconds;
    final ratio = total <= 0 ? 0.0 : (1 - left.inSeconds / total).clamp(0.0, 1.0).toDouble();
    return Card3D(
      key: const Key('zawal_banner'),
      gradient: const LinearGradient(
        colors: [Color(0xFFF59A55), Color(0xFFD2556A), Color(0xFF6B3A7A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      tint: const Color(0xFF6B3A7A),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Orb(icon: Icons.wb_sunny, colors: Jewel.gold, size: 46, radius: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('zawal_now'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              Text(ltr('${formatTime(start, urdu: urdu)} – ${formatTime(end, urdu: urdu)}'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(s.t('zawal_ends_in'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
            Text(formatDuration(left.isNegative ? Duration.zero : left),
                key: const Key('zawal_countdown'),
                style: const TextStyle(color: AppColors.goldLight, fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            color: AppColors.goldLight,
            backgroundColor: Colors.white24,
          ),
        ),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.lock_clock, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(s.t('zawal_hint'),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.95), fontSize: 13, height: urdu ? 1.9 : 1.35)),
          ),
        ]),
      ]),
    );
  }
}
