// SPDX-License-Identifier: AGPL-3.0-only
// 設計規格（介面規劃書 §2）：斷點、間距、圓角、動畫。所有畫面只用這裡的數值。
import 'package:material_ui/material_ui.dart';

/// M3 視窗斷點（依 App 視窗實際寬度，不判斷「是不是平板」）。
enum Breakpoint {
  compact, // <600
  medium, // 600–839
  expanded, // 840–1199
  large, // 1200–1599
  extraLarge; // ≥1600

  static Breakpoint fromWidth(double w) => w < 600
      ? compact
      : w < 840
          ? medium
          : w < 1200
              ? expanded
              : w < 1600
                  ? large
                  : extraLarge;

  static Breakpoint of(BuildContext context) => fromWidth(MediaQuery.sizeOf(context).width);

  /// 雙欄（清單＋詳細）。
  bool get isTwoPane => index >= expanded.index;

  /// 頁面左右邊距。
  double get pageMargin => this == compact ? Space.l : Space.xl;

  /// 雙欄時左邊清單的寬度。
  double get listPaneWidth => index >= large.index ? 412 : 360;
}

/// 手機（短邊 <600，跟 Orca 手機 App 同一條規則）。連線畫面用它決定「底部 pill」還是「平板鍵盤列」；
/// 全 App 只用這一個判斷，不要在別處另外算（毒舌 §7.5-5）。
bool isPhoneSize(Size s) => s.shortestSide < 600;
bool isPhone(BuildContext context) => isPhoneSize(MediaQuery.sizeOf(context));

/// 高度 <480（手機橫放）時，面板改從側邊出。
bool isShortWindow(BuildContext context) => MediaQuery.sizeOf(context).height < 480;

/// 間距：4、8、12、16、24、32。
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// 圓角（M3 尺度）。按鈕用全圓（StadiumBorder）。
abstract final class Radii {
  static const chip = 8.0;
  static const list = 12.0;
  static const sheet = 28.0;
}

/// 尺寸下限。
abstract final class Sizes {
  /// Android 觸控目標。
  static const touchTarget = 48.0;

  /// 清單列最小高度（字級放大時列跟著長高）。
  static const listRowMin = 72.0;

  /// 單欄內容最大寬度。
  static const singlePaneMax = 640.0;

  /// 雙欄詳細欄最大寬度（≥1600 時置中）。
  static const detailPaneMax = 840.0;

  /// 側邊面板最大寬度。
  static const sideSheetMax = 400.0;
}

/// 動畫時長。「減少動態」開啟時一律直接切換（時長 0），不改淡入淡出（§2.3 兩者擇一，選直接切換）。
abstract final class Motion {
  static const short = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 300);
  static const curve = Curves.easeInOutCubicEmphasized;

  /// 使用者要求減少或關閉動畫。
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);

  static Duration of(BuildContext context, Duration d) => reduced(context) ? Duration.zero : d;
}
