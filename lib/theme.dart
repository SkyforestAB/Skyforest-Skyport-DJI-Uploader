import 'package:flutter/material.dart';

/// Colours and sizes of the app. Screens take them from here, never as loose values.
/// The controller is used outdoors, with gloves: high contrast, large touch targets.
abstract final class AppColors {
  static const ground = Color(0xFFF4F4F6);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF111114);
  static const inkSoft = Color(0xFF55555E);
  static const line = Color(0xFFDCDCE1);
  static const lineStrong = Color(0xFFB9B9C2);
  static const brandRed = Color(0xFFD92B36);
  static const ok = Color(0xFF0B6B3A);
  static const okInk = Color(0xFF0B4F2C);
  static const okGround = Color(0xFFE9F6EE);
  static const warnInk = Color(0xFF6B4700);
  static const warnGround = Color(0xFFFFF6DF);
  static const info = Color(0xFF1F5FBF);
  static const infoInk = Color(0xFF17468F);
  static const infoGround = Color(0xFFE4ECFA);
  static const dangerInk = Color(0xFF8E1922);
  static const dangerGround = Color(0xFFFBEDEE);
  static const mapGround = Color(0xFFE6ECE3);
}

abstract final class AppSizes {
  static const touch = 52.0;
  static const gap = 16.0;
  static const radius = 12.0;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.ink, brightness: Brightness.light).copyWith(
    primary: AppColors.ink,
    onPrimary: AppColors.surface,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.ground,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppSizes.touch),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, AppSizes.touch),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: buttonShape,
        side: const BorderSide(color: AppColors.lineStrong),
        foregroundColor: AppColors.ink,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: AppColors.surface,
    ),
  );
}

/// White box with a hairline border: the app's one kind of panel.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color = AppColors.surface});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

String formatBytes(int bytes) {
  if (bytes >= 1000000000) return '${(bytes / 1e9).toStringAsFixed(1).replaceAll('.', ',')} GB';
  return '${(bytes / 1e6).round()} MB';
}

/// Transfer speed, shown at every transfer.
String formatSpeed(double bytesPerSecond) => '${(bytesPerSecond / 1e6).toStringAsFixed(1).replaceAll('.', ',')} MB/s';

String formatClock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
