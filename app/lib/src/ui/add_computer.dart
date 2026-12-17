// SPDX-License-Identifier: AGPL-3.0-only
// 新增電腦（§3.5）：手機全螢幕、寬螢幕對話框（最寬 560）。欄位順序：網址 → 名稱。
// 錯誤用 errorText（報讀會念，WCAG 3.3.1），修正方式寫在錯誤文字裡（3.3.3）；警告用欄位下方的圖示＋文字。
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../hosts.dart';
import 'app_theme.dart';
import 'status.dart';
import 'text.dart';
import 'tokens.dart';

Future<HostEntry?> showAddComputer(BuildContext context, {required List<HostEntry> existing}) {
  if (Breakpoint.of(context) == Breakpoint.compact) {
    return Navigator.of(context).push<HostEntry>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _AddComputerPage(existing: existing),
    ));
  }
  return showDialog<HostEntry>(context: context, builder: (_) => _AddComputerDialog(existing: existing));
}

/// 表單狀態與送出規則（兩種外觀共用）。
mixin _AddComputerLogic<T extends StatefulWidget> on State<T> {
  final url = TextEditingController();
  final name = TextEditingController();
  final urlFocus = FocusNode();
  String? error;
  List<String> warnings = [];
  String? _confirmedId;

  List<HostEntry> get existing;

  bool get needsConfirm => warnings.isNotEmpty;

  void submit() {
    final l = L10n.of(context);
    final p = parseHostInput(url.text);
    if (!p.ok) {
      setState(() {
        error = l.urlIssue(p.error!, p.subject);
        warnings = [];
        _confirmedId = null;
      });
      _focusError();
      return;
    }
    final e = makeEntry(name: name.text, parsed: p);
    if (existing.any((x) => x.id == e.id)) {
      setState(() => error = l.urlDuplicate);
      _focusError();
      return;
    }
    // 有警告時先顯示，按「仍要加入」才加入。
    if (p.warnings.isNotEmpty && _confirmedId != e.id) {
      setState(() {
        error = null;
        warnings = [for (final w in p.warnings) l.urlIssue(w)];
        _confirmedId = e.id;
      });
      return;
    }
    Navigator.pop(context, e);
  }

  /// 錯誤時把焦點放回網址欄，鍵盤使用者可以直接改（WCAG 3.3.1）。
  /// 錯誤文字本身由 InputDecorator 報讀（支援 announce 的平台用 announce，其餘是 liveRegion）。
  void _focusError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) urlFocus.requestFocus();
    });
  }

  void onUrlChanged(String _) {
    if (error != null || warnings.isNotEmpty) {
      setState(() {
        error = null;
        warnings = [];
        _confirmedId = null;
      });
    }
  }

  @override
  void dispose() {
    url.dispose();
    name.dispose();
    urlFocus.dispose();
    super.dispose();
  }

  List<Widget> fields(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final warn = StatusColors.of(context).warning.color;
    return [
      Text(l.addHelp, style: t.bodyMedium),
      const SizedBox(height: Space.l),
      TextField(
        controller: url,
        focusNode: urlFocus,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.url,
        textInputAction: TextInputAction.next,
        onChanged: onUrlChanged,
        decoration: InputDecoration(
          labelText: l.fieldUrl,
          hintText: l.fieldUrlHint,
          errorText: error,
          errorMaxLines: 6,
        ),
      ),
      for (final w in warnings)
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: Semantics(liveRegion: true, child: StatusLine(text: w, color: warn, icon: Icons.error_rounded, style: t.bodyMedium)),
        ),
      const SizedBox(height: Space.l),
      TextField(
        controller: name,
        maxLength: 40,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => submit(),
        decoration: InputDecoration(labelText: l.fieldNameOptional, helperText: l.fieldNameHelper),
      ),
    ];
  }
}

class _AddComputerPage extends StatefulWidget {
  const _AddComputerPage({required this.existing});
  final List<HostEntry> existing;
  @override
  State<_AddComputerPage> createState() => _AddComputerPageState();
}

class _AddComputerPageState extends State<_AddComputerPage> with _AddComputerLogic {
  @override
  List<HostEntry> get existing => widget.existing;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final bp = Breakpoint.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: l.actionCancel, icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: Text(l.addTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Space.s),
            child: FilledButton(onPressed: submit, child: Text(needsConfirm ? l.actionAddAnyway : l.actionAdd)),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(padding: EdgeInsets.fromLTRB(bp.pageMargin, Space.l, bp.pageMargin, Space.xxl), children: fields(context)),
      ),
    );
  }
}

class _AddComputerDialog extends StatefulWidget {
  const _AddComputerDialog({required this.existing});
  final List<HostEntry> existing;
  @override
  State<_AddComputerDialog> createState() => _AddComputerDialogState();
}

class _AddComputerDialogState extends State<_AddComputerDialog> with _AddComputerLogic {
  @override
  List<HostEntry> get existing => widget.existing;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AlertDialog(
      title: Text(l.addTitle),
      scrollable: true,
      content: SizedBox(
        width: 560,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: fields(context)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.actionCancel)),
        FilledButton(onPressed: submit, child: Text(needsConfirm ? l.actionAddAnyway : l.actionAdd)),
      ],
    );
  }
}
