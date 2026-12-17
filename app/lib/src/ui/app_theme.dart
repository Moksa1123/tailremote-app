// SPDX-License-Identifier: AGPL-3.0-only
// 主題（介面規劃書 §2.2、§2.3）。品牌色取自 moksa logo（灰階），用 M3 monochrome 配色；
// 狀態色 success／warning 用 M3 static color 做法由色調表產生，對比由 test/theme_contrast_test.dart 驗算。
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// logo 的石墨灰。monochrome 配色只取它的明暗，不帶色相。
const brandSeed = Color(0xff3c3c3c);

/// 測試時載入的中文字型（真機用系統字，這個名字找不到就略過）。
const cjkFallbackFamily = 'Noto Sans TC';

/// 狀態色的色相來源（綠、琥珀）。
const _successSource = 0xff2e7d32;
const _warningSource = 0xffb26a00;

/// M3 static color：一組四色。
@immutable
class StaticColor {
  const StaticColor({required this.color, required this.onColor, required this.container, required this.onContainer});

  /// 依 M3 規則：淺色 40/100/90/10，深色 80/20/30/90。
  factory StaticColor.fromSource(int argb, Brightness b) {
    final hct = Hct.fromInt(argb);
    final p = TonalPalette.of(hct.hue, hct.chroma.clamp(36, 60).toDouble());
    final light = b == Brightness.light;
    return StaticColor(
      color: Color(p.get(light ? 40 : 80)),
      onColor: Color(p.get(light ? 100 : 20)),
      container: Color(p.get(light ? 90 : 30)),
      onContainer: Color(p.get(light ? 10 : 90)),
    );
  }

  final Color color, onColor, container, onContainer;

  static StaticColor lerp(StaticColor a, StaticColor b, double t) => StaticColor(
        color: Color.lerp(a.color, b.color, t)!,
        onColor: Color.lerp(a.onColor, b.onColor, t)!,
        container: Color.lerp(a.container, b.container, t)!,
        onContainer: Color.lerp(a.onContainer, b.onContainer, t)!,
      );
}

/// 狀態色擴充：`StatusColors.of(context).success.color`。錯誤一律用 ColorScheme 的 error 組。
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.success, required this.warning});

  factory StatusColors.forBrightness(Brightness b) =>
      StatusColors(success: StaticColor.fromSource(_successSource, b), warning: StaticColor.fromSource(_warningSource, b));

  final StaticColor success, warning;

  static StatusColors of(BuildContext context) => Theme.of(context).extension<StatusColors>()!;

  @override
  StatusColors copyWith({StaticColor? success, StaticColor? warning}) =>
      StatusColors(success: success ?? this.success, warning: warning ?? this.warning);

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(success: StaticColor.lerp(success, other.success, t), warning: StaticColor.lerp(warning, other.warning, t));
}

ColorScheme buildColorScheme(Brightness b) =>
    ColorScheme.fromSeed(seedColor: brandSeed, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.monochrome);

/// 焦點框寬度（§2.3）。
const focusRingWidth = 2.0;

/// 全 App 唯一的焦點樣式：與元件相隔 2dp 的外側 primary 框。
/// 空隙露出 surface 底色，所以實心按鈕（底色就是 primary）也看得清楚。
///
/// 做法：聚焦時把按鈕形狀換成 [RingedStadiumBorder]，由形狀自己畫框。
/// 不能用 backgroundBuilder／foregroundBuilder：設了它們按鈕會改成 Clip.antiAlias，框會被裁掉。
WidgetStateProperty<OutlinedBorder> _ringShape(Color ring) => WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.focused) ? RingedStadiumBorder(ring: ring) : const StadiumBorder(),
    );

/// 全圓按鈕形狀，外側相隔 2dp 再畫一圈焦點框。
class RingedStadiumBorder extends StadiumBorder {
  const RingedStadiumBorder({super.side, required this.ring});
  final Color ring;

  @override
  RingedStadiumBorder copyWith({BorderSide? side}) => RingedStadiumBorder(side: side ?? this.side, ring: ring);

  // 形狀改變時 Material 會做過渡；繼承來的 lerp 會回傳普通 StadiumBorder，框就不見了。
  // 過渡到一半以後保留框，確保動畫跑完畫的是有框的形狀。
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (t < 0.5) return super.lerpFrom(a, t);
    final from = a is OutlinedBorder ? a.side : side;
    return RingedStadiumBorder(side: BorderSide.lerp(from, side, t), ring: ring);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => t < 0.5 ? this : super.lerpTo(b, t);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    _RingPainter.drawRing(canvas, rect, ring, null);
  }

  @override
  bool operator ==(Object other) => other is RingedStadiumBorder && other.side == side && other.ring == ring;

  @override
  int get hashCode => Object.hash(side, ring);
}

ThemeData buildAppTheme(Brightness b) {
  final c = buildColorScheme(b);
  final base = ThemeData(colorScheme: c, useMaterial3: true, brightness: b, fontFamilyFallback: const [cjkFallbackFamily]);
  final t = base.textTheme;
  final text = t.copyWith(
    bodyLarge: t.bodyLarge?.copyWith(height: 1.5),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.5),
    bodySmall: t.bodySmall?.copyWith(height: 1.4, color: c.onSurfaceVariant),
  );
  final ringShape = _ringShape(c.primary);
  final radiusList = BorderRadius.circular(Radii.list);

  return base.copyWith(
    textTheme: text,
    extensions: [StatusColors.forBrightness(b)],
    scaffoldBackgroundColor: c.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(color: c.onSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: ringShape,
        minimumSize: const WidgetStatePropertyAll(Size(64, Sizes.touchTarget)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: ringShape,
        minimumSize: const WidgetStatePropertyAll(Size(64, Sizes.touchTarget)),
        side: WidgetStatePropertyAll(BorderSide(color: c.outline)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: ringShape,
        minimumSize: const WidgetStatePropertyAll(Size(48, Sizes.touchTarget)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        shape: ringShape,
        minimumSize: const WidgetStatePropertyAll(Size.square(Sizes.touchTarget)),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: c.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: radiusList),
      clipBehavior: Clip.antiAlias,
    ),
    listTileTheme: ListTileThemeData(
      minVerticalPadding: Space.m,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
      shape: RoundedRectangleBorder(borderRadius: radiusList),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.chip)),
    ),
    chipTheme: base.chipTheme.copyWith(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.chip))),
    dialogTheme: const DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.sheet)))),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// 給自己畫的可操作元件（清單列、按鍵）用的焦點框：2dp primary，與元件相隔 2dp。
/// 跟 Material 按鈕一樣，只在鍵盤操作時（highlightMode＝traditional）顯示；用手指或滑鼠點的不顯示。
class FocusRing extends StatefulWidget {
  const FocusRing({super.key, required this.focused, required this.child, this.radius = Radii.list});
  final bool focused;
  final Widget child;
  final double radius;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onMode);
    super.dispose();
  }

  void _onMode(FocusHighlightMode _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final keyboard = FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (!widget.focused || !keyboard) return widget.child;
    return CustomPaint(foregroundPainter: _RingPainter(Theme.of(context).colorScheme.primary, widget.radius), child: widget.child);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.radius);
  final Color color;

  /// null＝全圓（按鈕的 StadiumBorder、圖示按鈕的圓形）。
  final double? radius;
  static const gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) => drawRing(canvas, Offset.zero & size, color, radius);

  static void drawRing(Canvas canvas, Rect rect, Color color, double? radius) {
    const grow = gap + focusRingWidth / 2;
    final base = radius ?? rect.shortestSide / 2;
    final r = RRect.fromRectAndRadius(rect.inflate(grow), Radius.circular(base + grow));
    canvas.drawRRect(r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = focusRingWidth
      ..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.radius != radius;
}
