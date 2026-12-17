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
  String get appBarTitle => 'RemoGate';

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
  String get actionDiagnoseAgain => '重新診斷';

  @override
  String get actionDiagnoseAll => '全部重新診斷';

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
  String get actionUndo => '復原';

  @override
  String get actionClose => '關閉';

  @override
  String get actionRename => '改名稱';

  @override
  String get actionQr => 'QR code';

  @override
  String get actionCopyUrl => '複製網址';

  @override
  String get actionSearch => '搜尋';

  @override
  String get actionCloseSearch => '關閉搜尋';

  @override
  String get actionAdd => '加入';

  @override
  String get actionAddAnyway => '仍要加入';

  @override
  String get actionMore => '更多動作';

  @override
  String get actionShowDetails => '詳細資料';

  @override
  String get statusReady => '可以連線';

  @override
  String statusReadyLatency(int ms) {
    return '可以連線・$ms 毫秒';
  }

  @override
  String statusReadyIssues(int n) {
    return '可以連線・有 $n 個提醒';
  }

  @override
  String get statusReadyFallback => '可以連線（備用路線）';

  @override
  String get statusReadyNoScreen => '可以連線・看不到畫面';

  @override
  String get statusReadyViewOnly => '可以連線・只能看';

  @override
  String get statusUnreachable => '連不上・點看原因';

  @override
  String get statusUnreachableShort => '連不上';

  @override
  String get statusChecking => '檢查中';

  @override
  String get statusUnchecked => '還沒檢查';

  @override
  String get fallbackRouteExplain => '這台裝置的 DNS 查不到電腦名稱，App 改用 MagicDNS 找到它。';

  @override
  String get shortcutsTitle => '快捷鍵';

  @override
  String listSemantics(String name, String status) {
    return '$name，$status';
  }

  @override
  String moreActionsFor(String name) {
    return '$name 的更多動作';
  }

  @override
  String get searchHint => '搜尋電腦名稱';

  @override
  String searchNoResult(String query) {
    return '找不到「$query」';
  }

  @override
  String computerCount(int n) {
    return '$n 台電腦';
  }

  @override
  String get tailscaleDownTitle => '這台裝置的 Tailscale 沒有連上';

  @override
  String get tailscaleDownBody =>
      '請打開 Tailscale App 並連上，再按「重試」。這台裝置連上 Tailscale，清單上的電腦才連得上。';

  @override
  String get emptyTitle => '還沒有電腦';

  @override
  String get emptyBody => '在要控制的電腦打開 TailRemote，複製它顯示的網址，再按「新增電腦」貼上。';

  @override
  String get noSelection => '選一台電腦看詳細資料';

  @override
  String deleteTitle(String name) {
    return '要刪除「$name」嗎？';
  }

  @override
  String get deleteBody => '只會從清單移除，不會動到那台電腦。';

  @override
  String deletedSnack(String name) {
    return '已刪除「$name」';
  }

  @override
  String get renameTitle => '改名稱';

  @override
  String get fieldName => '名稱';

  @override
  String get copiedSnack => '已複製網址';

  @override
  String qrTitle(String name) {
    return '用手機開啟「$name」';
  }

  @override
  String get qrBody => '手機先打開 Tailscale，再用相機掃描；或在手機的 RemoGate 新增這個網址。';

  @override
  String get infoOs => '作業系統';

  @override
  String get infoVersion => 'TailRemote 版本';

  @override
  String get infoLastConnected => '上次連線';

  @override
  String get infoNeverConnected => '還沒連線過';

  @override
  String get infoMode => '連線方式';

  @override
  String get modeTailscale => 'Tailscale';

  @override
  String get modeDirect => '直連（區網）';

  @override
  String get infoUrl => '網址';

  @override
  String get infoUnknown => '不知道';

  @override
  String updateAvailable(String version) {
    return '電腦的 TailRemote 有新版 $version';
  }

  @override
  String get whyTitle => '結論';

  @override
  String get stepsTitle => '診斷步驟';

  @override
  String get otherTitle => '其他';

  @override
  String get notDiagnosed => '這台電腦還沒診斷，按「診斷」看能不能連線。';

  @override
  String get diagnosing => '正在診斷，大約要幾秒鐘。';

  @override
  String get timeJustNow => '剛剛';

  @override
  String timeMinutesAgo(int n) {
    return '$n 分鐘前';
  }

  @override
  String timeToday(String hm) {
    return '今天 $hm';
  }

  @override
  String timeYesterday(String hm) {
    return '昨天 $hm';
  }

  @override
  String timeDate(int month, int day, String hm) {
    return '$month/$day $hm';
  }

  @override
  String get addTitle => '新增電腦';

  @override
  String get fieldUrl => 'TailRemote 網址';

  @override
  String get fieldUrlHint => 'https://my-pc.example-tailnet.ts.net:7443';

  @override
  String get fieldNameOptional => '名稱（可留空）';

  @override
  String get fieldNameHelper => '留空就用電腦名稱';

  @override
  String get addHelp => '在要控制的電腦打開 TailRemote，複製它顯示的網址貼到這裡。';

  @override
  String get urlEmpty => '請貼上電腦的 TailRemote 網址。';

  @override
  String get urlUnparseable =>
      '看不懂這個網址，請貼像 https://my-pc.example-tailnet.ts.net:7443 的格式。';

  @override
  String get urlHasCredentials => '網址裡不能夾帶帳號密碼，請刪掉 @ 前面那段。';

  @override
  String get urlHasToken =>
      '網址裡有 token。請刪掉 ?token=… 再貼；token 在連線時於電腦的登入畫面輸入，App 不會存。';

  @override
  String get urlTokenLink => '這是含 token 的登入連結（/T/…）。請只貼 http://IP:7444。';

  @override
  String get urlBadScheme => '只支援 https://（Tailscale）或 http://IP（直連模式）。';

  @override
  String get urlHttpNeedsPrivateIp =>
      'http:// 只能用在私有網段或 Tailscale 的 IP（10.x、172.16–31.x、192.168.x、100.64–127.x）。電腦名稱請用 https://。';

  @override
  String get urlBadPort => '連接埠要是 1 到 65535 的整數。';

  @override
  String get urlHttpsWithIp =>
      '不能用 IP 開 https：憑證只認完整的電腦名稱（例如 my-pc.example-tailnet.ts.net）。要用 IP 請改用直連模式 http://100.x.x.x:7444。';

  @override
  String get urlBadHostname => '電腦名稱只能有英文小寫、數字和「-」，用「.」分段。';

  @override
  String urlShortName(String name) {
    return '「$name」是短名稱，請改用完整名稱，例如 $name.example-tailnet.ts.net（Tailscale App 的機器詳細資料裡可以複製）。';
  }

  @override
  String get urlDirectPlainHttp =>
      '直連模式是純 HTTP，只在家裡區網或 Tailscale 裡用；電腦要先開「LAN / VPN 直連」。';

  @override
  String get urlDirectLanIp =>
      '這是區網 IP，離開家裡的 Wi-Fi 就連不上；外出請用 100.x 的 Tailscale IP。';

  @override
  String get urlNotTsNet =>
      '這不是 .ts.net 名稱。用 Tailscale 時請改用 MagicDNS 完整名稱；自架網域請確認憑證有效。';

  @override
  String get urlMissingTailnet => '名稱好像少了 tailnet 那一段，完整格式是 機器.tailnet.ts.net。';

  @override
  String get urlHttpsOnDirectPort => '7444 是直連模式（純 HTTP）的連接埠，https 應該用 7443。';

  @override
  String get urlDuplicate => '這台電腦已經在清單裡了。';

  @override
  String get stepTailscaleUp => '這台裝置的 Tailscale 已連上';

  @override
  String get stepTailscaleDown => '這台裝置的 Tailscale 沒有連上';

  @override
  String get hintStepTailscaleDown =>
      '打開 Tailscale App 並連上。手機一次只能開一個 VPN，其他 VPN 要先關。';

  @override
  String get stepDirectNeedsToken => '電腦的直連模式有開';

  @override
  String get hintStepDirectNeedsToken => '第一次連線時要在登入畫面輸入登入碼。';

  @override
  String get detailStepDirectNeedsToken =>
      '登入碼就是電腦上 TailRemote 直連模式顯示的 token；App 不會存。';

  @override
  String get stepDirectOk => '電腦的直連模式有回應';

  @override
  String get stepDirectOff => '電腦的直連模式沒開';

  @override
  String get hintStepDirectOff => '在電腦的 TailRemote 切到「LAN / VPN 直連」。';

  @override
  String get stepDirectHttpStatus => '電腦的回應不正常';

  @override
  String get stepDirectUnreachable => '直連找不到這台電腦';

  @override
  String get hintStepDirectUnreachable => '電腦的直連模式沒開、防火牆擋住，或位址不對。';

  @override
  String get stepNameFound => '這台裝置找得到電腦名稱';

  @override
  String get stepNameNotFound => '這台裝置找不到電腦名稱';

  @override
  String get hintStepNameNotFound =>
      '這台裝置的網路設定沒有走 Tailscale，常見原因是開了「私人 DNS」或其他 VPN。';

  @override
  String get detailStepNameNotFound => '系統 DNS 查不到這個名稱（WebView 用的就是系統 DNS）。';

  @override
  String get stepMagicFound => 'Tailscale 找得到這台電腦';

  @override
  String get stepMagicNotFound => 'Tailscale 也找不到這台電腦';

  @override
  String get hintStepMagicNotFound => 'Tailscale 沒開、名稱打錯，或 tailnet 沒啟用名稱服務。';

  @override
  String get detailStepMagicNotFound =>
      '直接問 MagicDNS（100.100.100.100）沒有回答這個名稱。';

  @override
  String get stepCertOk => '安全連線的憑證有效';

  @override
  String detailStepCertOk(String date) {
    return 'TLS 憑證到期日：$date';
  }

  @override
  String get stepCertBad => '安全連線的憑證有問題';

  @override
  String get hintStepCertBad => '電腦的安全憑證可能還沒簽好，或名稱不對。';

  @override
  String get stepPortClosed => '電腦沒有回應';

  @override
  String get hintStepPortClosed =>
      '電腦可能睡著了、TailRemote 沒開，或 Tailscale Serve 沒啟用。';

  @override
  String get stepHostFine => '電腦本身沒問題';

  @override
  String get hintStepHostFine => '用 Tailscale 查到的位址連得上，憑證也正確，只差這台裝置找不到名稱。';

  @override
  String get stepFallbackReady => 'App 可以改走備用路線連線';

  @override
  String get hintStepFallbackReady => '按「連線」時 App 會自己找到電腦，不必改手機設定。';

  @override
  String get detailStepFallbackReady =>
      'App 會直接問 MagicDNS，再用查到的 IP 連線，TLS 憑證照樣驗證。';

  @override
  String get stepWebOk => 'TailRemote 有回應';

  @override
  String get stepWebForbidden => '電腦拒絕這次連線';

  @override
  String get hintStepWebForbidden => '連線可能走了別的 VPN，或 Tailscale 的存取規則沒有放行。';

  @override
  String get detailStepWebForbidden => 'ACL 要放行這台裝置連到電腦的 tcp:7443。';

  @override
  String get stepWebHttpStatus => 'TailRemote 的回應不正常';

  @override
  String get stepNoScreenRecording => '電腦沒有開「螢幕錄製」權限';

  @override
  String get hintStepNoScreenRecording => '連上也只會看到黑畫面，要在電腦的系統設定允許 TailRemote。';

  @override
  String get stepNoAccessibility => '電腦沒有開「輔助使用」權限';

  @override
  String get hintStepNoAccessibility => '看得到畫面但不能操作，要在電腦的系統設定允許 TailRemote。';

  @override
  String get stepRequestFailed => '讀不到 TailRemote 的狀態';

  @override
  String get hintStepRequestFailed => 'TailRemote 有回應，但讀不到它的狀態，稍後再診斷一次。';

  @override
  String get whyReady => '可以連線。';

  @override
  String get whyReadyDirect => '可以連線（直連模式）。';

  @override
  String get whyFallback => '可以連線（備用路線）。這台裝置找不到電腦名稱，App 會自己改用 Tailscale 找到它。';

  @override
  String get detailWhyFallback =>
      '手機瀏覽器還是會打不開。要根治，請關掉 Android 的「私人 DNS」或其他 VPN，讓 MagicDNS 生效。';

  @override
  String get whyDnsBypassed => '電腦沒問題，是這台裝置找不到電腦名稱。';

  @override
  String get detailWhyDnsBypassed =>
      '這台裝置的 DNS 把 MagicDNS 繞過了。請關掉其他 VPN 或 DNS 軟體後再診斷，或改用直連模式。';

  @override
  String get whyNotFound => '找不到這台電腦。';

  @override
  String get detailWhyNotFound =>
      '確認名稱沒打錯、兩台在同一個 tailnet，以及 Tailscale 的「Use Tailscale DNS」有開。';

  @override
  String get whyTailscaleOff => '先打開這台裝置的 Tailscale。';

  @override
  String get whyCertBad => '電腦的安全憑證有問題。';

  @override
  String get whyNoResponse => '電腦沒有回應，請確認電腦醒著、TailRemote 開著。';

  @override
  String get whySomeFailed => '有些項目沒過，照下面的步驟處理。';

  @override
  String get whyDirectFail => '直連找不到這台電腦，請確認電腦開了直連模式。';
}
