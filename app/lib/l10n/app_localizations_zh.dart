// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'RemoGate 遙控門';

  @override
  String get navComputers => '我的電腦';

  @override
  String get navHelp => '求助';

  @override
  String get navSettings => '設定';

  @override
  String get actionConnect => '連線';

  @override
  String get actionEndConnection => '結束連線';

  @override
  String get actionDiagnose => '診斷';

  @override
  String get actionRetry => '重試';

  @override
  String get actionSeeReason => '看原因';

  @override
  String get actionRefresh => '重新整理';

  @override
  String get actionAddComputer => '新增電腦';

  @override
  String get actionGotIt => '知道了';

  @override
  String get actionCancel => '取消';

  @override
  String get actionSave => '儲存';

  @override
  String get actionDelete => '刪除';

  @override
  String get statusReady => '可以連線';

  @override
  String statusReadyLatency(int ms) {
    return '可以連線・$ms 毫秒';
  }

  @override
  String get statusReadyFallback => '可以連線（備用路線）';

  @override
  String get statusUnreachable => '連不上・點看原因';

  @override
  String get statusChecking => '檢查中';

  @override
  String get statusUnchecked => '還沒檢查';

  @override
  String get fallbackRouteExplain => '這台裝置的 DNS 查不到電腦名稱，App 改用 MagicDNS 找到它。';

  @override
  String get shortcutsTitle => '快捷鍵';
}
