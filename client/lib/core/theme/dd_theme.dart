import 'package:flutter/material.dart';

import 'dd_colors.dart';

/// Builds the DentalDesk [ThemeData] — the warm apricot design system.
///
/// A soft cream canvas (`#FAF4EC`), crisp white cards with subtle warm
/// `#EADFCB` hairlines, muted apricot section accents (`#B8774A` with a
/// deep `#8C5732` for emphasis), charcoal ink and Vazirmatn typography.
/// Everything on a screen that doesn't hard-code a [DDColors] token
/// inherits from here.
ThemeData buildDDTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final colorScheme = base.colorScheme.copyWith(
    primary: DDColors.primary,
    onPrimary: DDColors.onPrimary,
    primaryContainer: DDColors.primarySoft,
    onPrimaryContainer: DDColors.primaryDark,
    secondary: DDColors.lavender,
    secondaryContainer: DDColors.surfaceLavender,
    onSecondaryContainer: DDColors.text,
    surface: DDColors.surface,
    onSurface: DDColors.text,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: DDColors.surface,
    surfaceContainer: Colors.white,
    error: DDColors.error,
    onError: Colors.white,
    outline: DDColors.border,
    outlineVariant: DDColors.border,
  );

  TextTheme baseText() {
    return base.textTheme.apply(
      bodyColor: DDColors.text,
      displayColor: DDColors.text,
      fontFamily: 'Vazirmatn',
    );
  }

  final themedText = baseText().copyWith(
    headlineLarge: const TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: DDColors.text,
      height: 1.3,
    ),
    headlineMedium: const TextStyle(
      fontSize: 23,
      fontWeight: FontWeight.w700,
      color: DDColors.text,
      height: 1.35,
    ),
    headlineSmall: const TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: DDColors.text,
    ),
    titleLarge: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: DDColors.text,
    ),
    titleMedium: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: DDColors.text,
    ),
    titleSmall: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: DDColors.textMuted,
    ),
    bodyLarge: const TextStyle(fontSize: 15, color: DDColors.text, height: 1.6),
    bodyMedium: const TextStyle(
      fontSize: 13.5,
      color: DDColors.text,
      height: 1.55,
    ),
    bodySmall: const TextStyle(fontSize: 12, color: DDColors.textMuted),
    labelLarge: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: DDColors.text,
    ),
  );

  // Re-apply the family after the explicit style overrides above so every
  // style in the theme renders with Vazirmatn.
  final textTheme = themedText.apply(fontFamily: 'Vazirmatn');

  // Document-style input fields: crisp white boxes, warm hairline
  // borders, apricot focus state.
  final inputTheme = InputDecorationTheme(
    filled: true,
    fillColor: DDColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    hintStyle: const TextStyle(color: DDColors.textMuted, fontSize: 13.5),
    labelStyle: const TextStyle(color: DDColors.textMuted, fontSize: 13),
    floatingLabelStyle: const TextStyle(
      color: DDColors.primaryDark,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: DDColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: DDColors.primary, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: DDColors.error, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: DDColors.error, width: 1.6),
    ),
  );

  return base.copyWith(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: DDColors.background,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    splashColor: DDColors.primarySoft,
    highlightColor: DDColors.primarySoft.withValues(alpha: 0.55),
    focusColor: DDColors.primarySoft,
    hoverColor: DDColors.primarySoft.withValues(alpha: 0.45),
    dividerColor: DDColors.border,
    dividerTheme: const DividerThemeData(
      color: DDColors.border,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: DDColors.toolbar,
      foregroundColor: DDColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 52,
      titleTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: DDColors.text,
      ),
      iconTheme: IconThemeData(color: DDColors.text),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: DDColors.surface,
      selectedColor: DDColors.primarySoft,
      disabledColor: DDColors.surfaceLavender,
      side: const BorderSide(color: DDColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      labelStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: DDColors.text,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: DDColors.primaryDark,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
    cardTheme: CardThemeData(
      color: DDColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: DDColors.border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: DDColors.border),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? DDColors.primary
            : Colors.white,
      ),
      checkColor: WidgetStateProperty.all(Colors.white),
      side: const BorderSide(color: DDColors.border, width: 1.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    dataTableTheme: DataTableThemeData(
      headingTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: DDColors.text,
      ),
      headingRowColor: WidgetStateProperty.all(DDColors.surfaceLavender),
      headingRowHeight: 44,
      dataTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13,
        color: DDColors.text,
      ),
      dataRowColor: WidgetStateProperty.all(Colors.white),
      dataRowMinHeight: 48,
      dataRowMaxHeight: 56,
      dividerThickness: 1,
      horizontalMargin: 14,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DDColors.border),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? DDColors.primary
              : Colors.white,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : DDColors.textMuted,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const BorderSide(color: DDColors.primary)
              : const BorderSide(color: DDColors.border),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: DDColors.border),
      ),
      textStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        color: DDColors.text,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: DDColors.primaryDark,
      unselectedLabelColor: DDColors.textMuted,
      indicatorColor: DDColors.primary,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: DDColors.text,
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(
        DDColors.lavender.withValues(alpha: 0.6),
      ),
      thickness: const WidgetStatePropertyAll(10.0),
      radius: const Radius.circular(8),
      mainAxisMargin: 2,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: DDColors.primaryDark,
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DDColors.primaryDark,
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DDColors.primaryDark,
        side: const BorderSide(color: DDColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: DDColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: inputTheme,
    tooltipTheme: const TooltipThemeData(
      textStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12,
        color: Colors.white,
      ),
      decoration: BoxDecoration(color: DDColors.text),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: DDColors.primary,
    ),
  );
}

/// Buttons used across the app — three flavors, all sharing the crisp
/// 8px document radius and the muted slate identity.
class DDButtons {
  static ButtonStyle primary({double height = 44}) => ElevatedButton.styleFrom(
    backgroundColor: DDColors.primary,
    foregroundColor: Colors.white,
    disabledBackgroundColor: DDColors.border,
    disabledForegroundColor: DDColors.textMuted,
    elevation: 0,
    fixedSize: Size.fromHeight(height),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    textStyle: const TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    ),
  );

  static ButtonStyle soft() => ElevatedButton.styleFrom(
    backgroundColor: DDColors.primarySoft,
    foregroundColor: DDColors.primaryDark,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    textStyle: const TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    ),
  );

  static ButtonStyle danger() => ElevatedButton.styleFrom(
    backgroundColor: DDColors.pink,
    foregroundColor: DDColors.error,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    textStyle: const TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    ),
  );

  static ButtonStyle success() => ElevatedButton.styleFrom(
    backgroundColor: DDColors.mint,
    foregroundColor: DDColors.success,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    textStyle: const TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    ),
  );
}
