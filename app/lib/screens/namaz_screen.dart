import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/routine.dart';
import '../services/prayer_times.dart';
import '../strings.dart';
import '../widgets/common.dart';
import '../widgets/date_switcher.dart';
import 'home_screen.dart' show editJummahTime, prayerOrb, prayerTitle, prayerVisual, statusLabelOn, showPrayerStatusSheet, statusColor, statusLabel;
import 'navigation.dart' show trySetPrayer, tryToggle;
import 'qibla_screen.dart';
import 'settings_screen.dart' show PrayerSettingsScreen, editPrayerTime;

class NamazScreen extends StatefulWidget {
  const NamazScreen({super.key});

  @override
  State<NamazScreen> createState() => _NamazScreenState();
}

class _NamazScreenState extends State<NamazScreen> {
  int _tab = 0;
  DateTime? _date;
  Timer? _timer;
  DateTime _now = clock();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = clock());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    return Column(
      children: [
        ScreenHeader(
          title: s.t('namaz_tracker'),
          actions: [
            IconButton(
              tooltip: s.t('prayer_settings'),
              icon: const Icon(Icons.tune, color: Colors.white),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrayerSettingsScreen())),
            ),
          ],
          bottom: HeaderTabs(
            labels: [s.t('today_total'), s.t('week'), s.t('month')],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (_tab) {
              0 => _TodayTab(
                  key: const ValueKey('today'),
                  date: _date ?? state.today,
                  now: _now,
                  onDate: (d) => setState(() => _date = d),
                ),
              1 => const _WeekTab(key: ValueKey('week')),
              _ => const _MonthTab(key: ValueKey('month')),
            },
          ),
        ),
      ],
    );
  }
}

class _TodayTab extends StatelessWidget {
  final DateTime date;
  final DateTime now;
  final ValueChanged<DateTime> onDate;
  const _TodayTab({super.key, required this.date, required this.now, required this.onDate});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final times = state.prayerTimes(date);
    final isToday = date == state.today;
    final weekDays = [for (var i = 6; i >= 0; i--) state.today.subtract(Duration(days: i))];
    final weekValues = [for (final d in weekDays) state.day(d).farzPrayed / 5];
    final weekAvg = weekValues.fold(0.0, (a, b) => a + b) / 7;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // ---------- hero ----------
        if (isToday) _PrayerHero(now: now),
        const SizedBox(height: 12),
        DateSwitcher(date: date, onChanged: onDate),
        SectionTitle(s.t('all_prayers')),
        DecoratedBox(
          decoration: card3d(context, radius: 24),
          child: Material(
            type: MaterialType.transparency,
            child: Column(children: [
            for (final p in PrayerName.values)
              if (p == PrayerName.sunrise)
                ListTile(
                  dense: true,
                  leading: Orb(icon: prayerVisual('sunrise').$1, colors: prayerOrb('sunrise'), size: 36, radius: 12),
                  title: Text(s.t('sunrise')),
                  trailing: Text(formatTime(times[p], urdu: urdu), style: theme.textTheme.bodySmall),
                )
              else ...[
                // Zawal sits just before Dhuhr.
                if (p == PrayerName.dhuhr)
                  Builder(builder: (context) {
                    final (zs, ze) = state.zawalWindow(date);
                    final active = isToday && state.isZawal(now);
                    return ListTile(
                      key: const Key('zawal_row'),
                      dense: true,
                      tileColor: active ? AppColors.missed.withValues(alpha: 0.10) : null,
                      leading: const Orb(icon: Icons.do_not_disturb_on_outlined, colors: Jewel.rose, size: 36, radius: 12),
                      title: Text(s.t('zawal_time'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(active
                          ? '${s.t('zawal_ends_in')} ${formatDuration(ze.difference(now))}'
                          : s.t('zawal_hint'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      trailing: Text(ltr('${formatTime(zs, urdu: urdu)} – ${formatTime(ze, urdu: urdu)}'),
                          style: theme.textTheme.bodySmall),
                    );
                  }),
                _PrayerRow(date: date, prayerKey: p.name, time: times[p], now: now),
              ],
            const Divider(height: 1),
            CheckboxListTile(
              key: const Key('witr_check'),
              value: state.witrDone(date),
              onChanged: state.witrDone(date) || state.canComplete(state.itemById('witr') ?? defaultRoutine.firstWhere((e) => e.id == 'witr'), date)
                  ? (_) => state.toggleSunnah(date, 'witr')
                  : null,
              secondary: const Orb(icon: Icons.nights_stay, colors: Jewel.violet, size: 36, radius: 12),
              title: Text(s.t('witr')),
              subtitle: Text(s.t('witr_hint')),
            ),
          ]),
          ),
        ),
        SectionTitle('${s.t('nawafil')} • ${s.t('optional')}'),
        _NawafilRow(date: date),
        const SizedBox(height: 12),
        _QiblaCard(),
        const SizedBox(height: 6),
        Text(s.t('prayer_tap_hint'), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        SectionTitle(s.t('prayer_stats')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${(weekAvg * 100).round()}%',
                      style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
                  Text(s.t('this_week')),
                ]),
                const SizedBox(width: 16),
                Expanded(
                  child: MiniBarChart(
                    values: weekValues,
                    labels: [for (final d in weekDays) (urdu ? weekdaysUr : weekdaysEn)[d.weekday - 1].substring(0, urdu ? 1 : 2)],
                    height: 90,
                    highlight: 6,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // ---------- qaza ----------
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.t('qaza_pending'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text('${state.qazaPending}', style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary)),
                    ],
                  ),
                ),
                Flexible(
                  child: Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.end, children: [
                    OutlinedButton(onPressed: () => state.changeQaza(1), child: Text(s.t('qaza_add'))),
                    FilledButton(
                      onPressed: state.qazaPending > 0 ? () => state.changeQaza(-1) : null,
                      child: Text(s.t('qaza_done')),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(s.t('disclaimer'), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

class _PrayerRow extends StatelessWidget {
  final DateTime date;
  final String prayerKey;
  final DateTime time;
  final DateTime now;
  const _PrayerRow({required this.date, required this.prayerKey, required this.time, required this.now});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final rec = state.day(date);
    final stored = rec.prayer(prayerKey);
    // Past window never recorded -> shown as Missed (not stored; can be corrected).
    final status = state.effectivePrayerStatus(date, prayerKey, now: now);
    final autoMissed = stored == PrayerStatus.none && status == PrayerStatus.missed;
    final started = state.canRecordPrayer(date, prayerKey, now: now);
    final (icon, _) = prayerVisual(prayerKey);
    final sunnah = rec.sunnah.contains(prayerKey);

    final jummah = isJummah(prayerKey, date);
    final label = status != PrayerStatus.none
        ? statusLabelOn(s, status, prayerKey, date) + (autoMissed ? ' • ${s.t('not_recorded')}' : '')
        : (started ? s.t('pending') : '${s.t('locked')} • ${s.t('starts_at')} ${formatTime(time, urdu: urdu)}');
    final labelColor = status != PrayerStatus.none ? statusColor(status) : (started ? AppColors.pending : theme.colorScheme.outline);

    return ExpansionTile(
      key: Key('prayer_$prayerKey'),
      shape: const Border(),
      collapsedShape: const Border(),
      leading: Orb(icon: icon, colors: prayerOrb(prayerKey), size: 40, radius: 14),
      title: Row(children: [
        Expanded(child: Text(prayerTitle(s, prayerKey, date), style: const TextStyle(fontWeight: FontWeight.w700))),
        if (state.hasFixedTime(prayerKey)) const Icon(Icons.push_pin, size: 14, color: AppColors.gold),
        Text(formatTime(time, urdu: urdu), style: theme.textTheme.bodyMedium),
      ]),
      subtitle: Row(children: [
        Icon(
          isPrayed(status)
              ? Icons.check_circle
              : status == PrayerStatus.missed
                  ? Icons.cancel
                  : (started ? Icons.radio_button_unchecked : Icons.lock_clock),
          size: 14,
          color: labelColor,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label,
              overflow: TextOverflow.ellipsis, style: TextStyle(color: labelColor, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        if (status == PrayerStatus.jamaat) ...[
          const SizedBox(width: 6),
          const Icon(Icons.groups, size: 14, color: AppColors.jamaat),
        ],
        if (sunnah) ...[
          const SizedBox(width: 6),
          Text('+ ${s.t('sunnah')}', style: const TextStyle(fontSize: 11, color: AppColors.gold)),
        ],
      ]),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        if (jummah)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(
                child: Text(s.t('jummah_hint'), style: theme.textTheme.bodySmall),
              ),
              ActionChip(
                key: const Key('jummah_time'),
                avatar: const Icon(Icons.edit_calendar, size: 16, color: AppColors.emeraldMid),
                label: Text(ltr(
                    '${s.t('jamaat')} ${formatMinutes(state.settings.jummahMinutes, urdu: urdu)}')),
                onPressed: () => editJummahTime(context, state),
              ),
            ]),
          ),
        if (!started && status == PrayerStatus.none)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(s.t('not_started_yet'), style: theme.textTheme.bodySmall),
          ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final o in [PrayerStatus.alone, PrayerStatus.jamaat, PrayerStatus.qaza, PrayerStatus.missed])
              ChoiceChip(
                key: Key('status_${prayerKey}_${o.name}'),
                label: Text(statusLabelOn(s, o, prayerKey, date)),
                selected: stored == o,
                selectedColor: statusColor(o).withValues(alpha: 0.2),
                onSelected: started ? (sel) => trySetPrayer(context, state, date, prayerKey, sel ? o : PrayerStatus.none) : null,
              ),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: sunnah,
          onChanged: started || sunnah ? (_) => state.toggleSunnah(date, prayerKey) : null,
          title: Text(s.t('sunnah_nafl')),
        ),
        Wrap(alignment: WrapAlignment.end, children: [
          TextButton.icon(
            key: Key('edit_time_$prayerKey'),
            onPressed: () => editPrayerTime(context, state, prayerKey),
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(s.t('edit_time')),
          ),
          TextButton(
            onPressed: () => showPrayerStatusSheet(context, state, date, prayerKey),
            child: Text(s.t('more_options')),
          ),
        ]),
      ],
    );
  }
}

class _WeekTab extends StatelessWidget {
  const _WeekTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final days = [for (var i = 6; i >= 0; i--) state.today.subtract(Duration(days: i))];
    final summary = _summary(state, days);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _SummaryCards(summary: summary, total: days.length * 5),
        SectionTitle(s.t('last_7_days')),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              Row(children: [
                const SizedBox(width: 80),
                for (final k in prayerKeys)
                  Expanded(
                    child: Text(s.t(k), textAlign: TextAlign.center, style: theme.textTheme.labelSmall, maxLines: 1),
                  ),
              ]),
              const SizedBox(height: 6),
              for (final d in days.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    SizedBox(
                      width: 80,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 12),
                        child: Text(
                          '${(urdu ? weekdaysUr : weekdaysEn)[d.weekday - 1].substring(0, urdu ? null : 3)} ${d.day}',
                          style: TextStyle(fontWeight: d == state.today ? FontWeight.w800 : FontWeight.w500),
                        ),
                      ),
                    ),
                    for (final k in prayerKeys)
                      Expanded(
                        child: Center(child: _StatusDot(status: state.day(d).prayer(k))),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        _Legend(),
      ],
    );
  }
}

class _MonthTab extends StatelessWidget {
  const _MonthTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final theme = Theme.of(context);
    final days = [for (var i = 29; i >= 0; i--) state.today.subtract(Duration(days: i))];
    final summary = _summary(state, days);
    final sunnahCount = days.fold(0, (a, d) => a + state.day(d).sunnah.where((k) => prayerKeys.contains(k)).length);
    final witrCount = days.where((d) => state.witrDone(d)).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _SummaryCards(summary: summary, total: days.length * 5),
        SectionTitle(s.t('last_30_days')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final d in days)
                  Tooltip(
                    message: '${dayKey(d)}: ${state.day(d).farzPrayed}/5',
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.08 + 0.8 * state.day(d).farzPrayed / 5),
                        borderRadius: BorderRadius.circular(8),
                        border: d == state.today ? Border.all(color: AppColors.gold, width: 2) : null,
                      ),
                      child: Text(
                        '${d.day}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: state.day(d).farzPrayed >= 3 ? Colors.white : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(s.t('heatmap_hint'), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.add_task, color: AppColors.gold),
              title: Text(s.t('sunnah_nafl')),
              trailing: Text('$sunnahCount', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.nights_stay, color: Color(0xFF5B4BB7)),
              title: Text(s.t('witr')),
              trailing: Text('$witrCount / ${days.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ],
    );
  }
}

Map<PrayerStatus, int> _summary(AppState state, List<DateTime> days) {
  final m = {for (final st in PrayerStatus.values) st: 0};
  for (final d in days) {
    final rec = state.day(d);
    for (final k in prayerKeys) {
      final st = rec.prayer(k);
      m[st] = m[st]! + 1;
    }
  }
  return m;
}

class _SummaryCards extends StatelessWidget {
  final Map<PrayerStatus, int> summary;
  final int total;
  const _SummaryCards({required this.summary, required this.total});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final prayed = summary[PrayerStatus.alone]! + summary[PrayerStatus.jamaat]! + summary[PrayerStatus.qaza]!;
    final theme = Theme.of(context);
    Widget tile(String label, int v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text('$v', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c)),
              Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
            ]),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            ProgressRing(
              value: total == 0 ? 0 : prayed / total,
              size: 64,
              child: Text('${total == 0 ? 0 : (prayed * 100 / total).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text('$prayed / $total ${s.t('farz_prayed')}',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            tile(s.t('with_jamaat'), summary[PrayerStatus.jamaat]!, AppColors.jamaat),
            const SizedBox(width: 6),
            tile(s.t('on_time'), summary[PrayerStatus.alone]!, AppColors.onTime),
            const SizedBox(width: 6),
            tile(s.t('delayed'), summary[PrayerStatus.qaza]!, AppColors.delayed),
            const SizedBox(width: 6),
            tile(s.t('missed'), summary[PrayerStatus.missed]!, AppColors.missed),
          ]),
        ]),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final PrayerStatus status;
  const _StatusDot({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = status == PrayerStatus.none ? Theme.of(context).colorScheme.outlineVariant : statusColor(status);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: status == PrayerStatus.none ? Colors.transparent : c,
        shape: BoxShape.circle,
        border: Border.all(color: c, width: 2),
      ),
      child: status == PrayerStatus.jamaat
          ? const Icon(Icons.groups, size: 12, color: Colors.white)
          : (isPrayed(status) ? const Icon(Icons.check, size: 12, color: Colors.white) : null),
    );
  }
}

class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final st in [PrayerStatus.jamaat, PrayerStatus.alone, PrayerStatus.qaza, PrayerStatus.missed, PrayerStatus.none])
          Row(mainAxisSize: MainAxisSize.min, children: [
            _StatusDot(status: st),
            const SizedBox(width: 4),
            Text(statusLabel(s, st), style: const TextStyle(fontSize: 12)),
          ]),
      ],
    );
  }
}


/// Green hero: the prayer whose time is running now (with one-tap
/// Jamaat / alone), or the next prayer and the time until it.
class _PrayerHero extends StatelessWidget {
  final DateTime now;
  const _PrayerHero({required this.now});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    String? found;
    var endsAt = now;
    for (final p in AppState.farzPrayers) {
      final item = state.itemById(p.name) ?? defaultRoutine.firstWhere((e) => e.id == p.name);
      final w = state.windowOf(item, today);
      if (!now.isBefore(w.start) && now.isBefore(w.end)) {
        found = p.name;
        endsAt = w.end;
      }
    }
    final current = found;
    final ends = endsAt;
    final next = state.nextPrayer(now);
    final recorded = current != null && state.day(today).prayer(current) != PrayerStatus.none;
    final left = (current != null ? ends : next.value).difference(now);
    final leftText = formatDuration(left.isNegative ? Duration.zero : left);
    final white70 = Colors.white.withValues(alpha: 0.85);

    Widget btn(Key key, String label, IconData icon, PrayerStatus st, bool primary) => Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: primary ? const LinearGradient(colors: [AppColors.goldLight, AppColors.gold]) : null,
              color: primary ? null : Colors.white.withValues(alpha: 0.16),
              border: primary ? null : Border.all(color: Colors.white.withValues(alpha: 0.4)),
              boxShadow: primary ? raisedShadow(const Color(0xFF6B4A00)) : null,
            ),
            child: TextButton.icon(
              key: key,
              style: TextButton.styleFrom(
                foregroundColor: primary ? AppColors.emerald : Colors.white,
                minimumSize: const Size.fromHeight(46),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: current == null ? null : () => trySetPrayer(context, state, today, current, st),
              icon: Icon(icon, size: 18),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
            ),
          ),
        );

    return Card3D(
      key: const Key('namaz_hero'),
      gradient: jewelGreen,
      tint: const Color(0xFF064E36),
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Orb(icon: prayerVisual(current ?? next.key.name).$1, colors: Jewel.gold, size: 50, radius: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(current != null ? s.t('current_prayer') : s.t('next_prayer_title'),
                  style: TextStyle(color: white70, fontWeight: FontWeight.w700, fontSize: 13)),
              Text(prayerTitle(s, current ?? next.key.name, today),
                  style: urdu
                      ? const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)
                      : displayStyle(size: 28, color: Colors.white)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(current != null ? s.t('time_left') : s.t('starts_in'), style: TextStyle(color: white70, fontSize: 12)),
            Text(ltr(leftText.length >= 5 ? leftText.substring(0, 5) : leftText),
                key: const Key('namaz_hero_left'),
                style: const TextStyle(color: AppColors.goldLight, fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
        ]),
        const SizedBox(height: 4),
        Text(
          '${formatTime(current != null ? ends : next.value, urdu: urdu)} • ${state.settings.locationName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: white70, fontSize: 12),
        ),
        if (current != null && !recorded) ...[
          const SizedBox(height: 14),
          Row(children: [
            btn(const Key('hero_jamaat'), isJummah(current, today) ? s.t('jummah_prayed') : s.t('with_jamaat'), Icons.groups,
                PrayerStatus.jamaat, true),
            const SizedBox(width: 10),
            btn(const Key('hero_alone'), isJummah(current, today) ? s.t('dhuhr_alone') : s.t('prayed_alone'), Icons.person,
                PrayerStatus.alone, false),
          ]),
        ] else if (current != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.check_circle, color: AppColors.goldLight, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(statusLabelOn(s, state.day(today).prayer(current), current, today),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ]),
        ],
      ]),
    );
  }
}

/// Optional nawafil: Ishraq, Awabeen, Tahajjud.
class _NawafilRow extends StatelessWidget {
  final DateTime date;
  const _NawafilRow({required this.date});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final urdu = state.settings.urdu;
    final s = state.s;
    const ids = [('ishraq', Icons.wb_twilight, Jewel.gold), ('awabeen', Icons.wb_twilight, Jewel.rose), ('tahajjud', Icons.bedtime, Jewel.violet)];
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < ids.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: Builder(builder: (context) {
            final (id, icon, colors) = ids[i];
            final item = state.itemById(id) ?? defaultRoutine.firstWhere((e) => e.id == id);
            final done = state.isDone(date, item);
            return Card3D(
              key: Key('nafl_$id'),
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              onTap: () => tryToggle(context, state, date, item),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Orb(icon: done ? Icons.check : icon, colors: done ? Jewel.green : colors, size: 40, radius: 14),
                const SizedBox(height: 8),
                Text(item.name(urdu).replaceAll(RegExp(r'\s*(Namaz|Nawafil)$'), ''),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text(done ? s.t('completed') : s.t('optional'),
                    style: TextStyle(fontSize: 11, color: done ? AppColors.onTime : Theme.of(context).colorScheme.outline)),
              ]),
            );
          })),
        ],
      ]),
    );
  }
}

class _QiblaCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Card3D(
      key: const Key('namaz_qibla'),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QiblaScreen())),
      child: Row(children: [
        const Orb(icon: Icons.explore, colors: Jewel.green, size: 46, radius: 16),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('qibla'), style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(s.t('qibla_direction'), style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.outline),
      ]),
    );
  }
}
