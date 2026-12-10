import 'package:flutter/material.dart';

import 'app_color.dart';

/// Spacing scale. Every padding and gap in the app uses these.
abstract final class AppSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class AppRadius {
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double pill = 999;
}

/// Gain/loss colours, kept apart from the Material scheme so they mean the
/// same thing in light and dark mode.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.gain,
    required this.loss,
    Color? gainFill,
    Color? lossFill,
  }) : gainFill = gainFill ?? gain,
       lossFill = lossFill ?? loss;

  /// Text and lines.
  final Color gain;
  final Color loss;

  /// Solid button backgrounds behind white text (deeper in dark mode, for
  /// contrast).
  final Color gainFill;
  final Color lossFill;

  /// Green for positive, red for negative, [neutral] for zero.
  Color forValue(int value, Color neutral) => value > 0
      ? gain
      : value < 0
      ? loss
      : neutral;

  @override
  MarketColors copyWith({
    Color? gain,
    Color? loss,
    Color? gainFill,
    Color? lossFill,
  }) => MarketColors(
    gain: gain ?? this.gain,
    loss: loss ?? this.loss,
    gainFill: gainFill ?? this.gainFill,
    lossFill: lossFill ?? this.lossFill,
  );

  @override
  MarketColors lerp(MarketColors? other, double t) {
    if (other == null) return this;
    return MarketColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      gainFill: Color.lerp(gainFill, other.gainFill, t),
      lossFill: Color.lerp(lossFill, other.lossFill, t),
    );
  }
}

extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  MarketColors get marketColors => Theme.of(this).extension<MarketColors>()!;
}

abstract final class AppText {
  /// Tabular figures, so prices do not jiggle sideways as digits change.
  static TextStyle? numeric(TextStyle? style) =>
      style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

abstract final class AppTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    primary: AppColors.primary,
    background: AppColors.background,
    muted: AppColors.surfaceMuted,
    subtle: AppColors.surfaceSubtle,
    border: AppColors.border,
    text: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    error: AppColors.error,
    market: const MarketColors(gain: AppColors.gain, loss: AppColors.loss),
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    primary: AppColors.primaryDark,
    background: AppColors.backgroundDark,
    muted: AppColors.surfaceMutedDark,
    subtle: AppColors.surfaceSubtleDark,
    border: AppColors.borderDark,
    text: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textTertiary: AppColors.textSecondaryDark,
    error: AppColors.errorDark,
    market: const MarketColors(
      gain: AppColors.gainDark,
      loss: AppColors.lossDark,
      gainFill: AppColors.gain,
      lossFill: AppColors.loss,
    ),
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color background,
    required Color muted,
    required Color subtle,
    required Color border,
    required Color text,
    required Color textSecondary,
    required Color textTertiary,
    required Color error,
    required MarketColors market,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          surface: background,
          onSurface: text,
          onSurfaceVariant: textSecondary,
          surfaceContainerLowest: background,
          surfaceContainerLow: subtle,
          surfaceContainer: subtle,
          surfaceContainerHigh: muted,
          surfaceContainerHighest: muted,
          outline: textTertiary,
          outlineVariant: border,
          error: error,
          surfaceTint: Colors.transparent,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );
    final textTheme = base.textTheme
        .apply(bodyColor: text, displayColor: text)
        .copyWith(
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: text,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: text,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: text,
          ),
          titleSmall: base.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: text,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(color: textSecondary),
        );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.m),
    );
    const buttonSize = Size(64, 52);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [market],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: AppSpace.m,
        titleTextStyle: textTheme.headlineSmall?.copyWith(fontSize: 26),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 26,
            color: states.contains(WidgetState.selected)
                ? primary
                : textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? primary
                : textSecondary,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: muted,
        selectedColor: primary,
        disabledColor: muted,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s + AppSpace.xs,
          vertical: AppSpace.s,
        ),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: text,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: background,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.l),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: rounded,
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: rounded,
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.m,
          vertical: AppSpace.m,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: error, width: 1.5),
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: textTertiary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.l + AppSpace.xs),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.l + AppSpace.xs),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          side: BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpace.m),
      ),
    );
  }
}
