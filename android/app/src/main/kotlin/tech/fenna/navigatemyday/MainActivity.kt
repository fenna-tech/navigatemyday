package tech.fenna.navigatemyday

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_IDENTITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "signingCertSha1" -> result.success(signingCertSha1())
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * SHA-1 of the certificate this app is signed with, as 40 uppercase hex
     * characters without colons (the form Google's `X-Android-Cert` header
     * expects), or null when it cannot be read.
     */
    @Suppress("DEPRECATION", "PackageManagerGetSignatures")
    private fun signingCertSha1(): String? {
        return try {
            val bytes: ByteArray? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                )
                // The certificates the APK is signed with now (not the rotation history).
                info.signingInfo?.apkContentsSigners?.firstOrNull()?.toByteArray()
            } else {
                val info = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNATURES,
                )
                info.signatures?.firstOrNull()?.toByteArray()
            }
            if (bytes == null) {
                null
            } else {
                MessageDigest.getInstance("SHA-1")
                    .digest(bytes)
                    .joinToString("") { "%02X".format(it) }
            }
        } catch (e: Exception) {
            null
        }
    }

    private companion object {
        const val APP_IDENTITY_CHANNEL = "navigatemyday/app_identity"
    }
}
