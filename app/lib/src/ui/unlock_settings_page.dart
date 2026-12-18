// SPDX-License-Identifier: AGPL-3.0-only
// 電腦詳細頁 › 登入密碼（第三階段補充 §9.4、§9.6）：設定、更換、刪除；Windows 可選先送 Ctrl+Alt+Del。
// 這頁開著時加 FLAG_SECURE：最近使用的 App 畫面和截圖都拍不到。
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../remote_input.dart';
import '../unlock.dart';
import 'tokens.dart';

/// 用手機的驗證提示字串建一份正式的設定（存密碼的地方）。
UnlockSettings unlockSettingsFor(BuildContext context) {
  final l = L10n.of(context);
  return UnlockSettings(
    secrets: NativeSecretStore(title: l.unlockPromptTitle, subtitle: l.unlockPromptSubtitle, cancel: l.actionCancel),
  );
}

class UnlockSettingsPage extends StatefulWidget {
  const UnlockSettingsPage({super.key, required this.hostId, required this.name, required this.os, this.settings, this.secureWindow = true});
  final String hostId, name;
  final HostOs? os;
  final UnlockSettings? settings;

  /// 測試時關掉（沒有原生的 channel）。
  final bool secureWindow;

  @override
  State<UnlockSettingsPage> createState() => _UnlockSettingsPageState();
}

class _UnlockSettingsPageState extends State<UnlockSettingsPage> {
  static const _device = MethodChannel('remogate/device');
  final _pw = TextEditingController();
  UnlockSettings? _settings;
  UnlockSettings get _s => _settings ??= widget.settings ?? unlockSettingsFor(context);
  bool? _has;
  bool _cad = false, _obscure = true, _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.secureWindow && Platform.isAndroid) _device.invokeMethod('secure', true).catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    if (widget.secureWindow && Platform.isAndroid) _device.invokeMethod('secure', false).catchError((_) {});
    _pw.clear();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final has = await _s.hasPassword(widget.hostId);
    final cad = await _s.sendCad(widget.hostId);
    if (!mounted) return;
    setState(() {
      _has = has;
      _cad = cad;
    });
  }

  void _say(String s) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> _save() async {
    final l = L10n.of(context);
    final pw = _pw.text;
    if (!passwordSupported(pw)) {
      setState(() => _error = pw.isEmpty ? null : l.unlockUnsupported);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // 驗證視窗沒出現時，原生端永遠不會回來：60 秒後放開按鈕並說明（只記狀態，不碰密碼）。
      await _s.save(widget.hostId, pw).timeout(const Duration(seconds: 60));
      _pw.clear();
      _say(l.unlockSaved);
    } on UnlockNoScreenLockException {
      setState(() => _error = l.unlockNoScreenLock);
    } on UnlockAuthException {
      _say(l.unlockSaveCancelled);
    } on UnlockAuthErrorException catch (e) {
      setState(() => _error = l.unlockAuthFailed(e.reason));
    } on UnlockNeedBiometricException {
      setState(() => _error = l.unlockNeedBiometric);
    } on TimeoutException {
      setState(() => _error = l.unlockPromptTimeout);
    } on UnlockStorageException catch (e) {
      setState(() => _error = l.unlockSaveFailed(e.reason));
    } catch (e) {
      setState(() => _error = l.unlockSaveFailed(storageReason(e, widget.hostId)));
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _forget() async {
    await _s.forget(widget.hostId);
    if (!mounted) return;
    _say(L10n.of(context).unlockForgotten);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final bp = Breakpoint.of(context);
    final has = _has ?? false;
    final showCad = widget.os != HostOs.macos;
    Widget section(String s) => Padding(
          padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
          child: Semantics(header: true, child: Text(s, style: t.titleSmall?.copyWith(color: c.onSurfaceVariant))),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.unlockSettingsTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(bp.pageMargin, Space.l, bp.pageMargin, Space.xxl + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(widget.name, style: t.titleMedium),
          const SizedBox(height: Space.xs),
          Text(has ? l.unlockStatusSet : l.unlockStatusUnset, key: const Key('unlock-status'), style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          const SizedBox(height: Space.l),
          Text(l.unlockSettingsIntro, style: t.bodyLarge),
          const SizedBox(height: Space.xl),
          TextField(
            key: const Key('unlock-password'),
            controller: _pw,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            keyboardType: TextInputType.visiblePassword,
            autofillHints: const <String>[],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: l.unlockPasswordLabel,
              errorText: _error,
              errorMaxLines: 4,
              suffixIcon: IconButton(
                tooltip: _obscure ? l.unlockShowPassword : l.unlockHidePassword,
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            FilledButton.icon(
              key: const Key('unlock-save'),
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.lock_rounded),
              label: Text(l.unlockSave),
            ),
            if (has)
              OutlinedButton.icon(
                key: const Key('unlock-forget'),
                style: OutlinedButton.styleFrom(foregroundColor: c.error),
                onPressed: _busy ? null : _forget,
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l.unlockForget),
              ),
          ]),
          if (showCad) ...[
            const SizedBox(height: Space.l),
            SwitchListTile(
              key: const Key('unlock-cad'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.unlockCadTitle),
              subtitle: Text(l.unlockCadDesc),
              value: _cad,
              onChanged: (v) async {
                setState(() => _cad = v);
                await _s.setSendCad(widget.hostId, v);
              },
            ),
          ],
          section(l.unlockNeedsTitle),
          if (widget.os != HostOs.windows) Text(l.unlockNeedsMac, style: t.bodyMedium),
          if (widget.os != HostOs.windows && widget.os != HostOs.macos) const SizedBox(height: Space.s),
          if (widget.os != HostOs.macos) Text(l.unlockNeedsWindows, style: t.bodyMedium),
          const SizedBox(height: Space.s),
          Text(l.unlockNeedsCommon, style: t.bodyMedium),
          const SizedBox(height: Space.l),
          Text(l.unlockSecurityNote, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
        ],
      ),
    );
  }
}
