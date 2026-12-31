import 'package:flutter/material.dart';

import 'azkar_schedule_screen.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/azkar.dart';
import '../data/azkar_fazilat.dart';
import 'prophet_duas.dart';
import '../data/routine.dart';
import '../services/schedule.dart';
import '../widgets/common.dart';
import '../widgets/pickers.dart';
import 'shell.dart';

/// 0 = Azkar, 1 = Tasbeeh (inside the Azkar tab).
final ValueNotifier<int> azkarSubTab = ValueNotifier<int>(0);

/// Dhikr key to pre-select when the Tasbeeh opens.
final ValueNotifier<String?> tasbeehSelect = ValueNotifier<String?>(null);

class TasbeehLauncher {
  static void open(BuildContext context, String dhikrKey) {
    tasbeehSelect.value = dhikrKey;
    azkarSubTab.value = 1;
    ShellScope.go(context, Tabs.azkar);
  }
}

(IconData, Color) azkarVisual(AzkarType t) => switch (t) {
      AzkarType.morning => (Icons.wb_sunny, const Color(0xFFE09A2D)),
      AzkarType.evening => (Icons.nights_stay, const Color(0xFF5B4BB7)),
      AzkarType.sleep => (Icons.bedtime, const Color(0xFF2E5E8C)),
      AzkarType.afterSalah => (Icons.mosque, AppColors.emeraldMid),
      AzkarType.wakeUp => (Icons.alarm, const Color(0xFFD45A3A)),
      AzkarType.daily => (Icons.today, const Color(0xFF0B6E4F)),
      AzkarType.protection => (Icons.shield, const Color(0xFF3E7BC4)),
      AzkarType.travel => (Icons.flight_takeoff, const Color(0xFF7A5BC4)),
      AzkarType.salah => (Icons.self_improvement, const Color(0xFF0E7C86)),
      AzkarType.kalimas => (Icons.auto_stories, AppColors.gold),
      AzkarType.anbiya => (Icons.auto_awesome, const Color(0xFFB0478A)),
    };

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    azkarSubTab.addListener(_changed);
  }

  @override
  void dispose() {
    azkarSubTab.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Column(
      children: [
        ScreenHeader(
          title: s.t('azkar_tasbeeh'),
          actions: [
            IconButton(
              key: const Key('azkar_schedule'),
              tooltip: s.t('azkar_schedule'),
              icon: const Icon(Icons.schedule, color: Colors.white),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AzkarScheduleScreen())),
            ),
          ],
          bottom: HeaderTabs(
            labels: [s.t('azkar'), s.t('tasbeeh')],
            index: azkarSubTab.value,
            onChanged: (i) => azkarSubTab.value = i,
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: azkarSubTab.value,
            children: const [AzkarCategoriesList(), TasbeehPanel()],
          ),
        ),
      ],
    );
  }
}

/// List of Azkar / Dua categories plus favourites.
class AzkarCategoriesList extends StatelessWidget {
  const AzkarCategoriesList({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    final favs = [
      for (final list in azkar.values)
        for (final z in list)
          if (state.settings.favAzkar.contains(z.id)) z,
    ];
    final seen = <String>{};
    final uniqueFavs = favs.where((z) => seen.add(z.id)).toList();

    return ListView(
      key: const Key('azkar_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const _ReadNowCard(),
        SectionTitle(s.t('categories')),
        LayoutBuilder(builder: (context, box) {
          final w = (box.maxWidth - 12) / 2;
          return Wrap(spacing: 12, runSpacing: 12, children: [
            for (final t in AzkarType.values)
              SizedBox(
                width: w,
                child: Builder(builder: (context) {
                  final (icon, color) = azkarVisual(t);
                  final core = coreAzkarIndices(t).length;
                  final doneCount = coreAzkarDone(t, (k) => state.azkarCount(today, k));
                  final routineId = azkarRoutineId[t];
                  final setDone = routineId != null && state.day(today).done.contains(routineId);
                  final orb = [Color.lerp(color, Colors.white, 0.25)!, Color.lerp(color, Colors.black, 0.35)!];
                  final dark = Theme.of(context).brightness == Brightness.dark;
                  return Card3D(
                    key: Key('azkar_cat_${t.name}'),
                    radius: 22,
                    padding: const EdgeInsets.all(14),
                    gradient: dark
                        ? null
                        : LinearGradient(
                            colors: [Colors.white, Color.lerp(Colors.white, color, 0.13)!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AzkarDetailScreen(type: t))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(children: [
                        Orb(icon: icon, colors: orb, size: 42, radius: 14),
                        const Spacer(),
                        if (setDone) const Icon(Icons.check_circle, color: AppColors.onTime, size: 22),
                      ]),
                      const SizedBox(height: 10),
                      Text(azkarTypeNames[t]![urdu ? 1 : 0],
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(t == AzkarType.anbiya ? '${ltr('$core')} ${urdu ? 'دعائیں' : 'duas'}' : ltr('$doneCount / $core'),
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: tone(context, orb.last, 0.55))),
                    ]),
                  );
                }),
              ),
          ]);
        }),
        if (uniqueFavs.isNotEmpty) ...[
          SectionTitle(s.t('favourites')),
          Card(
            child: Column(children: [
              for (final z in uniqueFavs)
                ListTile(
                  leading: const Icon(Icons.star, color: AppColors.gold),
                  title: Text(
                    (state.settings.urduAzkarNames ? z.titleUr : z.titleEn).isNotEmpty
                        ? (state.settings.urduAzkarNames ? z.titleUr : z.titleEn)
                        : z.translit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(z.reference),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ZikrDetailScreen(zikr: z))),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Text(s.t('azkar_sources'), style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

/// Violet "Read now" card: the morning or evening set that is due now.
class _ReadNowCard extends StatelessWidget {
  const _ReadNowCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    final morning = state.activityState(state.itemById('evening_azkar') ?? defaultRoutine.firstWhere((e) => e.id == 'evening_azkar'), today) ==
        ActivityState.upcoming;
    final type = morning ? AzkarType.morning : AzkarType.evening;
    final core = coreAzkarIndices(type).length;
    final done = coreAzkarDone(type, (k) => state.azkarCount(today, k));
    final ratio = core == 0 ? 0.0 : (done / core).clamp(0.0, 1.0).toDouble();
    return Card3D(
      key: const Key('azkar_read_now'),
      gradient: const LinearGradient(
        colors: [Color(0xFF8B74D6), Color(0xFF5B47A8), Color(0xFF3B2C78)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      tint: const Color(0xFF3B2C78),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AzkarDetailScreen(type: type))),
      child: Row(children: [
        ProgressRing(
          value: ratio,
          size: 70,
          stroke: 7,
          color: AppColors.goldLight,
          trackColor: Colors.white24,
          child: Icon(morning ? Icons.wb_sunny : Icons.nights_stay, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('read_now'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, fontWeight: FontWeight.w700)),
            Text(azkarTypeNames[type]![urdu ? 1 : 0],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
            Text(ltr('$done / $core'), style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
          ]),
        ),
        const Icon(Icons.play_circle_fill, color: AppColors.goldLight, size: 36),
      ]),
    );
  }
}

/// Sets usually read right after namaz: offer a one-tap "complete all".
const quickCompleteAzkar = {AzkarType.afterSalah, AzkarType.salah};

/// Screen that lists all azkar of a category with counters.
class AzkarDetailScreen extends StatelessWidget {
  final AzkarType type;
  const AzkarDetailScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    if (type == AzkarType.anbiya) return const ProphetDuasScreen();
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final today = state.today;
    final list = azkar[type]!;
    final routineId = azkarRoutineId[type];
    final setDone = routineId != null && state.day(today).done.contains(routineId);
    final core = coreAzkarIndices(type);
    final extras = [for (var i = 0; i < list.length; i++) if (list[i].extra) i];
    final doneCount = coreAzkarDone(type, (k) => state.azkarCount(today, k));

    return HeaderScaffold(
      title: azkarTypeNames[type]![urdu ? 1 : 0],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                ProgressRing(
                  value: core.isEmpty ? 0 : doneCount / core.length,
                  size: 54,
                  stroke: 6,
                  child: Text('$doneCount/${core.length}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(s.t('azkar_hint'), style: Theme.of(context).textTheme.bodySmall)),
              ]),
            ),
          ),
          if (quickCompleteAzkar.contains(type)) ...[
            const SizedBox(height: 4),
            Builder(builder: (context) {
              final allDone = [for (var i = 0; i < list.length; i++) i]
                  .every((i) => state.azkarCount(today, '${type.name}_$i') >= list[i].count);
              return FilledButton.icon(
                key: const Key('azkar_complete_all'),
                onPressed: allDone ? null : () => _completeAll(context, state),
                icon: Icon(allDone ? Icons.check_circle : Icons.done_all),
                label: Text(allDone ? s.t('all_azkar_done') : s.t('complete_all_azkar')),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              );
            }),
          ],
          const SizedBox(height: 8),
          _FlowingAzkar(type: type, core: core, onCompleted: () => _checkAll(state)),
          if (extras.isNotEmpty) ...[
            Padding(
              key: const Key('extra_azkar_header'),
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Text(s.t('extra_azkar'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text(s.t('extra_azkar_hint'), style: Theme.of(context).textTheme.bodySmall),
            ),
            for (final i in extras) ...[
              ZikrCard(zikr: list[i], countKey: '${type.name}_$i'),
              const SizedBox(height: 10),
            ],
          ],
          if (routineId != null)
            FilledButton.icon(
              key: const Key('azkar_mark_complete'),
              onPressed: () => state.setDone(today, routineId, !setDone),
              icon: Icon(setDone ? Icons.check_circle : Icons.check),
              label: Text(setDone ? s.t('completed') : s.t('mark_complete')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
        ],
      ),
    );
  }

  /// "Already read after namaz": fills every counter of this set in one tap,
  /// with an Undo that restores the previous counts.
  void _completeAll(BuildContext context, AppState state) {
    final list = azkar[type]!;
    final today = state.today;
    final before = {for (var i = 0; i < list.length; i++) '${type.name}_$i': state.azkarCount(today, '${type.name}_$i')};
    state.setAzkarCounts(today, {for (var i = 0; i < list.length; i++) '${type.name}_$i': list[i].count});
    _checkAll(state);
    final s = state.s;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.emerald,
        content: Text(s.t('all_azkar_done')),
        action: SnackBarAction(
          key: const Key('undo_action'),
          label: s.t('undo'),
          textColor: AppColors.gold,
          onPressed: () => state.setAzkarCounts(today, before),
        ),
      ));
  }

  void _checkAll(AppState state) {
    final list = azkar[type]!;
    final routineId = azkarRoutineId[type];
    if (routineId == null) return;
    final today = state.today;
    for (final i in coreAzkarIndices(type)) {
      if (state.azkarCount(today, '${type.name}_$i') < list[i].count) return;
    }
    state.setDone(today, routineId, true);
  }
}

/// Core azkar that "flow": the next pending zikr is always on top, glowing,
/// and each one that is finished glides down into the "Completed" group, so
/// nothing that is still left has to be searched for.
class _FlowingAzkar extends StatefulWidget {
  final AzkarType type;
  final List<int> core;
  final VoidCallback onCompleted;
  const _FlowingAzkar({required this.type, required this.core, required this.onCompleted});

  @override
  State<_FlowingAzkar> createState() => _FlowingAzkarState();
}

class _FlowingAzkarState extends State<_FlowingAzkar> with TickerProviderStateMixin {
  static const _hold = Duration(milliseconds: 550); // let the tick show first
  static const _glide = Duration(milliseconds: 420);

  /// Finished azkar in the order they were finished (bottom group).
  final List<int> _finished = [];

  /// Just finished: still shown in place while they fold away.
  final Set<int> _leaving = {};
  final Set<int> _holding = {};
  bool _init = false;

  String _key(int i) => '${widget.type.name}_$i';

  bool _isDone(AppState state, int i) =>
      state.azkarCount(state.today, _key(i)) >= azkar[widget.type]![i].count;

  void _sync(AppState state) {
    // Finished elsewhere ("complete all", undo, a new day): follow quietly.
    _finished.removeWhere((i) => !_isDone(state, i));
    for (final i in widget.core) {
      if (_isDone(state, i) && !_finished.contains(i) && !_holding.contains(i) && !_leaving.contains(i)) {
        _finished.add(i);
      }
    }
    if (!_init) {
      _init = true;
      _finished.sort(); // first open: keep the book order
    }
  }

  final List<AnimationController> _runs = [];

  /// Driven by an animation (not timers) so it always finishes cleanly.
  void _done(int i) {
    widget.onCompleted();
    final total = _hold + _glide;
    final c = AnimationController(vsync: this, duration: total);
    _runs.add(c);
    setState(() => _holding.add(i));
    final split = _hold.inMilliseconds / total.inMilliseconds;
    c.addListener(() {
      if (c.value >= split && _holding.contains(i) && mounted) {
        setState(() {
          _holding.remove(i);
          _leaving.add(i);
        });
      }
    });
    c.addStatusListener((st) {
      if (st != AnimationStatus.completed) return;
      if (mounted) {
        setState(() {
          _holding.remove(i);
          _leaving.remove(i);
          if (!_finished.contains(i)) _finished.add(i);
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_runs.remove(c)) c.dispose();
      });
    });
    c.forward();
  }

  @override
  void dispose() {
    for (final c in _runs) {
      c.dispose();
    }
    _runs.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final list = azkar[widget.type]!;
    _sync(state);
    final pending = [for (final i in widget.core) if (!_finished.contains(i)) i];
    final next = pending.where((i) => !_holding.contains(i) && !_leaving.contains(i)).firstOrNull;
    final theme = Theme.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final i in pending)
        _Fold(
          key: ValueKey('fold_$i'),
          open: !_leaving.contains(i),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _NextGlow(
              active: i == next,
              label: s.t('read_now'),
              child: ZikrCard(zikr: list[i], countKey: _key(i), onCompleted: () => _done(i)),
            ),
          ),
        ),
      if (pending.isEmpty)
        TweenAnimationBuilder<double>(
          key: const Key('azkar_all_flowed'),
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Card(
            color: AppColors.emerald.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.celebration, color: AppColors.gold),
                const SizedBox(width: 10),
                Flexible(child: Text(s.t('all_azkar_done'), style: const TextStyle(fontWeight: FontWeight.w800))),
              ]),
            ),
          ),
        ),
      if (_finished.isNotEmpty) ...[
        Padding(
          key: const Key('azkar_done_header'),
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Row(children: [
            const Icon(Icons.check_circle, color: AppColors.onTime, size: 20),
            const SizedBox(width: 8),
            Text('${s.t('completed')} (${_finished.length})',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ]),
        ),
        for (final i in _finished.reversed) // newest first, just below the header
          TweenAnimationBuilder<double>(
            key: ValueKey('landed_$i'),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            builder: (context, v, child) => Opacity(
              opacity: v.clamp(0, 1).toDouble(),
              child: Transform.translate(offset: Offset(0, (1 - v) * -24), child: child),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Opacity(opacity: 0.85, child: ZikrCard(zikr: list[i], countKey: _key(i))),
            ),
          ),
      ],
    ]);
  }
}

/// Folds its child away (height, fade and a little slide) when [open] turns false.
class _Fold extends StatelessWidget {
  final bool open;
  final Widget child;
  const _Fold({super.key, required this.open, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSlide(
        offset: open ? Offset.zero : const Offset(0.25, 0),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeIn,
        child: AnimatedOpacity(
          opacity: open ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: open ? child : const SizedBox(width: double.infinity),
        ),
      ),
    );
  }
}

/// Lifts the zikr to read next: a soft golden glow, a small rise and a chip.
class _NextGlow extends StatelessWidget {
  final bool active;
  final String label;
  final Widget child;
  const _NextGlow({required this.active, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: active ? 1.0 : 0.98,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: active ? AppColors.gold : Colors.transparent, width: 2),
          boxShadow: [
            if (active) BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          child,
          if (active)
            PositionedDirectional(
              top: -10,
              end: 14,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                builder: (context, v, c) => Transform.scale(scale: v, child: c),
                child: Container(
                  key: const Key('azkar_next_chip'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.gold, Color(0xFFE9C46A)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(label,
                      style: const TextStyle(color: Color(0xFF1B3A2F), fontWeight: FontWeight.w800, fontSize: 11)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// One zikr with Arabic, transliteration, translations, counter and reference.
class ZikrCard extends StatelessWidget {
  final Zikr zikr;
  final String countKey;
  final VoidCallback? onCompleted;
  const ZikrCard({super.key, required this.zikr, required this.countKey, this.onCompleted});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final today = state.today;
    final count = state.azkarCount(today, countKey);
    final done = count >= zikr.count;
    final fav = state.settings.favAzkar.contains(zikr.id);
    // Morning / evening azkar are shown in Urdu only (title, translation,
    // virtue), whatever the app language.
    // In Pakistan (or in Urdu) azkar names are in Urdu, and morning /
    // evening azkar are fully in Urdu, whatever the app language; elsewhere
    // the English app keeps English.
    final urduNames = state.settings.urduAzkarNames;
    final urduOnly = urduNames && (countKey.startsWith('morning_') || countKey.startsWith('evening_'));
    final urduTitle = urdu || urduNames;
    final title = urduTitle ? zikr.titleUr : zikr.titleEn;
    final fazilat = urduOnly ? azkarFazilat[zikr.id] : null;
    final times = urdu || urduOnly ? '${ltr('${zikr.count}')} مرتبہ' : '${zikr.count}×';

    return Card(
      key: Key('zikr_$countKey'),
      color: done ? AppColors.emerald.withValues(alpha: 0.06) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: done
            ? null
            : () {
                if (state.settings.tasbeehVibrate) HapticFeedback.selectionClick();
                state.setAzkarCount(today, countKey, count + 1);
                if (count + 1 >= zikr.count) {
                  if (state.settings.tasbeehVibrate) HapticFeedback.mediumImpact();
                  onCompleted?.call();
                }
              },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(textDirection: urduOnly ? TextDirection.rtl : null, children: [
                // How many times, at the top.
                Container(
                  key: Key('zikr_times_$countKey'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: zikr.count > 1 ? AppColors.gold.withValues(alpha: 0.18) : AppColors.emerald.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(times,
                      textDirection: urdu || urduOnly ? TextDirection.rtl : TextDirection.ltr,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          height: urdu || urduOnly ? 1.9 : 1.3,
                          fontFamily: urdu || urduOnly ? urduFont : null,
                          fontFamilyFallback: const [arabicFont],
                          color: zikr.count > 1 ? const Color(0xFF8A6A1E) : AppColors.emeraldMid)),
                ),
                const SizedBox(width: 8),
                if (title.isNotEmpty)
                  Expanded(
                      child: Text(urduTitle ? urduText(title) : title,
                          textDirection: urduTitle ? TextDirection.rtl : null,
                          style: urduTitle
                              ? urduStyle(context, size: 15, weight: FontWeight.w700, color: tone(context, AppColors.emerald, 0.6))
                              : const TextStyle(fontWeight: FontWeight.w700)))
                else
                  const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: s.t('favourite'),
                  icon: Icon(fav ? Icons.star : Icons.star_border, color: AppColors.gold),
                  onPressed: () => state.toggleFavAzkar(zikr.id),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: s.t('reset'),
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: count == 0 ? null : () => state.setAzkarCount(today, countKey, 0),
                ),
              ]),
              Text(zikr.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: arabicStyle(context, size: 24)),
              const SizedBox(height: 8),
              Text(zikr.translit,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: tone(context, AppColors.emeraldMid, 0.45))),
              const SizedBox(height: 8),
              Text(urduText(zikr.ur),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: urduStyle(context, size: 16)),
              if (!urduOnly) ...[
                const SizedBox(height: 6),
                Text(zikr.en, textDirection: TextDirection.ltr, style: theme.textTheme.bodyMedium?.copyWith(fontFamilyFallback: const [arabicFont])),
              ],
              if (fazilat != null) ...[
                const SizedBox(height: 8),
                Container(
                  key: Key('zikr_fazilat_$countKey'),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.12),
                    border: Border(right: BorderSide(color: AppColors.gold.withValues(alpha: 0.8), width: 3)),
                  ),
                  child: Text('فضیلت: ${urduText(fazilat)}',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: urduStyle(context, size: 13.5)),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(zikr.reference,
                        style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic, color: AppColors.gold)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: done ? AppColors.onTime : theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      done ? ltr('✓ ${zikr.count}×') : ltr('$count / ${zikr.count}'),
                      style: TextStyle(color: done ? Colors.white : theme.colorScheme.primary, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              if (!done)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.t('tap_card_to_count'), style: theme.textTheme.labelSmall, textAlign: TextAlign.center),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Single dua page (used for "Dua of the day" and favourites).
class ZikrDetailScreen extends StatelessWidget {
  final Zikr zikr;
  const ZikrDetailScreen({super.key, required this.zikr});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return HeaderScaffold(
      title: s.t('dua'),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (zikr.surah > 0) ProphetDuaCard(zikr: zikr) else ZikrCard(zikr: zikr, countKey: 'single_${zikr.id}'),
        ],
      ),
    );
  }
}

/// Digital Tasbeeh counter.
class TasbeehPanel extends StatefulWidget {
  const TasbeehPanel({super.key});

  @override
  State<TasbeehPanel> createState() => _TasbeehPanelState();
}

class _TasbeehPanelState extends State<TasbeehPanel> {
  String _key = tasbeehList.first.key;
  bool _awake = false;

  @override
  void initState() {
    super.initState();
    tasbeehSelect.addListener(_onSelect);
    shellTab.addListener(_syncWakelock);
    azkarSubTab.addListener(_syncWakelock);
    _onSelect();
  }

  @override
  void dispose() {
    tasbeehSelect.removeListener(_onSelect);
    shellTab.removeListener(_syncWakelock);
    azkarSubTab.removeListener(_syncWakelock);
    _setWakelock(false);
    super.dispose();
  }

  void _onSelect() {
    final k = tasbeehSelect.value;
    if (k != null && mounted) {
      setState(() => _key = k);
      tasbeehSelect.value = null;
    }
  }

  void _syncWakelock() {
    if (!mounted) return;
    final visible = shellTab.value == Tabs.azkar && azkarSubTab.value == 1;
    _setWakelock(visible && AppScope.of(context).settings.tasbeehKeepAwake);
  }

  void _setWakelock(bool on) {
    if (on == _awake) return;
    _awake = on;
    WakelockPlus.toggle(enable: on).catchError((_) {});
  }

  ({String key, String arabic, String name, int defTarget, bool custom}) _current(AppState state) {
    final base = dhikrBase(_key);
    for (final d in tasbeehList) {
      if (d.key == base) return (key: _key, arabic: d.arabic, name: state.settings.urdu ? d.ur : d.en, defTarget: d.target, custom: false);
    }
    for (final c in state.settings.customDhikr) {
      if (c.key == base) return (key: _key, arabic: c.text, name: c.text, defTarget: c.target, custom: true);
    }
    final d = tasbeehList.first;
    return (key: d.key, arabic: d.arabic, name: state.settings.urdu ? d.ur : d.en, defTarget: d.target, custom: false);
  }

  void _tap(AppState state, String key, int delta, int target) {
    final today = state.today;
    final before = state.day(today).dhikr[key] ?? 0;
    if (delta < 0 && before == 0) return;
    state.incrementDhikr(today, key, by: delta);
    if (delta > 0) {
      if (state.settings.tasbeehVibrate) {
        (before + 1) % target == 0 ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
      }
      if (state.settings.tasbeehSound) SystemSound.play(SystemSoundType.click);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final today = state.today;
    final d = _current(state);
    final target = state.dhikrTarget(d.key, d.defTarget);
    final count = state.day(today).dhikr[d.key] ?? 0;
    final inRound = count % target;
    final rounds = count ~/ target;
    final todayTotal = state.day(today).totalDhikr;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncWakelock());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          elevation: 2,
          shadowColor: Colors.black12,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(children: [
              Text(d.arabic,
                  key: const Key('tasbeeh_arabic'),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  // Long texts such as Durood-e-Ibrahimi get a reading size.
                  style: arabicStyle(context, size: d.arabic.length > 60 ? 21 : 30, weight: FontWeight.w700)),
              Text(
                [if (!d.custom) d.name, if (dhikrSession(d.key) == '@m') s.t('az_m'), if (dhikrSession(d.key) == '@e') s.t('az_e')].join(' • '),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    key: const Key('tasbeeh_minus'),
                    iconSize: 28,
                    onPressed: count > 0 ? () => _tap(state, d.key, -1, target) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    key: const Key('tasbeeh_tap'),
                    onTap: () => _tap(state, d.key, 1, target),
                    child: ProgressRing(
                      value: inRound / target,
                      size: 150,
                      stroke: 9,
                      color: AppColors.gold,
                      child: Container(
                        width: 124,
                        height: 124,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(colors: [AppColors.emeraldLight, AppColors.emerald]),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 6))],
                        ),
                        padding: const EdgeInsets.all(14),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('$inRound',
                              key: const Key('tasbeeh_count'),
                              style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800)),
                          Text(s.t('tap_to_count'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ]),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filled(
                    key: const Key('tasbeeh_plus'),
                    iconSize: 28,
                    onPressed: () => _tap(state, d.key, 1, target),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Rosary line: one bead per count (up to 33; larger targets fill proportionally).
              RosaryLine(
                total: target <= 33 ? target : 33,
                filled: target <= 33 ? inRound : (inRound * 33 / target).floor(),
              ),
              const SizedBox(height: 10),
              Text('${s.t('target')}: $target  •  ${s.t('rounds')}: $rounds  •  ${s.t('today_total')}: $count',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('tasbeeh_reset'),
                onPressed: count == 0
                    ? null
                    : () async {
                        if (await confirm(context, state, s.t('reset_counter'), message: s.t('reset_counter_msg'))) {
                          final prev = state.resetDhikr(today, d.key);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(
                                content: Text(s.t('counter_reset')),
                                action: SnackBarAction(label: s.t('undo'), onPressed: () => state.restoreDhikr(today, d.key, prev)),
                              ));
                          }
                        }
                      },
                icon: const Icon(Icons.refresh),
                label: Text(s.t('reset')),
              ),
            ]),
          ),
        ),
        SectionTitle(s.t('target')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in [33, 100, 500, 1000])
            ChoiceChip(
              key: Key('target_$n'),
              label: Text('$n'),
              selected: target == n,
              onSelected: (_) => state.setDhikrTarget(d.key, n),
            ),
          ActionChip(
            avatar: const Icon(Icons.edit, size: 16),
            label: Text(s.t('custom')),
            onPressed: () async {
              final n = await askNumber(context, state, s.t('custom_target'), initial: target);
              if (n != null) state.setDhikrTarget(d.key, n);
            },
          ),
        ]),
        SectionTitle(s.t('session')),
        SegmentedButton<String>(
          key: const Key('tasbeeh_session'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: '', label: Text(s.t('anytime'))),
            ButtonSegment(value: '@m', label: Text(s.t('az_m'))),
            ButtonSegment(value: '@e', label: Text(s.t('az_e'))),
          ],
          selected: {dhikrSession(_key)},
          onSelectionChanged: (v) => setState(() => _key = dhikrBase(_key) + v.first),
        ),
        SectionTitle(s.t('my_tasbeeh'), actionLabel: s.t('add'), onAction: () => _addCustom(context, state)),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in tasbeehList)
            ChoiceChip(
              label: Text(urdu ? urduText(t.ur) : t.en),
              selected: dhikrBase(_key) == t.key,
              onSelected: (_) => setState(() => _key = t.key + dhikrSession(_key)),
            ),
          for (final c in state.settings.customDhikr)
            InputChip(
              label: Text(c.text, overflow: TextOverflow.ellipsis),
              selected: dhikrBase(_key) == c.key,
              onSelected: (_) => setState(() => _key = c.key + dhikrSession(_key)),
              onDeleted: () async {
                if (await confirm(context, state, '${s.t('delete')}: ${c.text}?')) {
                  if (dhikrBase(_key) == c.key) setState(() => _key = tasbeehList.first.key);
                  state.deleteCustomDhikr(c.key);
                }
              },
            ),
        ]),
        SectionTitle(s.t('settings')),
        Card(
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.vibration),
              title: Text(s.t('vibration')),
              value: state.settings.tasbeehVibrate,
              onChanged: (v) {
                state.settings.tasbeehVibrate = v;
                state.saveSettings();
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: Text(s.t('sound')),
              value: state.settings.tasbeehSound,
              onChanged: (v) {
                state.settings.tasbeehSound = v;
                state.saveSettings();
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.screen_lock_portrait_outlined),
              title: Text(s.t('keep_screen_on')),
              value: state.settings.tasbeehKeepAwake,
              onChanged: (v) {
                state.settings.tasbeehKeepAwake = v;
                state.saveSettings();
                _syncWakelock();
              },
            ),
          ]),
        ),
        SectionTitle(s.t('dhikr_history')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.t('today_total')}: $todayTotal', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (var i = 1; i <= 7; i++)
                Builder(builder: (context) {
                  final day = today.subtract(Duration(days: i));
                  final total = state.day(day).totalDhikr;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Expanded(child: Text('${day.day}/${day.month}/${day.year}')),
                      Text('$total', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  );
                }),
            ]),
          ),
        ),
      ],
    );
  }

  Future<void> _addCustom(BuildContext context, AppState state) async {
    final s = state.s;
    final text = TextEditingController();
    final target = TextEditingController(text: '33');
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.t('add_tasbeeh')),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: text,
              autofocus: true,
              maxLength: 80,
              decoration: InputDecoration(labelText: s.t('dhikr_text')),
              validator: (v) => (v ?? '').trim().isEmpty ? s.t('required') : null,
            ),
            TextFormField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('target')),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return n == null || n < 1 || n > 100000 ? s.t('enter_number') : null;
              },
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(c, true);
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (ok == true) {
      state.addCustomDhikr(text.text.trim(), int.parse(target.text.trim()));
      setState(() => _key = state.settings.customDhikr.last.key);
    }
  }
}
