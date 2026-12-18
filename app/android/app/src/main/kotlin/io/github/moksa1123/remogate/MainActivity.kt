// SPDX-License-Identifier: AGPL-3.0-only
package io.github.moksa1123.remogate

import android.content.res.Configuration
import android.graphics.Rect
import android.os.Build
import android.view.WindowManager
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * DNS 救援模式：讓 App 內的 WebView 走 App 自己在 127.0.0.1 開的 CONNECT 代理。
 * 代理用 MagicDNS 找主機 IP，TLS 仍是 WebView 與主機之間端到端（憑證照常驗證）。
 * 只影響這個 App 的 WebView，不改系統或其他 App 的網路設定。
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "remogate/webview_proxy").setMethodCallHandler { call, result ->
            if (!WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
                result.success(false)
                return@setMethodCallHandler
            }
            val executor = { r: Runnable -> r.run() }
            when (call.method) {
                "set" -> {
                    val port = call.argument<Int>("port") ?: return@setMethodCallHandler result.error("arg", "port", null)
                    val config = ProxyConfig.Builder()
                        .addProxyRule("127.0.0.1:$port")
                        .build()
                    ProxyController.getInstance().setProxyOverride(config, executor) { result.success(true) }
                }
                "clear" -> ProxyController.getInstance().clearProxyOverride(executor) { result.success(true) }
                else -> result.notImplemented()
            }
        }
        // 一鍵解鎖的登入密碼（UnlockVault.kt）。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "remogate/vault").setMethodCallHandler(UnlockVault(this))
        // 連線畫面：有沒有接實體鍵盤（決定鍵盤列預設開關）、把手的返回手勢排除區（Android 10+）。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "remogate/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasKeyboard" -> result.success(resources.configuration.keyboard == Configuration.KEYBOARD_QWERTY)
                // 登入密碼設定頁：最近使用的 App 畫面與截圖都拍不到（第三階段補充 §9.6-4）。
                "secure" -> {
                    if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                "exclude" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return@setMethodCallHandler result.success(false)
                    val d = resources.displayMetrics.density
                    val rects = (call.arguments as? List<*>).orEmpty().mapNotNull { r ->
                        val v = (r as? List<*>)?.map { (it as Number).toDouble() } ?: return@mapNotNull null
                        Rect((v[0] * d).toInt(), (v[1] * d).toInt(), (v[2] * d).toInt(), (v[3] * d).toInt())
                    }
                    window.decorView.systemGestureExclusionRects = rects
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
