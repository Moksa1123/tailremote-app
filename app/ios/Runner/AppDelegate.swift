// SPDX-License-Identifier: AGPL-3.0-only
import Flutter
import LocalAuthentication
import Security
import GameController
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let vault = UnlockVault()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UnlockVault.clearIfFreshInstall()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MoksaRemoteNative") else { return }
    let messenger = registrar.messenger()

    // 一鍵解鎖的登入密碼（UnlockVault.swift）
    FlutterMethodChannel(name: "remogate/vault", binaryMessenger: messenger)
      .setMethodCallHandler { [vault] call, result in vault.handle(call, result: result) }

    // 連線畫面：有沒有接實體鍵盤。secure／exclude 是 Android 專用，iOS 回 false。
    FlutterMethodChannel(name: "remogate/device", binaryMessenger: messenger).setMethodCallHandler { call, result in
      switch call.method {
      case "hasKeyboard": result(GCKeyboard.coalesced != nil)
      case "secure", "exclude": result(false)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// 連線畫面在螢幕邊緣常常要拖曳（觸控板、滑鼠盤）：底部 Home 指示條要滑兩次才回主畫面，避免誤觸。
class MoksaViewController: FlutterViewController {
  override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .bottom }
}

/// 一鍵解鎖的登入密碼保管（iOS）。介面跟 Android 的 UnlockVault.kt 一樣（channel remogate/vault）。
///
/// - 存在鑰匙圈：kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly ＋ .userPresence。
///   每次讀取由系統跳 Face ID／Touch ID，不行可改輸入 iPhone 密碼；不進 iCloud 鑰匙圈、不跟備份到新手機；
///   拿掉 iPhone 密碼時系統會刪掉這些項目。
/// - 寫入本身不會跳驗證，所以先用 LAContext 驗證一次（跟 Android 一樣：存之前確認是本人）。
/// - 錯誤碼：NO_SCREEN_LOCK（只在操作前 canEvaluatePolicy 得到 passcodeNotSet 時）、AUTH（取消）、
///   AUTH_ERROR（其他驗證錯誤，資料不動）、INVALIDATED（有記號但鑰匙圈沒資料）、ERROR（其他，訊息是 OSStatus）。
/// - 移除 App 後鑰匙圈資料還在：第一次啟動時 [clearIfFreshInstall] 全部刪掉。
final class UnlockVault: NSObject {
  static let service = "moksa_remote_unlock"
  private static let installKey = "moksa.unlock.installed"

  /// 這次安裝第一次啟動：清掉上一次安裝留下的鑰匙圈項目（UserDefaults 會跟著移除 App 清掉，鑰匙圈不會）。
  static func clearIfFreshInstall() {
    let d = UserDefaults.standard
    if d.bool(forKey: installKey) { return }
    SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrService: service] as CFDictionary)
    d.set(true, forKey: installKey)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any], let id = args["id"] as? String else {
      return result(FlutterError(code: "ERROR", message: "missing id", details: nil))
    }
    let title = (args["title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "Moksa Remote"
    switch call.method {
    case "write": write(id: id, pw: args["pw"] as? String ?? "", reason: title, result: result)
    case "read": read(id: id, reason: title, result: result)
    case "delete":
      SecItemDelete(query(id) as CFDictionary)
      result(nil)
    default: result(FlutterMethodNotImplemented)
    }
  }

  private func query(_ id: String) -> [CFString: Any] {
    [kSecClass: kSecClassGenericPassword, kSecAttrService: Self.service, kSecAttrAccount: id]
  }

  /// 操作前檢查：沒設 iPhone 密碼＝NO_SCREEN_LOCK。其他無法驗證的情況交給後面的驗證回報。
  private func passcodeMissing() -> Bool {
    var err: NSError?
    if LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) { return false }
    return (err as? LAError)?.code == .passcodeNotSet
  }

  private func write(id: String, pw: String, reason: String, result: @escaping FlutterResult) {
    if passcodeMissing() {
      return result(FlutterError(code: "NO_SCREEN_LOCK", message: "device has no passcode", details: nil))
    }
    let ctx = LAContext()
    ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { ok, error in
      DispatchQueue.main.async {
        guard ok else { return result(Self.authError(error)) }
        guard let access = SecAccessControlCreateWithFlags(
          nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .userPresence, nil)
        else { return result(FlutterError(code: "ERROR", message: "access control", details: nil)) }
        SecItemDelete(self.query(id) as CFDictionary)
        var add = self.query(id)
        add[kSecValueData] = Data(pw.utf8)
        add[kSecAttrAccessControl] = access
        // 剛驗證過，寫入不用再跳一次
        add[kSecUseAuthenticationContext] = ctx
        let status = SecItemAdd(add as CFDictionary, nil)
        if status == errSecSuccess { return result(true) }
        result(FlutterError(code: "ERROR", message: "SecItemAdd \(status)", details: nil))
      }
    }
  }

  private func read(id: String, reason: String, result: @escaping FlutterResult) {
    if passcodeMissing() {
      return result(FlutterError(code: "NO_SCREEN_LOCK", message: "device has no passcode", details: nil))
    }
    let ctx = LAContext()
    ctx.localizedReason = reason
    var q = query(id)
    q[kSecReturnData] = true
    q[kSecMatchLimit] = kSecMatchLimitOne
    q[kSecUseAuthenticationContext] = ctx
    // 鑰匙圈讀取會等使用者驗證，放到背景執行
    DispatchQueue.global(qos: .userInitiated).async {
      var out: CFTypeRef?
      let status = SecItemCopyMatching(q as CFDictionary, &out)
      DispatchQueue.main.async {
        switch status {
        case errSecSuccess:
          guard let data = out as? Data, let s = String(data: data, encoding: .utf8) else {
            return result(FlutterError(code: "ERROR", message: "bad data", details: nil))
          }
          result(s)
        case errSecItemNotFound:
          result(FlutterError(code: "INVALIDATED", message: "item not found", details: nil))
        case errSecUserCanceled:
          result(FlutterError(code: "AUTH", message: "cancelled", details: nil))
        case errSecAuthFailed, errSecInteractionNotAllowed:
          // 驗證失敗、被鎖住：密碼不能動
          result(FlutterError(code: "AUTH_ERROR", message: "OSStatus \(status)", details: nil))
        default:
          result(FlutterError(code: "ERROR", message: "OSStatus \(status)", details: nil))
        }
      }
    }
  }

  private static func authError(_ error: Error?) -> FlutterError {
    let e = error as? LAError
    switch e?.code {
    case .userCancel, .appCancel, .systemCancel, .userFallback:
      return FlutterError(code: "AUTH", message: "cancelled", details: nil)
    case .passcodeNotSet:
      return FlutterError(code: "NO_SCREEN_LOCK", message: "device has no passcode", details: nil)
    default:
      return FlutterError(code: "AUTH_ERROR", message: "[\(e?.code.rawValue ?? -1)] \(error?.localizedDescription ?? "")", details: nil)
    }
  }
}
