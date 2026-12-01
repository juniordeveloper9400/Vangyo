import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// VANGYO is strictly black & white. These are the only colours in the app
/// (plus alpha-blended versions of them and two neutral greys).
const Color kBlack = Color(0xFF000000);
const Color kWhite = Color(0xFFFFFFFF);
const Color kSoft = Color(0xFFF1F1F1);
const Color kHair = Color(0xFFD6D6D6);
const Color kMute = Color(0xFF6B6B6B);
const Color kDim = Color(0xFF9A9A9A);

const List<String> _monoFallback = [
  'Menlo',
  'Roboto Mono',
  'Courier New',
  'monospace',
];

/// Small uppercase technical text (labels, prices, hints).
TextStyle mono({
  double size = 12,
  Color? color,
  FontWeight weight = FontWeight.w500,
  double spacing = 0.14,
}) => TextStyle(
  fontFamily: 'Consolas',
  fontFamilyFallback: _monoFallback,
  fontSize: size,
  fontWeight: weight,
  letterSpacing: size * spacing,
  color: color,
  height: 1.35,
);

/// Heavy, tight display text (headlines, product names).
TextStyle display(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w900,
  double spacing = -0.035,
  double height = 0.92,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  letterSpacing: size * spacing,
  height: height,
  color: color,
);

/// True on a phone-sized window: the app layout, with a bottom tab bar and
/// full-screen dress pages instead of the website's top links.
bool isApp(BuildContext context) => MediaQuery.sizeOf(context).width < 800;

/// Horizontal page gutter that scales with the window.
double gutterOf(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * 0.035).clamp(16.0, 48.0);

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: kBlack,
    onPrimary: kWhite,
    secondary: kBlack,
    onSecondary: kWhite,
    surface: kWhite,
    onSurface: kBlack,
    error: kBlack,
    onError: kWhite,
    outline: kBlack,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kWhite,
    canvasColor: kWhite,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    textTheme: Typography.blackMountainView.apply(
      bodyColor: kBlack,
      displayColor: kBlack,
    ),
    dividerColor: kBlack,
    appBarTheme: const AppBarTheme(
      backgroundColor: kWhite,
      foregroundColor: kBlack,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: kWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(side: BorderSide(color: kBlack)),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: kWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(side: BorderSide(color: kBlack)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: kBlack,
      contentTextStyle: mono(size: 12, color: kWhite, weight: FontWeight.w600),
      actionTextColor: kWhite,
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(side: BorderSide(color: kWhite)),
    ),
  );
}
