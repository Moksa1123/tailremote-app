// SPDX-License-Identifier: AGPL-3.0-only
// 介面語言設定（§2.2）：固定台灣正體中文。App 與測試都從這裡取，不要各自寫。
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

const appLocale = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW');

/// 注意：不要用 gen-l10n 產生的 `L10n.localizationsDelegates`。它引用的是
/// flutter_localizations 裡已棄用的 Material／Cupertino delegate，
/// Flutter 3.50 的 material_ui 元件認不得，會丟「No MaterialLocalizations found」。
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  L10n.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
