// SPDX-License-Identifier: AGPL-3.0-only
// 連線畫面的「解鎖」（第三階段補充 §9.6）：兩段式，App 偵測不到電腦有沒有鎖，所以要使用者看過畫面再送。
//  1. 叫醒：送一下 Shift（不會打出字）；Windows 若選了「先送 Ctrl+Alt+Del」就改送它（電腦沒鎖時只會開安全選項畫面）。
//  2. 問「電腦畫面是登入畫面嗎？」，面板只佔下面一小塊，看得到遠端畫面。
//  3. 是 → 驗證（指紋／臉／手機 PIN）→ 逐鍵送密碼＋Enter。
// 驗證取消或失敗什麼鍵都不送；同一台送完 5 秒內不能再送（連按會累積密碼錯誤次數）。
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../remote_input.dart';
import '../unlock.dart';
import 'tokens.dart';
import 'viewer_shell.dart';

final Map<String, DateTime> _lastSent = {};
const unlockCooldown = Duration(seconds: 5);

/// 測試用：清掉冷卻紀錄。
void resetUnlockCooldown() => _lastSent.clear();

Future<void> runUnlock(
  BuildContext context, {
  required UnlockSettings settings,
  required String hostId,
  required HostOs? os,
  required ViewerShellState shell,
  required Future<bool> Function() stillValid,
}) async {
  final l = L10n.of(context);
  final messenger = ScaffoldMessenger.of(context);
  void say(String s) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating, margin: shell.snackMargin()));
  }

  final last = _lastSent[hostId];
  if (last != null && DateTime.now().difference(last) < unlockCooldown) return say(l.unlockCooldown);
  if (shell.unlocking) return;
  if (!await stillValid()) return say(l.unlockNotReady);

  // 1. 叫醒
  final cad = os == HostOs.windows && await settings.sendCad(hostId);
  await shell.sendCombo(cad ? const KeyCombo('Delete', [Mod.ctrl, Mod.alt]) : const KeyCombo('ShiftLeft'));
  if (!context.mounted) return;

  // 2. 確認是登入畫面
  final go = await showModalBottomSheet<bool>(
    context: context,
    barrierColor: Colors.black26,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(l.unlockConfirmTitle, style: Theme.of(context).textTheme.titleLarge)),
            const SizedBox(height: Space.s),
            Text(l.unlockConfirmBody),
            const SizedBox(height: Space.l),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.actionCancel)),
                  FilledButton.icon(
                    key: const Key('unlock-go'),
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.lock_open_rounded),
                    label: Text(l.unlockConfirmGo),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (go != true || !context.mounted) return;

  // 3. 驗證後讀密碼
  String? pw;
  try {
    pw = await settings.read(hostId);
  } on UnlockAuthException {
    return say(l.unlockAuthCancelled);
  } on UnlockNoScreenLockException {
    return say(l.unlockScreenLockRemoved);
  } on UnlockAuthErrorException catch (e) {
    return say(l.unlockAuthFailed(e.reason));
  } on UnlockStorageException catch (e) {
    return say(l.unlockReadFailed(e.reason));
  } catch (_) {
    return say(l.unlockAuthCancelled);
  }
  if (pw == null) return say(l.unlockMissing);
  if (!context.mounted) return;

  _lastSent[hostId] = DateTime.now();
  final ok = await shell.typePassword(pw, stillValid: stillValid);
  pw = null;
  _lastSent[hostId] = DateTime.now();
  say(ok ? l.unlockSent : l.unlockStopped);
}
