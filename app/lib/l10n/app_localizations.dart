import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('zh')];

  /// App 名稱
  ///
  /// In zh, this message translates to:
  /// **'Moksa Remote'**
  String get appTitle;

  /// No description provided for @appBarTitle.
  ///
  /// In zh, this message translates to:
  /// **'Moksa Remote'**
  String get appBarTitle;

  /// No description provided for @navComputers.
  ///
  /// In zh, this message translates to:
  /// **'我的電腦'**
  String get navComputers;

  /// No description provided for @navHelp.
  ///
  /// In zh, this message translates to:
  /// **'求助'**
  String get navHelp;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'設定'**
  String get navSettings;

  /// No description provided for @actionConnect.
  ///
  /// In zh, this message translates to:
  /// **'連線'**
  String get actionConnect;

  /// No description provided for @actionEndConnection.
  ///
  /// In zh, this message translates to:
  /// **'結束連線'**
  String get actionEndConnection;

  /// No description provided for @actionDiagnose.
  ///
  /// In zh, this message translates to:
  /// **'診斷'**
  String get actionDiagnose;

  /// No description provided for @actionDiagnoseAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新診斷'**
  String get actionDiagnoseAgain;

  /// No description provided for @actionDiagnoseAll.
  ///
  /// In zh, this message translates to:
  /// **'全部重新診斷'**
  String get actionDiagnoseAll;

  /// No description provided for @actionRetry.
  ///
  /// In zh, this message translates to:
  /// **'重試'**
  String get actionRetry;

  /// No description provided for @actionSeeReason.
  ///
  /// In zh, this message translates to:
  /// **'看原因'**
  String get actionSeeReason;

  /// No description provided for @actionRefresh.
  ///
  /// In zh, this message translates to:
  /// **'重新整理'**
  String get actionRefresh;

  /// No description provided for @actionAddComputer.
  ///
  /// In zh, this message translates to:
  /// **'新增電腦'**
  String get actionAddComputer;

  /// No description provided for @actionGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get actionGotIt;

  /// No description provided for @actionCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In zh, this message translates to:
  /// **'儲存'**
  String get actionSave;

  /// No description provided for @actionDelete.
  ///
  /// In zh, this message translates to:
  /// **'刪除'**
  String get actionDelete;

  /// No description provided for @actionUndo.
  ///
  /// In zh, this message translates to:
  /// **'復原'**
  String get actionUndo;

  /// No description provided for @actionClose.
  ///
  /// In zh, this message translates to:
  /// **'關閉'**
  String get actionClose;

  /// No description provided for @actionRename.
  ///
  /// In zh, this message translates to:
  /// **'改名稱'**
  String get actionRename;

  /// No description provided for @actionQr.
  ///
  /// In zh, this message translates to:
  /// **'QR code'**
  String get actionQr;

  /// No description provided for @actionCopyUrl.
  ///
  /// In zh, this message translates to:
  /// **'複製網址'**
  String get actionCopyUrl;

  /// No description provided for @actionSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜尋'**
  String get actionSearch;

  /// No description provided for @actionCloseSearch.
  ///
  /// In zh, this message translates to:
  /// **'關閉搜尋'**
  String get actionCloseSearch;

  /// No description provided for @actionAdd.
  ///
  /// In zh, this message translates to:
  /// **'加入'**
  String get actionAdd;

  /// No description provided for @actionAddAnyway.
  ///
  /// In zh, this message translates to:
  /// **'仍要加入'**
  String get actionAddAnyway;

  /// No description provided for @actionMore.
  ///
  /// In zh, this message translates to:
  /// **'更多動作'**
  String get actionMore;

  /// No description provided for @actionShowDetails.
  ///
  /// In zh, this message translates to:
  /// **'詳細資料'**
  String get actionShowDetails;

  /// No description provided for @statusReady.
  ///
  /// In zh, this message translates to:
  /// **'可以連線'**
  String get statusReady;

  /// No description provided for @statusReadyLatency.
  ///
  /// In zh, this message translates to:
  /// **'可以連線・{ms} 毫秒'**
  String statusReadyLatency(int ms);

  /// No description provided for @statusReadyIssues.
  ///
  /// In zh, this message translates to:
  /// **'可以連線・有 {n} 個提醒'**
  String statusReadyIssues(int n);

  /// No description provided for @statusReadyFallback.
  ///
  /// In zh, this message translates to:
  /// **'可以連線（備用路線）'**
  String get statusReadyFallback;

  /// No description provided for @statusReadyNoScreen.
  ///
  /// In zh, this message translates to:
  /// **'可以連線・看不到畫面'**
  String get statusReadyNoScreen;

  /// No description provided for @statusReadyViewOnly.
  ///
  /// In zh, this message translates to:
  /// **'可以連線・只能看'**
  String get statusReadyViewOnly;

  /// No description provided for @statusUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'連不上・點看原因'**
  String get statusUnreachable;

  /// No description provided for @statusUnreachableShort.
  ///
  /// In zh, this message translates to:
  /// **'連不上'**
  String get statusUnreachableShort;

  /// No description provided for @statusChecking.
  ///
  /// In zh, this message translates to:
  /// **'檢查中'**
  String get statusChecking;

  /// No description provided for @statusUnchecked.
  ///
  /// In zh, this message translates to:
  /// **'還沒檢查'**
  String get statusUnchecked;

  /// No description provided for @fallbackRouteExplain.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的 DNS 查不到電腦名稱，App 改用 MagicDNS 找到它。'**
  String get fallbackRouteExplain;

  /// No description provided for @shortcutsTitle.
  ///
  /// In zh, this message translates to:
  /// **'快捷鍵'**
  String get shortcutsTitle;

  /// No description provided for @listSemantics.
  ///
  /// In zh, this message translates to:
  /// **'{name}，{status}'**
  String listSemantics(String name, String status);

  /// No description provided for @moreActionsFor.
  ///
  /// In zh, this message translates to:
  /// **'{name} 的更多動作'**
  String moreActionsFor(String name);

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜尋電腦名稱'**
  String get searchHint;

  /// No description provided for @searchNoResult.
  ///
  /// In zh, this message translates to:
  /// **'找不到「{query}」'**
  String searchNoResult(String query);

  /// No description provided for @computerCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 台電腦'**
  String computerCount(int n);

  /// No description provided for @tailscaleDownTitle.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的 Tailscale 沒有連上'**
  String get tailscaleDownTitle;

  /// No description provided for @tailscaleDownBody.
  ///
  /// In zh, this message translates to:
  /// **'請打開 Tailscale App 並連上，再按「重試」。這台裝置連上 Tailscale，清單上的電腦才連得上。'**
  String get tailscaleDownBody;

  /// No description provided for @tailscalePartialTitle.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置沒有開 Tailscale'**
  String get tailscalePartialTitle;

  /// No description provided for @tailscalePartialBody.
  ///
  /// In zh, this message translates to:
  /// **'目前透過其他網路連到 {count} 台電腦；離開這個網路就可能連不上。要在外面也能連，請打開 Tailscale App。'**
  String tailscalePartialBody(int count);

  /// No description provided for @tailscalePartialDismiss.
  ///
  /// In zh, this message translates to:
  /// **'關閉這則說明'**
  String get tailscalePartialDismiss;

  /// No description provided for @emptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'還沒有電腦'**
  String get emptyTitle;

  /// No description provided for @emptyBody.
  ///
  /// In zh, this message translates to:
  /// **'在要控制的電腦打開 TailRemote，複製它顯示的網址，再按「新增電腦」貼上。'**
  String get emptyBody;

  /// No description provided for @noSelection.
  ///
  /// In zh, this message translates to:
  /// **'選一台電腦看詳細資料'**
  String get noSelection;

  /// No description provided for @deleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'要刪除「{name}」嗎？'**
  String deleteTitle(String name);

  /// No description provided for @deleteBody.
  ///
  /// In zh, this message translates to:
  /// **'只會從清單移除，不會動到那台電腦。'**
  String get deleteBody;

  /// No description provided for @deletedSnack.
  ///
  /// In zh, this message translates to:
  /// **'已刪除「{name}」'**
  String deletedSnack(String name);

  /// No description provided for @renameTitle.
  ///
  /// In zh, this message translates to:
  /// **'改名稱'**
  String get renameTitle;

  /// No description provided for @fieldName.
  ///
  /// In zh, this message translates to:
  /// **'名稱'**
  String get fieldName;

  /// No description provided for @copiedSnack.
  ///
  /// In zh, this message translates to:
  /// **'已複製網址'**
  String get copiedSnack;

  /// No description provided for @qrTitle.
  ///
  /// In zh, this message translates to:
  /// **'用手機開啟「{name}」'**
  String qrTitle(String name);

  /// No description provided for @qrBody.
  ///
  /// In zh, this message translates to:
  /// **'手機先打開 Tailscale，再用相機掃描；或在手機的 Moksa Remote 新增這個網址。'**
  String get qrBody;

  /// No description provided for @infoOs.
  ///
  /// In zh, this message translates to:
  /// **'作業系統'**
  String get infoOs;

  /// No description provided for @infoVersion.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 版本'**
  String get infoVersion;

  /// No description provided for @infoLastConnected.
  ///
  /// In zh, this message translates to:
  /// **'上次連線'**
  String get infoLastConnected;

  /// No description provided for @infoNeverConnected.
  ///
  /// In zh, this message translates to:
  /// **'還沒連線過'**
  String get infoNeverConnected;

  /// No description provided for @infoMode.
  ///
  /// In zh, this message translates to:
  /// **'連線方式'**
  String get infoMode;

  /// No description provided for @modeTailscale.
  ///
  /// In zh, this message translates to:
  /// **'Tailscale'**
  String get modeTailscale;

  /// No description provided for @modeDirect.
  ///
  /// In zh, this message translates to:
  /// **'直連（區網）'**
  String get modeDirect;

  /// No description provided for @infoUrl.
  ///
  /// In zh, this message translates to:
  /// **'網址'**
  String get infoUrl;

  /// No description provided for @infoUnknown.
  ///
  /// In zh, this message translates to:
  /// **'不知道'**
  String get infoUnknown;

  /// No description provided for @updateAvailable.
  ///
  /// In zh, this message translates to:
  /// **'電腦的 TailRemote 有新版 {version}'**
  String updateAvailable(String version);

  /// No description provided for @whyTitle.
  ///
  /// In zh, this message translates to:
  /// **'結論'**
  String get whyTitle;

  /// No description provided for @stepsTitle.
  ///
  /// In zh, this message translates to:
  /// **'診斷步驟'**
  String get stepsTitle;

  /// No description provided for @otherTitle.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get otherTitle;

  /// No description provided for @notDiagnosed.
  ///
  /// In zh, this message translates to:
  /// **'這台電腦還沒診斷，按「診斷」看能不能連線。'**
  String get notDiagnosed;

  /// No description provided for @diagnosing.
  ///
  /// In zh, this message translates to:
  /// **'正在診斷，大約要幾秒鐘。'**
  String get diagnosing;

  /// No description provided for @timeJustNow.
  ///
  /// In zh, this message translates to:
  /// **'剛剛'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{n} 分鐘前'**
  String timeMinutesAgo(int n);

  /// No description provided for @timeToday.
  ///
  /// In zh, this message translates to:
  /// **'今天 {hm}'**
  String timeToday(String hm);

  /// No description provided for @timeYesterday.
  ///
  /// In zh, this message translates to:
  /// **'昨天 {hm}'**
  String timeYesterday(String hm);

  /// No description provided for @timeDate.
  ///
  /// In zh, this message translates to:
  /// **'{month}/{day} {hm}'**
  String timeDate(int month, int day, String hm);

  /// No description provided for @addTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增電腦'**
  String get addTitle;

  /// No description provided for @fieldUrl.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 網址'**
  String get fieldUrl;

  /// No description provided for @fieldUrlHint.
  ///
  /// In zh, this message translates to:
  /// **'https://my-pc.example-tailnet.ts.net:7443'**
  String get fieldUrlHint;

  /// No description provided for @fieldNameOptional.
  ///
  /// In zh, this message translates to:
  /// **'名稱（可留空）'**
  String get fieldNameOptional;

  /// No description provided for @fieldNameHelper.
  ///
  /// In zh, this message translates to:
  /// **'留空就用電腦名稱'**
  String get fieldNameHelper;

  /// No description provided for @addHelp.
  ///
  /// In zh, this message translates to:
  /// **'在要控制的電腦打開 TailRemote，複製它顯示的網址貼到這裡。'**
  String get addHelp;

  /// No description provided for @urlEmpty.
  ///
  /// In zh, this message translates to:
  /// **'請貼上電腦的 TailRemote 網址。'**
  String get urlEmpty;

  /// No description provided for @urlUnparseable.
  ///
  /// In zh, this message translates to:
  /// **'看不懂這個網址，請貼像 https://my-pc.example-tailnet.ts.net:7443 的格式。'**
  String get urlUnparseable;

  /// No description provided for @urlHasCredentials.
  ///
  /// In zh, this message translates to:
  /// **'網址裡不能夾帶帳號密碼，請刪掉 @ 前面那段。'**
  String get urlHasCredentials;

  /// No description provided for @urlHasToken.
  ///
  /// In zh, this message translates to:
  /// **'網址裡有 token。請刪掉 ?token=… 再貼；token 在連線時於電腦的登入畫面輸入，App 不會存。'**
  String get urlHasToken;

  /// No description provided for @urlTokenLink.
  ///
  /// In zh, this message translates to:
  /// **'這是含 token 的登入連結（/T/…）。請只貼 http://IP:7444。'**
  String get urlTokenLink;

  /// No description provided for @urlBadScheme.
  ///
  /// In zh, this message translates to:
  /// **'只支援 https://（Tailscale）或 http://IP（直連模式）。'**
  String get urlBadScheme;

  /// No description provided for @urlHttpNeedsPrivateIp.
  ///
  /// In zh, this message translates to:
  /// **'http:// 只能用在私有網段或 Tailscale 的 IP（10.x、172.16–31.x、192.168.x、100.64–127.x）。電腦名稱請用 https://。'**
  String get urlHttpNeedsPrivateIp;

  /// No description provided for @urlBadPort.
  ///
  /// In zh, this message translates to:
  /// **'連接埠要是 1 到 65535 的整數。'**
  String get urlBadPort;

  /// No description provided for @urlHttpsWithIp.
  ///
  /// In zh, this message translates to:
  /// **'不能用 IP 開 https：憑證只認完整的電腦名稱（例如 my-pc.example-tailnet.ts.net）。要用 IP 請改用直連模式 http://100.x.x.x:7444。'**
  String get urlHttpsWithIp;

  /// No description provided for @urlBadHostname.
  ///
  /// In zh, this message translates to:
  /// **'電腦名稱只能有英文小寫、數字和「-」，用「.」分段。'**
  String get urlBadHostname;

  /// No description provided for @urlShortName.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」是短名稱，請改用完整名稱，例如 {name}.example-tailnet.ts.net（Tailscale App 的機器詳細資料裡可以複製）。'**
  String urlShortName(String name);

  /// No description provided for @urlDirectPlainHttp.
  ///
  /// In zh, this message translates to:
  /// **'直連模式是純 HTTP，只在家裡區網或 Tailscale 裡用；電腦要先開「LAN / VPN 直連」。'**
  String get urlDirectPlainHttp;

  /// No description provided for @urlDirectLanIp.
  ///
  /// In zh, this message translates to:
  /// **'這是區網 IP，離開家裡的 Wi-Fi 就連不上；外出請用 100.x 的 Tailscale IP。'**
  String get urlDirectLanIp;

  /// No description provided for @urlNotTsNet.
  ///
  /// In zh, this message translates to:
  /// **'這不是 .ts.net 名稱。用 Tailscale 時請改用 MagicDNS 完整名稱；自架網域請確認憑證有效。'**
  String get urlNotTsNet;

  /// No description provided for @urlMissingTailnet.
  ///
  /// In zh, this message translates to:
  /// **'名稱好像少了 tailnet 那一段，完整格式是 機器.tailnet.ts.net。'**
  String get urlMissingTailnet;

  /// No description provided for @urlHttpsOnDirectPort.
  ///
  /// In zh, this message translates to:
  /// **'7444 是直連模式（純 HTTP）的連接埠，https 應該用 7443。'**
  String get urlHttpsOnDirectPort;

  /// No description provided for @urlDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'這台電腦已經在清單裡了。'**
  String get urlDuplicate;

  /// No description provided for @stepTailscaleUp.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的 Tailscale 已連上'**
  String get stepTailscaleUp;

  /// No description provided for @stepTailscaleDown.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的 Tailscale 沒有連上'**
  String get stepTailscaleDown;

  /// No description provided for @hintStepTailscaleDown.
  ///
  /// In zh, this message translates to:
  /// **'打開 Tailscale App 並連上。手機一次只能開一個 VPN，其他 VPN 要先關。'**
  String get hintStepTailscaleDown;

  /// No description provided for @stepDirectNeedsToken.
  ///
  /// In zh, this message translates to:
  /// **'電腦的直連模式有開'**
  String get stepDirectNeedsToken;

  /// No description provided for @hintStepDirectNeedsToken.
  ///
  /// In zh, this message translates to:
  /// **'第一次連線時要在登入畫面輸入登入碼。'**
  String get hintStepDirectNeedsToken;

  /// No description provided for @detailStepDirectNeedsToken.
  ///
  /// In zh, this message translates to:
  /// **'登入碼就是電腦上 TailRemote 直連模式顯示的 token；App 不會存。'**
  String get detailStepDirectNeedsToken;

  /// No description provided for @stepDirectOk.
  ///
  /// In zh, this message translates to:
  /// **'電腦的直連模式有回應'**
  String get stepDirectOk;

  /// No description provided for @stepDirectOff.
  ///
  /// In zh, this message translates to:
  /// **'電腦的直連模式沒開'**
  String get stepDirectOff;

  /// No description provided for @hintStepDirectOff.
  ///
  /// In zh, this message translates to:
  /// **'在電腦的 TailRemote 切到「LAN / VPN 直連」。'**
  String get hintStepDirectOff;

  /// No description provided for @stepDirectHttpStatus.
  ///
  /// In zh, this message translates to:
  /// **'電腦的回應不正常'**
  String get stepDirectHttpStatus;

  /// No description provided for @stepDirectUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'直連找不到這台電腦'**
  String get stepDirectUnreachable;

  /// No description provided for @hintStepDirectUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'電腦的直連模式沒開、防火牆擋住，或位址不對。'**
  String get hintStepDirectUnreachable;

  /// No description provided for @stepNameFound.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置找得到電腦名稱'**
  String get stepNameFound;

  /// No description provided for @stepNameNotFound.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置找不到電腦名稱'**
  String get stepNameNotFound;

  /// No description provided for @hintStepNameNotFound.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的網路設定沒有走 Tailscale，常見原因是開了「私人 DNS」或其他 VPN。'**
  String get hintStepNameNotFound;

  /// No description provided for @detailStepNameNotFound.
  ///
  /// In zh, this message translates to:
  /// **'系統 DNS 查不到這個名稱（WebView 用的就是系統 DNS）。'**
  String get detailStepNameNotFound;

  /// No description provided for @stepMagicFound.
  ///
  /// In zh, this message translates to:
  /// **'Tailscale 找得到這台電腦'**
  String get stepMagicFound;

  /// No description provided for @stepMagicNotFound.
  ///
  /// In zh, this message translates to:
  /// **'Tailscale 也找不到這台電腦'**
  String get stepMagicNotFound;

  /// No description provided for @hintStepMagicNotFound.
  ///
  /// In zh, this message translates to:
  /// **'常見原因：手機 Tailscale 的「應用程式分流」把這個 App 排除了（到 Tailscale 設定關掉分流或把本 App 加進去，再重開本 App）；也可能是 Tailscale 沒開、名稱打錯，或 tailnet 沒啟用名稱服務。'**
  String get hintStepMagicNotFound;

  /// No description provided for @detailStepMagicNotFound.
  ///
  /// In zh, this message translates to:
  /// **'直接問 MagicDNS（100.100.100.100）沒有回答這個名稱。'**
  String get detailStepMagicNotFound;

  /// No description provided for @stepCertOk.
  ///
  /// In zh, this message translates to:
  /// **'安全連線的憑證有效'**
  String get stepCertOk;

  /// No description provided for @detailStepCertOk.
  ///
  /// In zh, this message translates to:
  /// **'TLS 憑證到期日：{date}'**
  String detailStepCertOk(String date);

  /// No description provided for @stepCertBad.
  ///
  /// In zh, this message translates to:
  /// **'安全連線的憑證有問題'**
  String get stepCertBad;

  /// No description provided for @hintStepCertBad.
  ///
  /// In zh, this message translates to:
  /// **'電腦的安全憑證可能還沒簽好，或名稱不對。'**
  String get hintStepCertBad;

  /// No description provided for @stepPortClosed.
  ///
  /// In zh, this message translates to:
  /// **'電腦沒有回應'**
  String get stepPortClosed;

  /// No description provided for @hintStepPortClosed.
  ///
  /// In zh, this message translates to:
  /// **'電腦可能睡著了、TailRemote 沒開，或 Tailscale Serve 沒啟用。'**
  String get hintStepPortClosed;

  /// No description provided for @stepHostFine.
  ///
  /// In zh, this message translates to:
  /// **'電腦本身沒問題'**
  String get stepHostFine;

  /// No description provided for @hintStepHostFine.
  ///
  /// In zh, this message translates to:
  /// **'用 Tailscale 查到的位址連得上，憑證也正確，只差這台裝置找不到名稱。'**
  String get hintStepHostFine;

  /// No description provided for @stepFallbackReady.
  ///
  /// In zh, this message translates to:
  /// **'App 可以改走備用路線連線'**
  String get stepFallbackReady;

  /// No description provided for @hintStepFallbackReady.
  ///
  /// In zh, this message translates to:
  /// **'按「連線」時 App 會自己找到電腦，不必改手機設定。'**
  String get hintStepFallbackReady;

  /// No description provided for @detailStepFallbackReady.
  ///
  /// In zh, this message translates to:
  /// **'App 會直接問 MagicDNS，再用查到的 IP 連線，TLS 憑證照樣驗證。'**
  String get detailStepFallbackReady;

  /// No description provided for @stepWebOk.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 有回應'**
  String get stepWebOk;

  /// No description provided for @stepWebForbidden.
  ///
  /// In zh, this message translates to:
  /// **'電腦拒絕這次連線'**
  String get stepWebForbidden;

  /// No description provided for @hintStepWebForbidden.
  ///
  /// In zh, this message translates to:
  /// **'連線可能走了別的 VPN，或 Tailscale 的存取規則沒有放行。'**
  String get hintStepWebForbidden;

  /// No description provided for @detailStepWebForbidden.
  ///
  /// In zh, this message translates to:
  /// **'ACL 要放行這台裝置連到電腦的 tcp:7443。'**
  String get detailStepWebForbidden;

  /// No description provided for @stepWebHttpStatus.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 的回應不正常'**
  String get stepWebHttpStatus;

  /// No description provided for @stepNoScreenRecording.
  ///
  /// In zh, this message translates to:
  /// **'電腦沒有開「螢幕錄製」權限'**
  String get stepNoScreenRecording;

  /// No description provided for @hintStepNoScreenRecording.
  ///
  /// In zh, this message translates to:
  /// **'連上也只會看到黑畫面，要在電腦的系統設定允許 TailRemote。'**
  String get hintStepNoScreenRecording;

  /// No description provided for @stepNoAccessibility.
  ///
  /// In zh, this message translates to:
  /// **'電腦沒有開「輔助使用」權限'**
  String get stepNoAccessibility;

  /// No description provided for @hintStepNoAccessibility.
  ///
  /// In zh, this message translates to:
  /// **'看得到畫面但不能操作，要在電腦的系統設定允許 TailRemote。'**
  String get hintStepNoAccessibility;

  /// No description provided for @stepRequestFailed.
  ///
  /// In zh, this message translates to:
  /// **'讀不到 TailRemote 的狀態'**
  String get stepRequestFailed;

  /// No description provided for @hintStepRequestFailed.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 有回應，但讀不到它的狀態，稍後再診斷一次。'**
  String get hintStepRequestFailed;

  /// No description provided for @whyReady.
  ///
  /// In zh, this message translates to:
  /// **'可以連線。'**
  String get whyReady;

  /// No description provided for @whyReadyDirect.
  ///
  /// In zh, this message translates to:
  /// **'可以連線（直連模式）。'**
  String get whyReadyDirect;

  /// No description provided for @whyFallback.
  ///
  /// In zh, this message translates to:
  /// **'可以連線（備用路線）。這台裝置找不到電腦名稱，App 會自己改用 Tailscale 找到它。'**
  String get whyFallback;

  /// No description provided for @detailWhyFallback.
  ///
  /// In zh, this message translates to:
  /// **'手機瀏覽器還是會打不開。要根治，請關掉 Android 的「私人 DNS」或其他 VPN，讓 MagicDNS 生效。'**
  String get detailWhyFallback;

  /// No description provided for @whyDnsBypassed.
  ///
  /// In zh, this message translates to:
  /// **'電腦沒問題，是這台裝置找不到電腦名稱。'**
  String get whyDnsBypassed;

  /// No description provided for @detailWhyDnsBypassed.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置的 DNS 把 MagicDNS 繞過了。請關掉其他 VPN 或 DNS 軟體後再診斷，或改用直連模式。'**
  String get detailWhyDnsBypassed;

  /// No description provided for @whyNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到這台電腦。'**
  String get whyNotFound;

  /// No description provided for @detailWhyNotFound.
  ///
  /// In zh, this message translates to:
  /// **'確認名稱沒打錯、兩台在同一個 tailnet，以及 Tailscale 的「Use Tailscale DNS」有開。'**
  String get detailWhyNotFound;

  /// No description provided for @whyTailscaleOff.
  ///
  /// In zh, this message translates to:
  /// **'先打開這台裝置的 Tailscale。'**
  String get whyTailscaleOff;

  /// No description provided for @whyCertBad.
  ///
  /// In zh, this message translates to:
  /// **'電腦的安全憑證有問題。'**
  String get whyCertBad;

  /// No description provided for @whyNoResponse.
  ///
  /// In zh, this message translates to:
  /// **'電腦沒有回應，請確認電腦醒著、TailRemote 開著。'**
  String get whyNoResponse;

  /// No description provided for @whySomeFailed.
  ///
  /// In zh, this message translates to:
  /// **'有些項目沒過，照下面的步驟處理。'**
  String get whySomeFailed;

  /// No description provided for @whyDirectFail.
  ///
  /// In zh, this message translates to:
  /// **'直連找不到這台電腦，請確認電腦開了直連模式。'**
  String get whyDirectFail;

  /// No description provided for @viewerEnd.
  ///
  /// In zh, this message translates to:
  /// **'結束連線'**
  String get viewerEnd;

  /// No description provided for @viewerKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'鍵盤'**
  String get viewerKeyboard;

  /// No description provided for @viewerShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'快捷鍵'**
  String get viewerShortcuts;

  /// No description provided for @viewerReload.
  ///
  /// In zh, this message translates to:
  /// **'重新整理'**
  String get viewerReload;

  /// No description provided for @viewerMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get viewerMore;

  /// No description provided for @viewerShowToolbar.
  ///
  /// In zh, this message translates to:
  /// **'顯示工具列'**
  String get viewerShowToolbar;

  /// No description provided for @viewerHideToolbar.
  ///
  /// In zh, this message translates to:
  /// **'收起工具列'**
  String get viewerHideToolbar;

  /// No description provided for @viewerHandlePosition.
  ///
  /// In zh, this message translates to:
  /// **'把手位置'**
  String get viewerHandlePosition;

  /// No description provided for @viewerHandleSide.
  ///
  /// In zh, this message translates to:
  /// **'{side, select, left{左側} other{右側}}・{place, select, top{上} bottom{下} other{中}}'**
  String viewerHandleSide(String side, String place);

  /// No description provided for @viewerOrientation.
  ///
  /// In zh, this message translates to:
  /// **'畫面方向'**
  String get viewerOrientation;

  /// No description provided for @viewerOrientAuto.
  ///
  /// In zh, this message translates to:
  /// **'自動'**
  String get viewerOrientAuto;

  /// No description provided for @viewerOrientPortrait.
  ///
  /// In zh, this message translates to:
  /// **'直式'**
  String get viewerOrientPortrait;

  /// No description provided for @viewerOrientLandscape.
  ///
  /// In zh, this message translates to:
  /// **'橫式'**
  String get viewerOrientLandscape;

  /// No description provided for @viewerFullScreen.
  ///
  /// In zh, this message translates to:
  /// **'全螢幕'**
  String get viewerFullScreen;

  /// No description provided for @viewerCapture.
  ///
  /// In zh, this message translates to:
  /// **'擷取遠端畫面'**
  String get viewerCapture;

  /// No description provided for @viewerCaptureSaved.
  ///
  /// In zh, this message translates to:
  /// **'已存到「下載」：{file}'**
  String viewerCaptureSaved(String file);

  /// No description provided for @viewerCaptureNone.
  ///
  /// In zh, this message translates to:
  /// **'還沒有遠端畫面可以截'**
  String get viewerCaptureNone;

  /// No description provided for @viewerCaptureFailed.
  ///
  /// In zh, this message translates to:
  /// **'截圖沒有成功'**
  String get viewerCaptureFailed;

  /// No description provided for @viewerOpenInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'改用瀏覽器開'**
  String get viewerOpenInBrowser;

  /// No description provided for @viewerNotReady.
  ///
  /// In zh, this message translates to:
  /// **'遠端畫面還沒準備好，等畫面出來再按；一直這樣的話，可能是這版 TailRemote 的介面不相容。'**
  String get viewerNotReady;

  /// No description provided for @viewerOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'打不開「{name}」'**
  String viewerOpenFailed(String name);

  /// No description provided for @viewerOpenFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'回到清單看這台電腦的診斷步驟，找出是哪一步沒過。'**
  String get viewerOpenFailedHint;

  /// No description provided for @viewerBackToList.
  ///
  /// In zh, this message translates to:
  /// **'回清單'**
  String get viewerBackToList;

  /// No description provided for @viewerFallbackSnack.
  ///
  /// In zh, this message translates to:
  /// **'這台裝置找不到電腦名稱，Moksa Remote 改走備用路線連上（只影響 Moksa Remote）。'**
  String get viewerFallbackSnack;

  /// No description provided for @viewerMacroRunning.
  ///
  /// In zh, this message translates to:
  /// **'巨集執行中…'**
  String get viewerMacroRunning;

  /// No description provided for @viewerRemoteLabel.
  ///
  /// In zh, this message translates to:
  /// **'{name} 的遠端畫面'**
  String viewerRemoteLabel(String name);

  /// No description provided for @keyFn.
  ///
  /// In zh, this message translates to:
  /// **'Fn'**
  String get keyFn;

  /// No description provided for @keyMore.
  ///
  /// In zh, this message translates to:
  /// **'更多鍵'**
  String get keyMore;

  /// No description provided for @keyModOff.
  ///
  /// In zh, this message translates to:
  /// **'未按下'**
  String get keyModOff;

  /// No description provided for @keyModOnce.
  ///
  /// In zh, this message translates to:
  /// **'下一個鍵套用'**
  String get keyModOnce;

  /// No description provided for @keyModLocked.
  ///
  /// In zh, this message translates to:
  /// **'已鎖住'**
  String get keyModLocked;

  /// No description provided for @keyModLock.
  ///
  /// In zh, this message translates to:
  /// **'鎖住'**
  String get keyModLock;

  /// No description provided for @keyModUnlock.
  ///
  /// In zh, this message translates to:
  /// **'解除鎖住'**
  String get keyModUnlock;

  /// No description provided for @keyModHint.
  ///
  /// In zh, this message translates to:
  /// **'修飾鍵只套用在鍵盤列上的按鍵；打字框送出的是純文字。'**
  String get keyModHint;

  /// No description provided for @keyHoldToSend.
  ///
  /// In zh, this message translates to:
  /// **'長按到圓圈填滿才會送出'**
  String get keyHoldToSend;

  /// No description provided for @keySendNamed.
  ///
  /// In zh, this message translates to:
  /// **'送出 {key}'**
  String keySendNamed(String key);

  /// No description provided for @keyCadSent.
  ///
  /// In zh, this message translates to:
  /// **'已送出 Ctrl+Alt+Del，遠端畫面會短暫重新整理'**
  String get keyCadSent;

  /// No description provided for @keyArrowUp.
  ///
  /// In zh, this message translates to:
  /// **'上方向鍵'**
  String get keyArrowUp;

  /// No description provided for @keyArrowDown.
  ///
  /// In zh, this message translates to:
  /// **'下方向鍵'**
  String get keyArrowDown;

  /// No description provided for @keyArrowLeft.
  ///
  /// In zh, this message translates to:
  /// **'左方向鍵'**
  String get keyArrowLeft;

  /// No description provided for @keyArrowRight.
  ///
  /// In zh, this message translates to:
  /// **'右方向鍵'**
  String get keyArrowRight;

  /// No description provided for @keyBackspace.
  ///
  /// In zh, this message translates to:
  /// **'退格鍵'**
  String get keyBackspace;

  /// No description provided for @keyTypeHint.
  ///
  /// In zh, this message translates to:
  /// **'輸入文字'**
  String get keyTypeHint;

  /// No description provided for @keyTypeHelp.
  ///
  /// In zh, this message translates to:
  /// **'可用中文輸入法，按送出才會傳到電腦'**
  String get keyTypeHelp;

  /// No description provided for @keyEnterAfter.
  ///
  /// In zh, this message translates to:
  /// **'送出後按 Enter'**
  String get keyEnterAfter;

  /// No description provided for @keyEnterKey.
  ///
  /// In zh, this message translates to:
  /// **'Enter（有文字會先送出）'**
  String get keyEnterKey;

  /// No description provided for @keySendText.
  ///
  /// In zh, this message translates to:
  /// **'送出文字'**
  String get keySendText;

  /// No description provided for @keyBarLabel.
  ///
  /// In zh, this message translates to:
  /// **'鍵盤列'**
  String get keyBarLabel;

  /// No description provided for @keyDpad.
  ///
  /// In zh, this message translates to:
  /// **'方向鍵'**
  String get keyDpad;

  /// No description provided for @keyDpadClose.
  ///
  /// In zh, this message translates to:
  /// **'關閉方向鍵'**
  String get keyDpadClose;

  /// No description provided for @keyDpadPosition.
  ///
  /// In zh, this message translates to:
  /// **'方向鍵位置'**
  String get keyDpadPosition;

  /// No description provided for @keyDpadMove.
  ///
  /// In zh, this message translates to:
  /// **'拖曳移動方向鍵'**
  String get keyDpadMove;

  /// No description provided for @keyCorner.
  ///
  /// In zh, this message translates to:
  /// **'{corner, select, topLeft{左上} topRight{右上} bottomLeft{左下} other{右下}}'**
  String keyCorner(String corner);

  /// No description provided for @keyShowKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'打字'**
  String get keyShowKeyboard;

  /// No description provided for @keyHideKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'收起鍵盤'**
  String get keyHideKeyboard;

  /// No description provided for @keyFunctionKeys.
  ///
  /// In zh, this message translates to:
  /// **'功能鍵'**
  String get keyFunctionKeys;

  /// No description provided for @keyNavKeys.
  ///
  /// In zh, this message translates to:
  /// **'編輯與移動'**
  String get keyNavKeys;

  /// No description provided for @keySystemKeys.
  ///
  /// In zh, this message translates to:
  /// **'系統'**
  String get keySystemKeys;

  /// No description provided for @keyMoreShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'更多快捷鍵…'**
  String get keyMoreShortcuts;

  /// No description provided for @mouseLeft.
  ///
  /// In zh, this message translates to:
  /// **'左鍵'**
  String get mouseLeft;

  /// No description provided for @mouseRight.
  ///
  /// In zh, this message translates to:
  /// **'右鍵'**
  String get mouseRight;

  /// No description provided for @mouseLeftAria.
  ///
  /// In zh, this message translates to:
  /// **'左鍵（按住可拖曳）'**
  String get mouseLeftAria;

  /// No description provided for @mouseWheelAria.
  ///
  /// In zh, this message translates to:
  /// **'滾輪（上下拖動捲動，點一下是中鍵）'**
  String get mouseWheelAria;

  /// No description provided for @mouseRightAria.
  ///
  /// In zh, this message translates to:
  /// **'右鍵'**
  String get mouseRightAria;

  /// No description provided for @mouseSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'滑鼠與觸控'**
  String get mouseSettingsTitle;

  /// No description provided for @mouseSettingsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'滑鼠鍵位置、大小、游標、雙指移動畫面'**
  String get mouseSettingsSubtitle;

  /// No description provided for @mouseSettingsIntro.
  ///
  /// In zh, this message translates to:
  /// **'改了馬上套用到連線畫面。'**
  String get mouseSettingsIntro;

  /// No description provided for @mouseDockTitle.
  ///
  /// In zh, this message translates to:
  /// **'滑鼠鍵'**
  String get mouseDockTitle;

  /// No description provided for @mouseDockSide.
  ///
  /// In zh, this message translates to:
  /// **'貼邊長方形'**
  String get mouseDockSide;

  /// No description provided for @mouseDockSideDesc.
  ///
  /// In zh, this message translates to:
  /// **'直著拿放在下方、橫著拿放在右側，不擋畫面。'**
  String get mouseDockSideDesc;

  /// No description provided for @mouseDockOriginal.
  ///
  /// In zh, this message translates to:
  /// **'TailRemote 原樣'**
  String get mouseDockOriginal;

  /// No description provided for @mouseDockOriginalDesc.
  ///
  /// In zh, this message translates to:
  /// **'用 TailRemote 原本的半圓形滑鼠，浮在畫面下方中間。'**
  String get mouseDockOriginalDesc;

  /// No description provided for @mouseSizeTitle.
  ///
  /// In zh, this message translates to:
  /// **'滑鼠鍵大小'**
  String get mouseSizeTitle;

  /// No description provided for @mouseSizeDesc.
  ///
  /// In zh, this message translates to:
  /// **'手指大或常按錯就選「大」。'**
  String get mouseSizeDesc;

  /// No description provided for @mouseSizeNormal.
  ///
  /// In zh, this message translates to:
  /// **'標準'**
  String get mouseSizeNormal;

  /// No description provided for @mouseSizeLarge.
  ///
  /// In zh, this message translates to:
  /// **'大'**
  String get mouseSizeLarge;

  /// No description provided for @cursorSizeTitle.
  ///
  /// In zh, this message translates to:
  /// **'游標大小'**
  String get cursorSizeTitle;

  /// No description provided for @cursorSizeDesc.
  ///
  /// In zh, this message translates to:
  /// **'遠端畫面上的箭頭，看不清楚就調大。'**
  String get cursorSizeDesc;

  /// No description provided for @cursorSizeNormal.
  ///
  /// In zh, this message translates to:
  /// **'標準'**
  String get cursorSizeNormal;

  /// No description provided for @cursorSizeLarge.
  ///
  /// In zh, this message translates to:
  /// **'大'**
  String get cursorSizeLarge;

  /// No description provided for @cursorSizeXLarge.
  ///
  /// In zh, this message translates to:
  /// **'特大'**
  String get cursorSizeXLarge;

  /// No description provided for @tapAtFingerTitle.
  ///
  /// In zh, this message translates to:
  /// **'點哪裡就按哪裡'**
  String get tapAtFingerTitle;

  /// No description provided for @tapAtFingerDesc.
  ///
  /// In zh, this message translates to:
  /// **'點一下時，游標先跳到手指的位置再按下。點在游標附近，或很快連點兩下，就按在游標原本的位置，方便先拖曳對準小按鈕再點、也認得出雙擊。單指拖曳移動游標照舊。關掉則照 TailRemote 原本，一律按在游標的位置；想連拖曳也跟著手指走，可以切到檢視器工具列「滑鼠」的直接模式。'**
  String get tapAtFingerDesc;

  /// No description provided for @twoFingerPanTitle.
  ///
  /// In zh, this message translates to:
  /// **'放大後用雙指移動畫面'**
  String get twoFingerPanTitle;

  /// No description provided for @twoFingerPanDesc.
  ///
  /// In zh, this message translates to:
  /// **'放大後兩指一起拖就是移動畫面，捲動改用滾輪。關掉則照 TailRemote 原本：三指移動。'**
  String get twoFingerPanDesc;

  /// No description provided for @mouseGesturesTitle.
  ///
  /// In zh, this message translates to:
  /// **'手勢一覽'**
  String get mouseGesturesTitle;

  /// No description provided for @mouseGestures.
  ///
  /// In zh, this message translates to:
  /// **'單指拖曳：移動游標\n點一下：在手指的位置按左鍵\n雙指點一下：在手指的位置按右鍵\n長按後拖曳：按住左鍵拖曳\n雙指張開／捏合：放大縮小\n滾輪：上下拖捲動，點一下是中鍵，拖開後停住會一直捲'**
  String get mouseGestures;

  /// No description provided for @mouseResetDefaults.
  ///
  /// In zh, this message translates to:
  /// **'恢復預設'**
  String get mouseResetDefaults;

  /// No description provided for @mouseResetDone.
  ///
  /// In zh, this message translates to:
  /// **'已恢復預設'**
  String get mouseResetDone;

  /// No description provided for @viewerZoomHint.
  ///
  /// In zh, this message translates to:
  /// **'放大後：雙指一起拖可以移動畫面，捲動請用滑鼠鍵中間的滾輪。'**
  String get viewerZoomHint;

  /// No description provided for @unlockAction.
  ///
  /// In zh, this message translates to:
  /// **'解鎖電腦'**
  String get unlockAction;

  /// No description provided for @unlockTyping.
  ///
  /// In zh, this message translates to:
  /// **'正在輸入密碼…'**
  String get unlockTyping;

  /// No description provided for @unlockConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'電腦畫面是登入畫面嗎？'**
  String get unlockConfirmTitle;

  /// No description provided for @unlockConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'已經叫醒電腦。請看一下上面的遠端畫面：出現密碼欄才按「輸入密碼」。電腦如果沒有鎖，密碼會被打進目前開著的視窗。'**
  String get unlockConfirmBody;

  /// No description provided for @unlockConfirmGo.
  ///
  /// In zh, this message translates to:
  /// **'是，輸入密碼'**
  String get unlockConfirmGo;

  /// No description provided for @unlockAuthCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消，沒有送出任何按鍵'**
  String get unlockAuthCancelled;

  /// No description provided for @unlockMissing.
  ///
  /// In zh, this message translates to:
  /// **'讀不到存的密碼（例如換過手機），請到這台電腦的「登入密碼」重新設定'**
  String get unlockMissing;

  /// No description provided for @unlockSent.
  ///
  /// In zh, this message translates to:
  /// **'已送出密碼'**
  String get unlockSent;

  /// No description provided for @unlockStopped.
  ///
  /// In zh, this message translates to:
  /// **'中途停下了，已放開所有按鍵'**
  String get unlockStopped;

  /// No description provided for @unlockNotReady.
  ///
  /// In zh, this message translates to:
  /// **'連線畫面還沒準備好，沒有送出'**
  String get unlockNotReady;

  /// No description provided for @unlockCooldown.
  ///
  /// In zh, this message translates to:
  /// **'剛送過密碼，請等幾秒再試'**
  String get unlockCooldown;

  /// No description provided for @unlockPromptTitle.
  ///
  /// In zh, this message translates to:
  /// **'確認是你本人'**
  String get unlockPromptTitle;

  /// No description provided for @unlockPromptSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'要使用存在這支手機的電腦登入密碼'**
  String get unlockPromptSubtitle;

  /// No description provided for @unlockSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'登入密碼'**
  String get unlockSettingsTitle;

  /// No description provided for @unlockSettingsIntro.
  ///
  /// In zh, this message translates to:
  /// **'存好電腦的登入密碼後，電腦鎖定或進入螢幕保護程式時，在連線畫面的 ⋯ 按「解鎖電腦」，就會幫你打密碼。'**
  String get unlockSettingsIntro;

  /// No description provided for @unlockStatusSet.
  ///
  /// In zh, this message translates to:
  /// **'已設定'**
  String get unlockStatusSet;

  /// No description provided for @unlockStatusUnset.
  ///
  /// In zh, this message translates to:
  /// **'未設定'**
  String get unlockStatusUnset;

  /// No description provided for @unlockPasswordLabel.
  ///
  /// In zh, this message translates to:
  /// **'電腦的登入密碼'**
  String get unlockPasswordLabel;

  /// No description provided for @unlockSave.
  ///
  /// In zh, this message translates to:
  /// **'儲存'**
  String get unlockSave;

  /// No description provided for @unlockShowPassword.
  ///
  /// In zh, this message translates to:
  /// **'顯示密碼'**
  String get unlockShowPassword;

  /// No description provided for @unlockHidePassword.
  ///
  /// In zh, this message translates to:
  /// **'隱藏密碼'**
  String get unlockHidePassword;

  /// No description provided for @unlockSaved.
  ///
  /// In zh, this message translates to:
  /// **'密碼已儲存'**
  String get unlockSaved;

  /// No description provided for @unlockForget.
  ///
  /// In zh, this message translates to:
  /// **'刪除密碼'**
  String get unlockForget;

  /// No description provided for @unlockForgotten.
  ///
  /// In zh, this message translates to:
  /// **'密碼已刪除'**
  String get unlockForgotten;

  /// No description provided for @unlockUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'只能用英文字母、數字和鍵盤上的符號（不支援中文等其他文字）'**
  String get unlockUnsupported;

  /// No description provided for @unlockNoScreenLock.
  ///
  /// In zh, this message translates to:
  /// **'這支手機沒有設定螢幕鎖（PIN、圖形、密碼或指紋），不能存密碼。請先到手機設定加上螢幕鎖。'**
  String get unlockNoScreenLock;

  /// No description provided for @unlockCadTitle.
  ///
  /// In zh, this message translates to:
  /// **'先送 Ctrl+Alt+Del'**
  String get unlockCadTitle;

  /// No description provided for @unlockCadDesc.
  ///
  /// In zh, this message translates to:
  /// **'登入畫面要先按 Ctrl+Alt+Del 才會出現密碼欄時打開。推薦打開：電腦沒鎖時按到，也只會開啟安全選項畫面。'**
  String get unlockCadDesc;

  /// No description provided for @unlockNeedsTitle.
  ///
  /// In zh, this message translates to:
  /// **'使用前要先確認'**
  String get unlockNeedsTitle;

  /// No description provided for @unlockNeedsMac.
  ///
  /// In zh, this message translates to:
  /// **'Mac：在 TailRemote 打開「Remote unlock」，並到 系統設定 › 一般 › 登入項目，允許 TailRemote 在背景執行。'**
  String get unlockNeedsMac;

  /// No description provided for @unlockNeedsWindows.
  ///
  /// In zh, this message translates to:
  /// **'Windows：TailRemote 的 Remote Unlock 要開著（安裝時預設打開）。重開機後也想連得上，請在電腦上執行 tailscale set --unattended。'**
  String get unlockNeedsWindows;

  /// No description provided for @unlockNeedsCommon.
  ///
  /// In zh, this message translates to:
  /// **'電腦的 Caps Lock 要關掉，鍵盤配置要是美式。電腦剛開機、還沒有人登入過時無法使用。'**
  String get unlockNeedsCommon;

  /// No description provided for @unlockSecurityNote.
  ///
  /// In zh, this message translates to:
  /// **'密碼加密存在這支手機，每次儲存或使用都要先驗證指紋、臉或手機密碼。刪除這台電腦時密碼會一起刪除。為了安全，Moksa Remote 不參與手機備份：換手機後，電腦清單和密碼都要重新設定。'**
  String get unlockSecurityNote;

  /// No description provided for @unlockScreenLockRemoved.
  ///
  /// In zh, this message translates to:
  /// **'手機的螢幕鎖被拿掉了，存的密碼已經失效。請先加回螢幕鎖，再重新設定這台電腦的登入密碼。'**
  String get unlockScreenLockRemoved;

  /// No description provided for @unlockSetup.
  ///
  /// In zh, this message translates to:
  /// **'設定解鎖密碼'**
  String get unlockSetup;

  /// No description provided for @unlockAuthFailed.
  ///
  /// In zh, this message translates to:
  /// **'驗證沒有通過，密碼沒有動：{reason}'**
  String unlockAuthFailed(String reason);

  /// No description provided for @unlockNeedBiometric.
  ///
  /// In zh, this message translates to:
  /// **'這支手機是 Android 10 以下，要先在手機設定裡登記指紋才能存密碼。'**
  String get unlockNeedBiometric;

  /// No description provided for @unlockPromptTimeout.
  ///
  /// In zh, this message translates to:
  /// **'驗證視窗沒有出現，密碼沒有儲存。請截圖這個畫面回報。'**
  String get unlockPromptTimeout;

  /// No description provided for @unlockSaveCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消驗證，密碼沒有儲存'**
  String get unlockSaveCancelled;

  /// No description provided for @unlockSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'儲存失敗：{reason}'**
  String unlockSaveFailed(String reason);

  /// No description provided for @unlockReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'讀不到存的密碼，已清除，請重新設定（{reason}）'**
  String unlockReadFailed(String reason);
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'zh':
      return L10nZh();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
