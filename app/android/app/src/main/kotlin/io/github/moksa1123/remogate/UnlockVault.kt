// SPDX-License-Identifier: AGPL-3.0-only
package io.github.moksa1123.remogate

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * 一鍵解鎖的登入密碼保管（第三階段補充 §9）。
 *
 * - 金鑰在 Android Keystore（AES-256-GCM），每次加解密都要使用者驗證（指紋／臉／手機密碼），金鑰拿不出手機。
 * - 驗證視窗用目前的 Activity 叫出來：有些手機（例如 ASUS）用 application context 叫的視窗不會出現，也不回報錯誤。
 * - 密文存在這個 App 的 SharedPreferences（App 不參與備份）。
 *
 * 回給 Dart 的錯誤碼：NO_SCREEN_LOCK、AUTH（取消）、AUTH_ERROR（驗證失敗／被鎖住，資料不動）、INVALIDATED（金鑰作廢或密文對不上，那筆已清掉）、
 * NEED_BIOMETRIC（Android 10 以下沒登記指紋）、UNSUPPORTED（Android 9 以前）、ERROR（其他，message 是原因）。
 * 錯誤訊息裡不會有密碼。
 */
class UnlockVault(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val prefs = activity.getSharedPreferences("moksa_unlock_vault", Context.MODE_PRIVATE)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id") ?: return result.error("ERROR", "missing id", null)
        try {
            when (call.method) {
                "write" -> write(id, call.argument<String>("pw") ?: "", prompt(call), Once(result))
                "read" -> read(id, prompt(call), Once(result))
                "delete" -> {
                    prefs.edit().remove(id).apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: KeyPermanentlyInvalidatedException) {
            result.error("INVALIDATED", "key invalidated", null)
        } catch (e: IllegalStateException) {
            // Android 10 以下：金鑰只能用生物辨識解，手機沒登記指紋時 generateKey 會丟這個。
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) result.error("NEED_BIOMETRIC", "${e.message}", null)
            else result.error("ERROR", "${e.javaClass.simpleName}: ${e.message}", null)
        } catch (e: Exception) {
            result.error("ERROR", "${e.javaClass.simpleName}: ${e.message}", null)
        }
    }

    private data class Prompt(val title: String, val subtitle: String, val cancel: String)

    private fun prompt(call: MethodCall) = Prompt(
        call.argument<String>("title") ?: "",
        call.argument<String>("subtitle") ?: "",
        call.argument<String>("cancel") ?: "Cancel",
    )

    /** MethodChannel.Result 只能回一次。 */
    private class Once(val r: MethodChannel.Result) {
        private var done = false
        fun ok(v: Any?) { if (!done) { done = true; r.success(v) } }
        fun err(code: String, msg: String) { if (!done) { done = true; r.error(code, msg, null) } }
    }

    private fun write(id: String, pw: String, p: Prompt, out: Once) {
        if (!ready(out)) return
        val cipher = Cipher.getInstance(TRANSFORM)
        try {
            cipher.init(Cipher.ENCRYPT_MODE, key())
        } catch (e: KeyPermanentlyInvalidatedException) {
            // 舊金鑰作廢（例如重設過螢幕鎖）：換一把新的再存。所有電腦共用這把金鑰，其他電腦的密文也解不開了，一起清掉
            // （Dart 端讀到 null 會把「已設定」記號拿掉，請使用者重設）。
            keyStore().deleteEntry(ALIAS)
            prefs.edit().clear().commit()
            cipher.init(Cipher.ENCRYPT_MODE, key())
        }
        authenticate(cipher, p, out) { c ->
            val ct = c.doFinal(pw.toByteArray(Charsets.UTF_8))
            val v = b64(c.iv) + ":" + b64(ct)
            if (!prefs.edit().putString(id, v).commit()) throw IllegalStateException("could not save")
            out.ok(true)
        }
    }

    private fun read(id: String, p: Prompt, out: Once) {
        val stored = prefs.getString(id, null) ?: return out.ok(null)
        if (!ready(out)) return
        val parts = stored.split(":")
        if (parts.size != 2 || !keyStore().containsAlias(ALIAS)) return out.err("INVALIDATED", "no key")
        val cipher = Cipher.getInstance(TRANSFORM)
        try {
            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, unb64(parts[0])))
        } catch (e: KeyPermanentlyInvalidatedException) {
            prefs.edit().remove(id).apply()
            return out.err("INVALIDATED", "key invalidated")
        }
        authenticate(cipher, p, out) { c ->
            val plain = try {
                c.doFinal(unb64(parts[1]))
            } catch (e: javax.crypto.AEADBadTagException) {
                // 密文跟現在的金鑰對不上（金鑰換過）：這筆已經沒用了。
                prefs.edit().remove(id).apply()
                return@authenticate out.err("INVALIDATED", "stored data does not match the key")
            }
            out.ok(String(plain, Charsets.UTF_8))
        }
    }

    /** Android 9 以上、手機有螢幕鎖才能用。 */
    private fun ready(out: Once): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            out.err("UNSUPPORTED", "Android 9 or later is required"); return false
        }
        val km = activity.getSystemService(KeyguardManager::class.java)
        if (km == null || !km.isDeviceSecure) {
            out.err("NO_SCREEN_LOCK", "device has no screen lock"); return false
        }
        return true
    }

    private fun authenticate(cipher: Cipher, p: Prompt, out: Once, then: (Cipher) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return out.err("UNSUPPORTED", "Android 9 or later is required")
        val executor = activity.mainExecutor
        val b = BiometricPrompt.Builder(activity).setTitle(p.title)
        if (p.subtitle.isNotEmpty()) b.setSubtitle(p.subtitle)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // 指紋／臉，或手機的 PIN／圖形／密碼都可以（允許手機密碼時不能再加「取消」鈕，系統會自己給）。
            b.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.DEVICE_CREDENTIAL)
        } else {
            b.setNegativeButton(p.cancel, executor) { _, _ -> out.err("AUTH", "cancelled") }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) b.setConfirmationRequired(false)
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) {
                val c = r.cryptoObject?.cipher ?: return out.err("ERROR", "no cipher after authentication")
                try {
                    then(c)
                } catch (e: Exception) {
                    out.err("ERROR", "${e.javaClass.simpleName}: ${e.message}")
                }
            }

            override fun onAuthenticationError(code: Int, msg: CharSequence) {
                // 使用者取消、按返回、系統取消：AUTH；其他（錯太多次被鎖、逾時、硬體）：AUTH_ERROR 帶原因，存的密碼不能動。
                val cancelled = code == BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED ||
                    code == BiometricPrompt.BIOMETRIC_ERROR_CANCELED ||
                    code == 13 // 按了取消鈕（BIOMETRIC_ERROR_NEGATIVE_BUTTON）
                out.err(if (cancelled) "AUTH" else "AUTH_ERROR", "[$code] $msg")
            }
        }
        b.build().authenticate(BiometricPrompt.CryptoObject(cipher), CancellationSignal(), executor, callback)
    }

    private fun keyStore() = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun key(): SecretKey {
        (keyStore().getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setUserAuthenticationRequired(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // 0 秒＝每次使用都要驗證。
            spec.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
        }
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        gen.init(spec.build())
        return gen.generateKey()
    }

    private fun b64(b: ByteArray) = Base64.encodeToString(b, Base64.NO_WRAP)
    private fun unb64(s: String) = Base64.decode(s, Base64.NO_WRAP)

    companion object {
        private const val ALIAS = "moksa_remote_unlock"
        private const val TRANSFORM = "AES/GCM/NoPadding"
    }
}
