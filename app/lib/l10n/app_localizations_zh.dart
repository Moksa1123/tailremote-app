// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Moksa Remote';

  @override
  String get appBarTitle => 'Moksa Remote';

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
  String get tailscalePartialTitle => '這台裝置沒有開 Tailscale';

  @override
  String tailscalePartialBody(int count) {
    return '目前透過其他網路連到 $count 台電腦；離開這個網路就可能連不上。要在外面也能連，請打開 Tailscale App。';
  }

  @override
  String get tailscalePartialDismiss => '關閉這則說明';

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
  String get qrBody => '手機先打開 Tailscale，再用相機掃描；或在手機的 Moksa Remote 新增這個網址。';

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
  String get hintStepMagicNotFound =>
      '常見原因：手機 Tailscale 的「應用程式分流」把這個 App 排除了（到 Tailscale 設定關掉分流或把本 App 加進去，再重開本 App）；也可能是 Tailscale 沒開、名稱打錯，或 tailnet 沒啟用名稱服務。';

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

  @override
  String get viewerEnd => '結束連線';

  @override
  String get viewerKeyboard => '鍵盤';

  @override
  String get viewerShortcuts => '快捷鍵';

  @override
  String get viewerReload => '重新整理';

  @override
  String get viewerMore => '更多';

  @override
  String get viewerShowToolbar => '顯示工具列';

  @override
  String get viewerHideToolbar => '收起工具列';

  @override
  String get viewerHandlePosition => '把手位置';

  @override
  String viewerHandleSide(String side, String place) {
    String _temp0 = intl.Intl.selectLogic(side, {'left': '左側', 'other': '右側'});
    String _temp1 = intl.Intl.selectLogic(place, {
      'top': '上',
      'bottom': '下',
      'other': '中',
    });
    return '$_temp0・$_temp1';
  }

  @override
  String get viewerOrientation => '畫面方向';

  @override
  String get viewerOrientAuto => '自動';

  @override
  String get viewerOrientPortrait => '直式';

  @override
  String get viewerOrientLandscape => '橫式';

  @override
  String get viewerFullScreen => '全螢幕';

  @override
  String get viewerCapture => '擷取遠端畫面';

  @override
  String viewerCaptureSaved(String file) {
    return '已存到「下載」：$file';
  }

  @override
  String get viewerCaptureNone => '還沒有遠端畫面可以截';

  @override
  String get viewerCaptureFailed => '截圖沒有成功';

  @override
  String get viewerOpenInBrowser => '改用瀏覽器開';

  @override
  String get viewerNotReady =>
      '遠端畫面還沒準備好，等畫面出來再按；一直這樣的話，可能是這版 TailRemote 的介面不相容。';

  @override
  String viewerOpenFailed(String name) {
    return '打不開「$name」';
  }

  @override
  String get viewerOpenFailedHint => '回到清單看這台電腦的診斷步驟，找出是哪一步沒過。';

  @override
  String get viewerBackToList => '回清單';

  @override
  String get viewerFallbackSnack =>
      '這台裝置找不到電腦名稱，Moksa Remote 改走備用路線連上（只影響 Moksa Remote）。';

  @override
  String get viewerMacroRunning => '巨集執行中…';

  @override
  String viewerRemoteLabel(String name) {
    return '$name 的遠端畫面';
  }

  @override
  String get keyFn => 'Fn';

  @override
  String get keyMore => '更多鍵';

  @override
  String get keyModOff => '未按下';

  @override
  String get keyModOnce => '下一個鍵套用';

  @override
  String get keyModLocked => '已鎖住';

  @override
  String get keyModLock => '鎖住';

  @override
  String get keyModUnlock => '解除鎖住';

  @override
  String get keyModHint => '修飾鍵只套用在鍵盤列上的按鍵；打字框送出的是純文字。';

  @override
  String get keyHoldToSend => '長按到圓圈填滿才會送出';

  @override
  String keySendNamed(String key) {
    return '送出 $key';
  }

  @override
  String get keyCadSent => '已送出 Ctrl+Alt+Del，遠端畫面會短暫重新整理';

  @override
  String get keyArrowUp => '上方向鍵';

  @override
  String get keyArrowDown => '下方向鍵';

  @override
  String get keyArrowLeft => '左方向鍵';

  @override
  String get keyArrowRight => '右方向鍵';

  @override
  String get keyBackspace => '退格鍵';

  @override
  String get keyTypeHint => '輸入文字';

  @override
  String get keyTypeHelp => '可用中文輸入法，按送出才會傳到電腦';

  @override
  String get keyEnterAfter => '送出後按 Enter';

  @override
  String get keyEnterKey => 'Enter（有文字會先送出）';

  @override
  String get keySendText => '送出文字';

  @override
  String get keyBarLabel => '鍵盤列';

  @override
  String get keyDpad => '方向鍵';

  @override
  String get keyDpadClose => '關閉方向鍵';

  @override
  String get keyDpadPosition => '方向鍵位置';

  @override
  String get keyDpadMove => '拖曳移動方向鍵';

  @override
  String keyCorner(String corner) {
    String _temp0 = intl.Intl.selectLogic(corner, {
      'topLeft': '左上',
      'topRight': '右上',
      'bottomLeft': '左下',
      'other': '右下',
    });
    return '$_temp0';
  }

  @override
  String get keyShowKeyboard => '打字';

  @override
  String get keyHideKeyboard => '收起鍵盤';

  @override
  String get keyFunctionKeys => '功能鍵';

  @override
  String get keyNavKeys => '編輯與移動';

  @override
  String get keySystemKeys => '系統';

  @override
  String get keyMoreShortcuts => '更多快捷鍵…';

  @override
  String get mouseLeft => '左鍵';

  @override
  String get mouseRight => '右鍵';

  @override
  String get mouseLeftAria => '左鍵（按住可拖曳）';

  @override
  String get mouseWheelAria => '滾輪（上下拖動捲動，點一下是中鍵）';

  @override
  String get mouseRightAria => '右鍵';

  @override
  String get mouseSettingsTitle => '滑鼠與觸控';

  @override
  String get mouseSettingsSubtitle => '滑鼠鍵位置、大小、游標、雙指移動畫面';

  @override
  String get mouseSettingsIntro => '改了馬上套用到連線畫面。';

  @override
  String get mouseDockTitle => '滑鼠鍵';

  @override
  String get mouseDockSide => '貼邊長方形';

  @override
  String get mouseDockSideDesc => '直著拿放在下方、橫著拿放在右側，不擋畫面。';

  @override
  String get mouseDockOriginal => 'TailRemote 原樣';

  @override
  String get mouseDockOriginalDesc => '用 TailRemote 原本的半圓形滑鼠，浮在畫面下方中間。';

  @override
  String get mouseSizeTitle => '滑鼠鍵大小';

  @override
  String get mouseSizeDesc => '手指大或常按錯就選「大」。';

  @override
  String get mouseSizeNormal => '標準';

  @override
  String get mouseSizeLarge => '大';

  @override
  String get cursorSizeTitle => '游標大小';

  @override
  String get cursorSizeDesc => '遠端畫面上的箭頭，看不清楚就調大。';

  @override
  String get cursorSizeNormal => '標準';

  @override
  String get cursorSizeLarge => '大';

  @override
  String get cursorSizeXLarge => '特大';

  @override
  String get tapAtFingerTitle => '點哪裡就按哪裡';

  @override
  String get tapAtFingerDesc =>
      '點一下時，游標先跳到手指的位置再按下。點在游標附近，或很快連點兩下，就按在游標原本的位置，方便先拖曳對準小按鈕再點、也認得出雙擊。單指拖曳移動游標照舊。關掉則照 TailRemote 原本，一律按在游標的位置；想連拖曳也跟著手指走，可以切到檢視器工具列「滑鼠」的直接模式。';

  @override
  String get twoFingerPanTitle => '放大後用雙指移動畫面';

  @override
  String get twoFingerPanDesc =>
      '放大後兩指一起拖就是移動畫面，捲動改用滾輪。關掉則照 TailRemote 原本：三指移動。';

  @override
  String get mouseGesturesTitle => '手勢一覽';

  @override
  String get mouseGestures =>
      '單指拖曳：移動游標\n點一下：在手指的位置按左鍵\n雙指點一下：在手指的位置按右鍵\n長按後拖曳：按住左鍵拖曳\n雙指張開／捏合：放大縮小\n滾輪：上下拖捲動，點一下是中鍵，拖開後停住會一直捲';

  @override
  String get mouseResetDefaults => '恢復預設';

  @override
  String get mouseResetDone => '已恢復預設';

  @override
  String get viewerZoomHint => '放大後：雙指一起拖可以移動畫面，捲動請用滑鼠鍵中間的滾輪。';

  @override
  String get unlockAction => '解鎖電腦';

  @override
  String get unlockTyping => '正在輸入密碼…';

  @override
  String get unlockConfirmTitle => '電腦畫面是登入畫面嗎？';

  @override
  String get unlockConfirmBody =>
      '已經叫醒電腦。請看一下上面的遠端畫面：出現密碼欄才按「輸入密碼」。電腦如果沒有鎖，密碼會被打進目前開著的視窗。';

  @override
  String get unlockConfirmGo => '是，輸入密碼';

  @override
  String get unlockAuthCancelled => '已取消，沒有送出任何按鍵';

  @override
  String get unlockMissing => '讀不到存的密碼（例如換過手機），請到這台電腦的「登入密碼」重新設定';

  @override
  String get unlockSent => '已送出密碼';

  @override
  String get unlockStopped => '中途停下了，已放開所有按鍵';

  @override
  String get unlockNotReady => '連線畫面還沒準備好，沒有送出';

  @override
  String get unlockCooldown => '剛送過密碼，請等幾秒再試';

  @override
  String get unlockPromptTitle => '確認是你本人';

  @override
  String get unlockPromptSubtitle => '要使用存在這支手機的電腦登入密碼';

  @override
  String get unlockSettingsTitle => '登入密碼';

  @override
  String get unlockSettingsIntro =>
      '存好電腦的登入密碼後，電腦鎖定或進入螢幕保護程式時，在連線畫面的 ⋯ 按「解鎖電腦」，就會幫你打密碼。';

  @override
  String get unlockStatusSet => '已設定';

  @override
  String get unlockStatusUnset => '未設定';

  @override
  String get unlockPasswordLabel => '電腦的登入密碼';

  @override
  String get unlockSave => '儲存';

  @override
  String get unlockShowPassword => '顯示密碼';

  @override
  String get unlockHidePassword => '隱藏密碼';

  @override
  String get unlockSaved => '密碼已儲存';

  @override
  String get unlockForget => '刪除密碼';

  @override
  String get unlockForgotten => '密碼已刪除';

  @override
  String get unlockUnsupported => '只能用英文字母、數字和鍵盤上的符號（不支援中文等其他文字）';

  @override
  String get unlockNoScreenLock =>
      '這支手機沒有設定螢幕鎖（PIN、圖形、密碼或指紋），不能存密碼。請先到手機設定加上螢幕鎖。';

  @override
  String get unlockCadTitle => '先送 Ctrl+Alt+Del';

  @override
  String get unlockCadDesc =>
      '登入畫面要先按 Ctrl+Alt+Del 才會出現密碼欄時打開。推薦打開：電腦沒鎖時按到，也只會開啟安全選項畫面。';

  @override
  String get unlockNeedsTitle => '使用前要先確認';

  @override
  String get unlockNeedsMac =>
      'Mac：在 TailRemote 打開「Remote unlock」，並到 系統設定 › 一般 › 登入項目，允許 TailRemote 在背景執行。';

  @override
  String get unlockNeedsWindows =>
      'Windows：TailRemote 的 Remote Unlock 要開著（安裝時預設打開）。重開機後也想連得上，請在電腦上執行 tailscale set --unattended。';

  @override
  String get unlockNeedsCommon =>
      '電腦的 Caps Lock 要關掉，鍵盤配置要是美式。電腦剛開機、還沒有人登入過時無法使用。';

  @override
  String get unlockSecurityNote =>
      '密碼加密存在這支手機，每次儲存或使用都要先驗證指紋、臉或手機密碼。刪除這台電腦時密碼會一起刪除。為了安全，Moksa Remote 不參與手機備份：換手機後，電腦清單和密碼都要重新設定。';

  @override
  String get unlockScreenLockRemoved =>
      '手機的螢幕鎖被拿掉了，存的密碼已經失效。請先加回螢幕鎖，再重新設定這台電腦的登入密碼。';

  @override
  String get unlockSetup => '設定解鎖密碼';

  @override
  String unlockAuthFailed(String reason) {
    return '驗證沒有通過，密碼沒有動：$reason';
  }

  @override
  String get unlockNeedBiometric => '這支手機是 Android 10 以下，要先在手機設定裡登記指紋才能存密碼。';

  @override
  String get unlockPromptTimeout => '驗證視窗沒有出現，密碼沒有儲存。請截圖這個畫面回報。';

  @override
  String get unlockSaveCancelled => '已取消驗證，密碼沒有儲存';

  @override
  String unlockSaveFailed(String reason) {
    return '儲存失敗：$reason';
  }

  @override
  String unlockReadFailed(String reason) {
    return '讀不到存的密碼，已清除，請重新設定（$reason）';
  }
}
