// SPDX-License-Identifier: AGPL-3.0-only
// RemoGate 的視覺規格：顏色、圓角、間距集中在這裡，各頁面不要自己決定。
import 'package:material_ui/material_ui.dart';

import 'probe.dart';

const brandSeed = Color(0xff2563eb); // 主色：藍
const radiusCard = 20.0;
const radiusControl = 14.0;
const gap = 12.0;

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: brandSeed, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.fidelity);
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
  final text = base.textTheme.copyWith(
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
    bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.4, color: scheme.onSurfaceVariant),
  );
  final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl));
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusCard),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: controlShape, minimumSize: const Size(0, 46))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: controlShape, minimumSize: const Size(0, 46))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: controlShape)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusControl), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusControl), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          )),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.primaryContainer,
      selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
    ),
  );
}

/// 狀態顏色（淺色／深色都看得清楚）。
({Color fg, Color bg}) statusColors(CheckState s, ColorScheme c) {
  final dark = c.brightness == Brightness.dark;
  Color pick(int light, int darkC) => Color(dark ? darkC : light);
  final fg = switch (s) {
    CheckState.ok => pick(0xff15803d, 0xff4ade80),
    CheckState.warn => pick(0xffb45309, 0xfffbbf24),
    CheckState.fail => pick(0xffdc2626, 0xfff87171),
    CheckState.info => c.primary,
  };
  return (fg: fg, bg: fg.withValues(alpha: dark ? 0.16 : 0.10));
}

IconData statusIcon(CheckState s) => switch (s) {
      CheckState.ok => Icons.check_circle_rounded,
      CheckState.warn => Icons.error_rounded,
      CheckState.fail => Icons.cancel_rounded,
      CheckState.info => Icons.info_rounded,
    };

/// 小圓角色塊標籤。
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.icon, this.fg, this.bg});
  final String label;
  final IconData? icon;
  final Color? fg, bg;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final f = fg ?? c.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg ?? c.surfaceContainerHighest, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: f), const SizedBox(width: 5)],
        Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: f, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// 色塊底的圖示（卡片左上、空狀態用）。
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.size = 44, this.fg, this.bg});
  final IconData icon;
  final double size;
  final Color? fg, bg;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg ?? c.primaryContainer, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(icon, size: size * 0.52, color: fg ?? c.onPrimaryContainer),
    );
  }
}

/// 區塊標題。
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleSmall)),
          ?trailing,
        ]),
      );
}
