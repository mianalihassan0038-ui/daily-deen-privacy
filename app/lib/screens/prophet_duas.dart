import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../data/azkar.dart';
import '../data/azkar_fazilat.dart';
import '../services/quran_repo.dart';
import '../widgets/common.dart';

/// Icon and gem colours for each dua of the prophets.
(IconData, List<Color>) anbiyaVisual(String id) => switch (id) {
      'anbiya_adam' => (Icons.water_drop_outlined, Jewel.sky),
      'anbiya_yunus' => (Icons.waves, Jewel.blue),
      'anbiya_musa_rizq' => (Icons.volunteer_activism, Jewel.green),
      'anbiya_musa_asani' => (Icons.lightbulb_outline, Jewel.gold),
      'anbiya_ayyub' => (Icons.healing, Jewel.rose),
      'anbiya_zakariya' => (Icons.child_care, Jewel.orange),
      'anbiya_yusuf' => (Icons.wb_twilight, Jewel.violet),
      'anbiya_ibrahim' => (Icons.mosque, Jewel.green),
      'anbiya_nuh' => (Icons.family_restroom, Jewel.blue),
      _ => (Icons.favorite_border, Jewel.gold),
    };

/// The ten Quranic duas of the prophets, one card each.
class ProphetDuasScreen extends StatelessWidget {
  const ProphetDuasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final urdu = state.settings.urdu;
    final list = azkar[AzkarType.anbiya]!;
    return HeaderScaffold(
      title: azkarTypeNames[AzkarType.anbiya]![urdu ? 1 : 0],
      body: ListView(
        key: const Key('anbiya_list'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Card3D(
            key: const Key('anbiya_note'),
            gradient: jewelGreen,
            tint: const Color(0xFF064E36),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Orb(icon: Icons.menu_book, colors: Jewel.gold, size: 40, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  urdu
                      ? 'یہ دعائیں قرآنِ پاک کی آیات سے لی گئی ہیں۔ ان کے معنی آسان اردو میں بیان کیے گئے ہیں۔ ہر دعا کو اس کے اصل قرآنی سیاق کے ساتھ سمجھنا بہتر ہے۔'
                      : 'These duas are taken from verses of the Holy Quran, with their meanings in simple words. It is best to understand each dua in its original Quranic context.',
                  style: (urdu ? urduStyle(context, size: 14.5) : const TextStyle(height: 1.5))
                      .copyWith(color: Colors.white),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          for (final z in list) ...[
            ProphetDuaCard(zikr: z),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

/// A dua of a prophet: need, prophet, Arabic, transliteration, meaning,
/// background / virtue, reference and a link to read it in the Quran.
class ProphetDuaCard extends StatelessWidget {
  final Zikr zikr;
  const ProphetDuaCard({super.key, required this.zikr});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (icon, colors) = anbiyaVisual(zikr.id);
    final title = state.settings.urduAzkarNames ? zikr.titleUr : zikr.titleEn;
    final parts = title.split(' — ');
    final need = parts.first;
    final who = parts.length > 1 ? parts.last : '';
    final info = anbiyaInfo[zikr.id];
    final ctx = info == null ? '' : info[urdu ? 0 : 2];
    final reward = info == null ? '' : info[urdu ? 1 : 3];
    final fav = state.settings.favAzkar.contains(zikr.id);
    final tint = colors.last;

    TextStyle body([Color? c]) =>
        (urdu ? urduStyle(context, size: 15) : const TextStyle(fontSize: 15, height: 1.5)).copyWith(color: c);

    return Container(
      key: Key('anbiya_${zikr.id}'),
      decoration: card3d(context, radius: 26, tint: tint),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ---- coloured top: need + prophet ----
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.first.withValues(alpha: dark ? 0.35 : 0.22), colors.last.withValues(alpha: dark ? 0.25 : 0.08)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(children: [
            Orb(icon: icon, colors: colors, size: 48, radius: 17),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(need,
                    style: urdu
                        ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.6)
                        : const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                if (who.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: dark ? 0.35 : 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(who,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : tint)),
                  ),
              ]),
            ),
            IconButton(
              key: Key('anbiya_fav_${zikr.id}'),
              tooltip: s.t('favourite'),
              icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.gold, size: 28),
              onPressed: () => state.toggleFavAzkar(zikr.id),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // ---- Arabic in a soft framed panel ----
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                color: dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFFBF7EC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
              ),
              child: Text(zikr.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: arabicStyle(context, size: 25)),
            ),
            const SizedBox(height: 10),
            Text(zikr.translit,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: tone(context, AppColors.emeraldMid, 0.45))),
            const SizedBox(height: 12),
            // ---- meaning ----
            _Label(text: urdu ? 'ترجمہ' : 'Meaning', icon: Icons.translate, color: AppColors.emeraldMid),
            const SizedBox(height: 4),
            Text(urdu ? urduText(zikr.ur) : zikr.en,
                textDirection: urdu ? TextDirection.rtl : TextDirection.ltr, style: body()),
            if (ctx.isNotEmpty || reward.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                key: Key('anbiya_info_${zikr.id}'),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: BorderDirectional(start: BorderSide(color: AppColors.gold.withValues(alpha: 0.9), width: 4)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (ctx.isNotEmpty) ...[
                    _Label(text: urdu ? 'پس منظر' : 'Background', icon: Icons.history_edu, color: tone(context, const Color(0xFF8A6414), 0.6)),
                    const SizedBox(height: 2),
                    Text(urdu ? urduText(ctx) : ctx, style: body(dark ? null : AppColors.ink).copyWith(fontSize: 14)),
                  ],
                  if (reward.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _Label(text: urdu ? 'فضیلت' : 'Virtue', icon: Icons.auto_awesome, color: tone(context, const Color(0xFF8A6414), 0.6)),
                    const SizedBox(height: 2),
                    Text(urdu ? urduText(reward) : reward, style: body(dark ? null : AppColors.ink).copyWith(fontSize: 14)),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: 12),
            // ---- reference + actions ----
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: Jewel.goldBg),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.bookmark, size: 15, color: Color(0xFF8A6414)),
                    const SizedBox(width: 4),
                    Text(zikr.reference,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF5A4210))),
                  ]),
                ),
                if (zikr.surah > 0)
                  OutlinedButton.icon(
                    key: Key('anbiya_context_${zikr.id}'),
                    onPressed: () => showDuaContext(context, zikr),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: tone(context, AppColors.emeraldMid, 0.45),
                      side: BorderSide(color: tone(context, AppColors.emeraldMid, 0.45).withValues(alpha: 0.6)),
                    ),
                    icon: const Icon(Icons.menu_book, size: 17),
                    label: Text(urdu ? 'قرآن میں سیاق پڑھیں' : 'Read in context'),
                  ),
                IconButton(
                  tooltip: urdu ? 'کاپی' : 'Copy',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(
                        text: '${zikr.arabic}\n\n${urdu ? zikr.ur : zikr.en}\n(${zikr.reference})'));
                    ScaffoldMessenger.maybeOf(context)
                      ?..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(urdu ? 'دعا کاپی ہو گئی' : 'Dua copied')));
                  },
                ),
              ],
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const _Label({required this.text, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
      ]);
}

/// Bottom sheet with the dua's ayat and a few ayat before and after, so the
/// dua can be read in its Quranic context (does not move the tilawat bookmark).
Future<void> showDuaContext(BuildContext context, Zikr zikr) {
  final urdu = AppScope.read(context).settings.urdu;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => FutureBuilder<List<Ayah>>(
        future: QuranRepository.instance.ayahs(zikr.surah),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final all = snap.data!;
          final from = (zikr.ayahFrom - 3).clamp(1, all.length);
          final to = (zikr.ayahTo + 3).clamp(1, all.length);
          final shown = all.where((a) => a.number >= from && a.number <= to).toList();
          return ListView(
            key: const Key('dua_context_sheet'),
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text(zikr.reference,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.emeraldMid)),
              const SizedBox(height: 10),
              for (final a in shown)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: a.number >= zikr.ayahFrom && a.number <= zikr.ayahTo
                        ? AppColors.gold.withValues(alpha: 0.16)
                        : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(14),
                    border: a.number >= zikr.ayahFrom && a.number <= zikr.ayahTo
                        ? Border.all(color: AppColors.gold.withValues(alpha: 0.7))
                        : null,
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('${a.text(false)} ﴿${a.number}﴾',
                        textDirection: TextDirection.rtl, style: arabicStyle(context, size: 21)),
                    const SizedBox(height: 6),
                    Text(urdu ? urduText(a.ur) : a.en,
                        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
                        style: urdu ? urduStyle(context, size: 14) : const TextStyle(height: 1.45)),
                  ]),
                ),
            ],
          );
        },
      ),
    ),
  );
}
