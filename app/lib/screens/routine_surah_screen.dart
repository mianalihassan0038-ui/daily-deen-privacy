import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/routine.dart';
import '../services/quran_repo.dart';
import '../widgets/common.dart';
import 'navigation.dart';
import 'quran_reader_screen.dart' show mushafText, arabicNumber;

/// What a daily-routine Quran item reads: a whole surah, or a few ayat.
class RoutineSurahTarget {
  final int surah, from;
  final int? to; // null = to the end of the surah
  const RoutineSurahTarget(this.surah, this.from, [this.to]);
}

/// Daily-routine surahs and ayat, fully separate from Quran reading.
const Map<String, RoutineSurahTarget> routineSurahTargets = {
  'yaseen': RoutineSurahTarget(36, 1),
  'muzammil': RoutineSurahTarget(73, 1),
  'waqiah': RoutineSurahTarget(56, 1),
  'mulk': RoutineSurahTarget(67, 1),
  'kahf': RoutineSurahTarget(18, 1),
  'kursi_morning': RoutineSurahTarget(2, 255, 255),
  'kursi_night': RoutineSurahTarget(2, 255, 255),
  'baqarah_last2': RoutineSurahTarget(2, 285, 286),
};

void openRoutineSurah(BuildContext context, RoutineItem item, DateTime date) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoutineSurahScreen(item: item, date: date)));
}

/// Shows only this surah (or these ayat) with its own title, and a
/// "Mark as complete" button at the end. It never opens the Quran reader and
/// never touches the tilawat bookmark or Quran page count.
class RoutineSurahScreen extends StatefulWidget {
  final RoutineItem item;
  final DateTime date;
  const RoutineSurahScreen({super.key, required this.item, required this.date});

  @override
  State<RoutineSurahScreen> createState() => _RoutineSurahScreenState();
}

class _RoutineSurahScreenState extends State<RoutineSurahScreen> {
  late final RoutineSurahTarget target = routineSurahTargets[widget.item.id]!;
  late Future<List<Ayah>> _future = _load();
  bool _translation = false;

  Future<List<Ayah>> _load() async {
    final repo = QuranRepository.instance;
    await repo.ensureLoaded();
    final all = await repo.ayahs(target.surah);
    final to = target.to ?? all.length;
    return all.where((a) => a.number >= target.from && a.number <= to).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final st = state.settings;
    final urdu = st.urdu;
    final done = state.isDone(widget.date, widget.item);
    final wholeSurah = target.from == 1 && target.to == null;

    return HeaderScaffold(
      title: widget.item.name(urdu),
      body: FutureBuilder<List<Ayah>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return RetryState(text: s.t('quran_load_error'), onRetry: () => setState(() => _future = _load()));
          }
          final ayahs = snap.data;
          if (ayahs == null) return const Center(child: CircularProgressIndicator());
          final info = QuranRepository.instance.surah(target.surah);
          return ListView(
            key: const Key('routine_surah_list'),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: [
              // Title card: what this reading is.
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(color: const Color(0xFF0B5A45), borderRadius: BorderRadius.circular(20)),
                child: Column(children: [
                  Text(widget.item.name(urdu),
                      key: const Key('routine_surah_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: urdu ? 2.0 : 1.3,
                          fontFamily: urdu ? urduFont : null)),
                  Text(
                    ltr(wholeSurah
                        ? '${info.arabicName} · ${info.ayahs}'
                        : '${info.arabicName} ${target.surah}:${target.from}${target.to != target.from ? '–${target.to}' : ''}'),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13, fontFamilyFallback: const [arabicFont]),
                  ),
                  if (wholeSurah && target.surah != 9) ...[
                    const SizedBox(height: 8),
                    Text(
                      st.indoPakScript ? 'بِسۡمِ اللّٰهِ الرَّحۡمٰنِ الرَّحِيۡمِ' : 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                      style: quranStyle(context, indoPak: st.indoPakScript, size: 22, color: Colors.white),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: const Key('routine_surah_translation'),
                  onPressed: () => setState(() => _translation = !_translation),
                  icon: Icon(_translation ? Icons.visibility_off : Icons.translate, size: 18),
                  label: Text(_translation ? s.t('hide_translation') : s.t('show_translation')),
                ),
              ),
              Card(
                margin: EdgeInsets.zero,
                color: readerCard(context),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: _translation
                      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final a in ayahs) ...[
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(text: mushafText(a.text(st.indoPakScript))),
                                const TextSpan(text: ' '),
                                WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Marker(a.number)),
                              ]),
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              style: quranStyle(context, indoPak: st.indoPakScript, size: st.arabicSize),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 14),
                              child: urdu || !st.showEnglish
                                  ? Text(urduText(a.ur),
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.right,
                                      style: quranUrduStyle(context))
                                  : Text(a.en, style: Theme.of(context).textTheme.bodyLarge),
                            ),
                          ],
                        ])
                      // Continuous mushaf text.
                      : Text.rich(
                          TextSpan(children: [
                            for (final a in ayahs) ...[
                              TextSpan(text: mushafText(a.text(st.indoPakScript))),
                              const TextSpan(text: ' '),
                              WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Marker(a.number)),
                              const TextSpan(text: ' '),
                            ],
                          ]),
                          key: const Key('routine_surah_text'),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.justify,
                          style: quranStyle(context, indoPak: st.indoPakScript, size: st.arabicSize),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              // End of the reading: mark it complete.
              if (done)
                FilledButton.icon(
                  key: const Key('routine_surah_done'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.onTime, minimumSize: const Size.fromHeight(54)),
                  onPressed: null,
                  icon: const Icon(Icons.check_circle),
                  label: Text(s.t('completed')),
                )
              else
                FilledButton.icon(
                  key: const Key('routine_surah_done'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  onPressed: () {
                    tryToggle(context, state, widget.date, widget.item);
                    if (state.isDone(widget.date, widget.item)) Navigator.of(context).maybePop();
                  },
                  icon: const Icon(Icons.done_all),
                  label: Text(s.t('mark_as_complete')),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  final int number;
  const _Marker(this.number);

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: 30,
      height: 30,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ink.withValues(alpha: 0.75), width: 1.1)),
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(3.5),
          child: Text(arabicNumber(number),
              style: TextStyle(fontFamily: arabicFont, fontSize: 13, color: ink, fontWeight: FontWeight.w600, height: 1.1)),
        ),
      ),
    );
  }
}
