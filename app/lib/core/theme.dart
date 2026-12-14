import 'package:flutter/material.dart';

/// Daily Deen brand colours.
class AppColors {
  // "Jewel Emerald": deep jewel green + real gold on ivory.
  static const emerald = Color(0xFF064E36);
  static const emeraldMid = Color(0xFF0E7A55);
  static const emeraldLight = Color(0xFF12A070);
  static const gold = Color(0xFFE0B44C);
  static const goldLight = Color(0xFFF3D27E);
  static const cream = Color(0xFFFAF6EE); // ivory background
  static const creamDark = Color(0xFFEFE9DD);
  static const paperCard = Color(0xFFFFFFFF);
  static const hairline = Color(0xFFE6DECF);
  static const ink = Color(0xFF1F2A24);
  static const mutedInk = Color(0xFF5E6B63);
  static const rubric = Color(0xFFB23A2E); // used sparingly (Jumma)
  // Night: midnight teal.
  static const darkBg = Color(0xFF0B1820);
  static const darkSurface = Color(0xFF13232D);
  static const darkSurfaceHigh = Color(0xFF1B2F3A);
  static const nightInk = Color(0xFFEAF1EC);

  static const onTime = Color(0xFF12A070);
  static const jamaat = Color(0xFF0E7A55);
  static const delayed = Color(0xFFE09A2D);
  static const missed = Color(0xFFD9534F);
  static const pending = Color(0xFFE5A23C);

  static const headerGradient = LinearGradient(
    colors: [emeraldMid, emerald],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Raised "3D" jewel gradient for buttons, icon orbs and hero cards.
  static const jewel = LinearGradient(
    colors: [emeraldLight, emerald],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Soft layered shadow that lifts a card off the page (the 3D look).
List<BoxShadow> raisedShadow(Color tint, {double strength = 1}) => [
      BoxShadow(color: tint.withValues(alpha: 0.16 * strength), blurRadius: 26, offset: const Offset(0, 14)),
      BoxShadow(color: tint.withValues(alpha: 0.08 * strength), blurRadius: 6, offset: const Offset(0, 3)),
    ];

/// A raised, rounded card surface with a light top edge.
BoxDecoration card3d(BuildContext context, {Gradient? gradient, Color? tint, double radius = 24}) {
  final light = Theme.of(context).brightness == Brightness.light;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: gradient ??
        (light
            ? const LinearGradient(colors: [Colors.white, Color(0xFFF7F2E9)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
            : const LinearGradient(colors: [AppColors.darkSurfaceHigh, AppColors.darkSurface], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
    border: Border.all(color: light ? Colors.white.withValues(alpha: 0.9) : Colors.white10),
    boxShadow: raisedShadow(tint ?? (light ? const Color(0xFF2A1E10) : Colors.black), strength: light ? 1 : 1.6),
  );
}

/// A glossy 3D icon "orb": gradient, inner highlight and drop shadow.
class Orb extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final double size;
  final double radius;
  final Widget? child;
  const Orb({super.key, required this.icon, required this.colors, this.size = 48, this.radius = 16, this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 7))],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
          begin: Alignment.topCenter,
          end: Alignment.center,
        ),
      ),
      alignment: Alignment.center,
      child: child ?? Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}

/// Palettes for orbs / tiles.
class Jewel {
  static const green = [Color(0xFF12A070), Color(0xFF064E36)];
  static const gold = [Color(0xFFF5B342), Color(0xFFC07A12)];
  static const violet = [Color(0xFF8B74D6), Color(0xFF4B3A8C)];
  static const blue = [Color(0xFF4A72A8), Color(0xFF1C355A)];
  static const rose = [Color(0xFFE8707E), Color(0xFFA33450)];
  static const sky = [Color(0xFF7EA6E0), Color(0xFF3A5E9C)];
  static const orange = [Color(0xFFF59A55), Color(0xFFC2581E)];
  // Matching soft tile backgrounds.
  static const greenBg = [Color(0xFFEEF8F2), Color(0xFFCFE8DA)];
  static const goldBg = [Color(0xFFFFF5DF), Color(0xFFF8DCA3)];
  static const violetBg = [Color(0xFFF4F0FB), Color(0xFFDACFF1)];
  static const blueBg = [Color(0xFFEDF2FA), Color(0xFFC9D7EC)];
  static const roseBg = [Color(0xFFFCEFF1), Color(0xFFF2CDD4)];
}

const String arabicFont = 'NotoNaskhArabic';


/// Urdu (Nastaleeq) font used for all Urdu text in the app.
const String urduFont = 'NotoNastaliqUrdu';

/// Indo-Pak Quran font (King Fahd Complex Nastaleeq).
const String indoPakFont = 'KFGQPCNastaleeq';

/// Nastaleeq renders the single ligature ﷺ as a huge glyph that runs into the
/// lines above and below; Urdu text spells it out instead.
String urduText(String s) => s.replaceAll('\uFDFA', 'صلی اللہ علیہ وسلم');

/// Wraps numbers / Latin fragments so they keep left-to-right order inside
/// Urdu (RTL) text, e.g. "0 / 40" or "-5%".
String ltr(String s) => '\u2066$s\u2069';

/// A fixed layout height grown with the user's system font size, so boxes
/// that hold text never overflow on phones with large fonts.
double textScaled(BuildContext context, double v) => MediaQuery.textScalerOf(context).scale(v);

/// Scales long-form reading text with the screen width so it reads the same
/// on small and large phones.
double readingScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).width / 400).clamp(0.88, 1.08).toDouble();

/// Style for Urdu text such as translations.
TextStyle urduStyle(BuildContext context, {double size = 17, Color? color, FontWeight weight = FontWeight.w400}) {
  return TextStyle(
    fontFamily: urduFont,
    fontSize: size * readingScale(context),
    height: 2.15,
    fontWeight: weight,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
}

/// Style for the Quran text in the chosen script.
TextStyle quranStyle(BuildContext context, {required bool indoPak, double size = 28, Color? color}) {
  return TextStyle(
    fontFamily: indoPak ? indoPakFont : arabicFont,
    fontSize: indoPak ? size + 2 : size,
    height: indoPak ? 2.3 : 1.9,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
}

/// Font for the Urdu Quran translation. Mehr Nastaliq was tried, but it
/// needs shaping across word boundaries, which Android/Flutter do not do
/// (words collided on phones), so the proven Noto Nastaliq Urdu is used.
const quranUrduFont = urduFont;

TextStyle quranUrduStyle(BuildContext context, {double size = 17, Color? color}) {
  // Reference proportions (21px on a desktop page, 2.2 line height), sized
  // for phones: grows a little on wide screens, never below 17.5.
  final scale = (MediaQuery.sizeOf(context).width / 400).clamp(0.95, 1.15).toDouble();
  return TextStyle(
    fontFamily: quranUrduFont,
    fontFamilyFallback: const [arabicFont],
    fontSize: size * scale,
    height: 2.35,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
}

/// White reading card (reference style); night cards stay dark.
Color readerCard(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light ? Colors.white : Theme.of(context).cardColor;

/// Style for Quranic / Arabic text.
TextStyle arabicStyle(BuildContext context, {double size = 24, Color? color, FontWeight weight = FontWeight.w400}) {
  return TextStyle(
    fontFamily: arabicFont,
    fontSize: size * readingScale(context),
    height: 1.9,
    fontWeight: weight,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
}

ThemeData buildTheme(Brightness brightness, {bool urdu = false}) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.emerald, brightness: brightness).copyWith(
    primary: light ? AppColors.emerald : const Color(0xFF5FD39A),
    onPrimary: light ? Colors.white : const Color(0xFF00281A),
    secondary: AppColors.gold,
    onSecondary: const Color(0xFF2B2000),
    tertiary: AppColors.gold,
    surface: light ? AppColors.paperCard : AppColors.darkSurface,
    onSurface: light ? AppColors.ink : AppColors.nightInk,
    onSurfaceVariant: light ? AppColors.mutedInk : const Color(0xFFA9BCB3),
    outline: light ? AppColors.mutedInk : const Color(0xFFA9BCB3),
    outlineVariant: light ? AppColors.hairline : const Color(0xFF2A4250),
    surfaceContainerHighest: light ? AppColors.creamDark : AppColors.darkSurfaceHigh,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
    // Urdu: Latin letters and digits stay in the clean system font (Roboto);
    // Urdu script falls back to Nastaleeq.
    fontFamilyFallback: urdu ? const [urduFont, arabicFont] : const [arabicFont],
  );
  // Nastaleeq is very tall: Urdu text needs extra line height or lines
  // overlap.
  TextStyle? lh(TextStyle? t, double h) => urdu ? t?.copyWith(height: h) : t;
  final tt = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: light ? AppColors.cream : AppColors.darkBg,
    textTheme: tt.copyWith(
      displayLarge: lh(tt.displayLarge, 1.5),
      displayMedium: lh(tt.displayMedium, 1.5),
      displaySmall: lh(tt.displaySmall, 1.6),
      headlineLarge: lh(tt.headlineLarge, 1.6),
      headlineMedium: lh(tt.headlineMedium, 1.7),
      headlineSmall: lh(tt.headlineSmall, 1.7),
      titleLarge: lh(tt.titleLarge?.copyWith(fontWeight: FontWeight.w700), 1.8),
      titleMedium: lh(tt.titleMedium?.copyWith(fontWeight: FontWeight.w700), 1.85),
      titleSmall: lh(tt.titleSmall, 1.9),
      bodyLarge: lh(tt.bodyLarge, 1.95),
      bodyMedium: lh(tt.bodyMedium, 1.95),
      bodySmall: lh(tt.bodySmall, 2.0),
      labelLarge: lh(tt.labelLarge, 1.8),
      labelMedium: lh(tt.labelMedium, 1.9),
      labelSmall: lh(tt.labelSmall, 1.9),
    ),
    // Raised cards: soft long shadow + white edge (3D look).
    cardTheme: CardThemeData(
      elevation: 4,
      shadowColor: light ? const Color(0x332A1E10) : Colors.black,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: light ? Colors.white : const Color(0xFF24394A)),
      ),
      color: light ? AppColors.paperCard : AppColors.darkSurface,
      margin: EdgeInsets.zero,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      backgroundColor: AppColors.emerald,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: light ? AppColors.emeraldMid : const Color(0xFF2E9E73),
      iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
          color: st.contains(WidgetState.selected) ? Colors.white : (light ? AppColors.mutedInk : Colors.white70))),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: light ? AppColors.emerald : Colors.white70),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 4,
        shadowColor: AppColors.emerald.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: light ? AppColors.paperCard : AppColors.darkSurfaceHigh,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: light ? AppColors.hairline : const Color(0xFF24394A), space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

/// Serif style for big English numbers / titles (falls back to Nastaleeq in
/// Urdu where the theme font applies).
/// A brand / accent text colour made readable on the current background:
/// unchanged in light mode, lifted toward white in dark mode.
Color tone(BuildContext context, Color c, [double lift = 0.5]) =>
    Theme.of(context).brightness == Brightness.dark ? Color.lerp(c, Colors.white, lift)! : c;

TextStyle displayStyle({double size = 22, FontWeight weight = FontWeight.w800, Color? color}) =>
    TextStyle(fontSize: size, fontWeight: weight, color: color);
