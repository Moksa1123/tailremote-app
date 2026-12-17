// SPDX-License-Identifier: AGPL-3.0-only
// 代碼 → 介面文字。資料層（hosts.dart、probe.dart）只給代碼，文字一律在這裡查 L10n。
import '../../l10n/app_localizations.dart';
import '../hosts.dart';
import '../probe.dart';

extension UrlIssueText on L10n {
  String urlIssue(UrlIssue i, [String subject = '']) => switch (i) {
        UrlIssue.empty => urlEmpty,
        UrlIssue.unparseable => urlUnparseable,
        UrlIssue.hasCredentials => urlHasCredentials,
        UrlIssue.hasToken => urlHasToken,
        UrlIssue.tokenLink => urlTokenLink,
        UrlIssue.badScheme => urlBadScheme,
        UrlIssue.httpNeedsPrivateIp => urlHttpNeedsPrivateIp,
        UrlIssue.badPort => urlBadPort,
        UrlIssue.httpsWithIp => urlHttpsWithIp,
        UrlIssue.badHostname => urlBadHostname,
        UrlIssue.shortName => urlShortName(subject),
        UrlIssue.directPlainHttp => urlDirectPlainHttp,
        UrlIssue.directLanIp => urlDirectLanIp,
        UrlIssue.notTsNet => urlNotTsNet,
        UrlIssue.missingTailnet => urlMissingTailnet,
        UrlIssue.httpsOnDirectPort => urlHttpsOnDirectPort,
      };
}

/// 一個診斷步驟的三層文字：標題（白話）、提示（白話、預設顯示）、詳細資料（技術、收起來）。
typedef StepText = ({String title, String? hint, String? detail});

extension StepTextL10n on L10n {
  StepText step(ProbeStep s) {
    final t = s.technical;
    String? tech([String? extra]) {
      final parts = [?extra, if (t.isNotEmpty) t];
      return parts.isEmpty ? null : parts.join('\n');
    }

    return switch (s.kind) {
      StepKind.tailscaleUp => (title: stepTailscaleUp, hint: null, detail: tech()),
      StepKind.tailscaleDown => (title: stepTailscaleDown, hint: hintStepTailscaleDown, detail: tech()),
      StepKind.directNeedsToken => (title: stepDirectNeedsToken, hint: hintStepDirectNeedsToken, detail: tech(detailStepDirectNeedsToken)),
      StepKind.directOk => (title: stepDirectOk, hint: null, detail: tech()),
      StepKind.directOff => (title: stepDirectOff, hint: hintStepDirectOff, detail: tech()),
      StepKind.directHttpStatus => (title: stepDirectHttpStatus, hint: null, detail: tech()),
      StepKind.directUnreachable => (title: stepDirectUnreachable, hint: hintStepDirectUnreachable, detail: tech()),
      StepKind.nameFound => (title: stepNameFound, hint: null, detail: tech()),
      StepKind.nameNotFound => (title: stepNameNotFound, hint: hintStepNameNotFound, detail: tech(detailStepNameNotFound)),
      StepKind.magicFound => (title: stepMagicFound, hint: null, detail: tech()),
      StepKind.magicNotFound => (title: stepMagicNotFound, hint: hintStepMagicNotFound, detail: tech(detailStepMagicNotFound)),
      StepKind.certOk => (title: stepCertOk, hint: null, detail: t.isEmpty ? null : detailStepCertOk(t)),
      StepKind.certBad => (title: stepCertBad, hint: hintStepCertBad, detail: tech()),
      StepKind.portClosed => (title: stepPortClosed, hint: hintStepPortClosed, detail: tech()),
      StepKind.hostFine => (title: stepHostFine, hint: hintStepHostFine, detail: tech()),
      StepKind.fallbackReady => (title: stepFallbackReady, hint: hintStepFallbackReady, detail: tech(detailStepFallbackReady)),
      StepKind.webOk => (title: stepWebOk, hint: null, detail: tech()),
      StepKind.webForbidden => (title: stepWebForbidden, hint: hintStepWebForbidden, detail: tech(detailStepWebForbidden)),
      StepKind.webHttpStatus => (title: stepWebHttpStatus, hint: null, detail: tech()),
      StepKind.noScreenRecording => (title: stepNoScreenRecording, hint: hintStepNoScreenRecording, detail: tech()),
      StepKind.noAccessibility => (title: stepNoAccessibility, hint: hintStepNoAccessibility, detail: tech()),
      StepKind.requestFailed => (title: stepRequestFailed, hint: hintStepRequestFailed, detail: tech()),
    };
  }

  /// 結論：一句白話＋（可能有的）詳細資料。
  ({String text, String? detail}) why(Verdict v) => switch (v) {
        Verdict.ready => (text: whyReady, detail: null),
        Verdict.readyDirect => (text: whyReadyDirect, detail: null),
        Verdict.fallback => (text: whyFallback, detail: detailWhyFallback),
        Verdict.dnsBypassed => (text: whyDnsBypassed, detail: detailWhyDnsBypassed),
        Verdict.notFound => (text: whyNotFound, detail: detailWhyNotFound),
        Verdict.tailscaleOff => (text: whyTailscaleOff, detail: null),
        Verdict.certBad => (text: whyCertBad, detail: null),
        Verdict.noResponse => (text: whyNoResponse, detail: null),
        Verdict.someFailed => (text: whySomeFailed, detail: null),
        Verdict.directFail => (text: whyDirectFail, detail: null),
      };

  /// 「剛剛」「5 分鐘前」「今天 14:03」「昨天 09:10」「12/3 08:00」。
  String when(DateTime t, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final d = n.difference(t);
    String two(int v) => v.toString().padLeft(2, '0');
    final hm = '${two(t.hour)}:${two(t.minute)}';
    bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    if (d.inMinutes < 1) return timeJustNow;
    if (d.inHours < 1) return timeMinutesAgo(d.inMinutes);
    if (sameDay(t, n)) return timeToday(hm);
    if (sameDay(t, n.subtract(const Duration(days: 1)))) return timeYesterday(hm);
    return timeDate(t.month, t.day, hm);
  }
}

/// 作業系統名稱（文字，不用商標圖示，§2.3）。
String? osName(String? platform) => switch ((platform ?? '').toLowerCase()) {
      '' => null,
      'macos' || 'mac' || 'darwin' => 'macOS',
      'windows' => 'Windows',
      'linux' => 'Linux',
      'omarchy' => 'Omarchy',
      final p => p,
    };
