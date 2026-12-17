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
  /// **'RemoGate 遙控門'**
  String get appTitle;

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

  /// No description provided for @statusReadyFallback.
  ///
  /// In zh, this message translates to:
  /// **'可以連線（備用路線）'**
  String get statusReadyFallback;

  /// No description provided for @statusUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'連不上・點看原因'**
  String get statusUnreachable;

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
