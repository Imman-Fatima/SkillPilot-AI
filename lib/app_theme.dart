import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color kDeep = Color(0xFF3B3558);
const Color kTeal = Color(0xFF7F70B8);
const Color kMint = Color(0xFFA296D0);
const Color kBg = Color(0xFFECEBF3);
const Color kMuted = Color(0xFF777390);

// ---------- light / dark mode ----------
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

bool get isDarkMode => themeNotifier.value == ThemeMode.dark;

Color get cBg => isDarkMode ? const Color(0xFF1A1928) : kBg;
Color get cCard =>
    isDarkMode ? const Color(0xFF252338) : const Color(0xFFF4F3F9);
Color get cText => isDarkMode ? const Color(0xFFEDEBFF) : kDeep;
Color get cMuted => isDarkMode ? const Color(0xFFA9A7CC) : kMuted;
Color get cBorder =>
    isDarkMode ? const Color(0xFF38355A) : const Color(0xFFDEDBEA);
Color get cSoft =>
    isDarkMode ? const Color(0xFF2F2C4D) : const Color(0xFFDAD5EC);

Future<void> loadSavedTheme() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    themeNotifier.value = (prefs.getBool('app_dark_mode') ?? false)
        ? ThemeMode.dark
        : ThemeMode.light;
  } catch (_) {}
}

Future<void> setDarkMode(bool dark) async {
  themeNotifier.value = dark ? ThemeMode.dark : ThemeMode.light;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_dark_mode', dark);
  } catch (_) {}
}

const LinearGradient kGradient = LinearGradient(
  colors: [kTeal, Color(0xFFA296D0)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

ThemeData skillPilotTheme({bool dark = false}) {
  final shape =
  RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: dark ? const Color(0xFF1A1928) : kBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kTeal,
      primary: dark ? kMint : kTeal,
      brightness: dark ? Brightness.dark : Brightness.light,
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF252338) : const Color(0xFFF4F3F9),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF121120) : kDeep,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52), shape: shape, textStyle: label),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
          backgroundColor: kTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: shape,
          textStyle: label),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          foregroundColor: dark ? const Color(0xFFEDEBFF) : kDeep,
          backgroundColor: dark ? const Color(0xFF252338) : const Color(0xFFF4F3F9),
          side: BorderSide(
              color: dark ? const Color(0xFF38355A) : const Color(0xFFCFCAE3)),
          shape: shape),
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? (dark ? kMint : kTeal)
              : (dark ? const Color(0xFFA9A7CC) : kMuted),
        ),
      ),
    ),
  );
}

BoxDecoration softCard([double radius = 20]) => BoxDecoration(
  color: cCard,
  borderRadius: BorderRadius.circular(radius),
  boxShadow: isDarkMode
      ? const [
    BoxShadow(
        color: Color(0x66000000),
        blurRadius: 12,
        offset: Offset(4, 4)),
    BoxShadow(
        color: Color(0x0FFFFFFF),
        blurRadius: 10,
        offset: Offset(-3, -3)),
  ]
      : const [
    BoxShadow(
        color: Color(0x338A84A8),
        blurRadius: 14,
        offset: Offset(5, 5)),
    BoxShadow(
        color: Color(0xCCFFFFFF),
        blurRadius: 14,
        offset: Offset(-5, -5)),
  ],
);

/// Main action button with the brand gradient.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled || loading ? 1 : .5,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            gradient: kGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x557F70B8),
                  blurRadius: 14,
                  offset: Offset(0, 6)),
            ],
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: Center(
                child: loading
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                )
                    : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: Colors.white, size: 21),
                      const SizedBox(width: 9),
                    ],
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// List button: coloured icon, title, arrow.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.color = kTeal,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: softCard(18),
    child: Material(
      type: MaterialType.transparency,
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title,
            style: TextStyle(
                color: cText,
                fontWeight: FontWeight.w800,
                fontSize: 15)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded,
            size: 15, color: kMuted),
      ),
    ),
  );
}

/// Round raised button for grids (soft, Alamy style).
class GridAction extends StatelessWidget {
  const GridAction({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 64,
          width: 64,
          decoration: BoxDecoration(
            color: cCard,
            shape: BoxShape.circle,
            boxShadow: softCard().boxShadow,
          ),
          child: Icon(icon, color: kTeal, size: 27),
        ),
        const SizedBox(height: 9),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: cText, fontWeight: FontWeight.w700, fontSize: 12)),
      ],
    ),
  );
}

/// Popup menu row with icon: use inside PopupMenuButton.itemBuilder.
PopupMenuItem<String> menuEntry(
    String value,
    IconData icon,
    String label, {
      bool danger = false,
      Color? color,
    }) {
  final tint = danger ? const Color(0xFFE5484D) : (color ?? cText);
  return PopupMenuItem<String>(
    value: value,
    child: Row(
      children: [
        Icon(icon, color: tint, size: 21),
        const SizedBox(width: 12),
        Text(label,
            style: TextStyle(
                color: tint, fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    ),
  );
}

ShapeBorder menuShape() =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
