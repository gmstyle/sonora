package com.gmstyle.sonora

import android.content.Intent
import android.webkit.CookieManager
import android.webkit.WebSettings
import androidx.annotation.Keep
import androidx.core.content.FileProvider
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceFragmentActivity() {
    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        // Refresh cached TV detection with Activity-level configuration before
        // AudioServiceFragmentActivity.onCreate() starts the FlutterEngine.
        AndroidTvDetector.cacheInPreferences(this)
        super.onCreate(savedInstanceState)
        DRAWABLE_IDS
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.gmstyle.sonora/android_tv"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAndroidTv" -> result.success(AndroidTvDetector.isAndroidTv(this))
                "tvDiagnostics" -> result.success(AndroidTvDetector.diagnostics(this))
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.gmstyle.sonora/battery"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openManufacturerBatterySettings" -> {
                    try {
                        OemBatterySettings.open(this)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("BATTERY_SETTINGS", e.message, null)
                    }
                }
                "openBluetoothSettings" -> {
                    try {
                        startActivity(
                            Intent(android.provider.Settings.ACTION_BLUETOOTH_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("BLUETOOTH_SETTINGS", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.gmstyle.sonora/device_abi"
        ).setMethodCallHandler { call, result ->
            if (call.method == "getSupportedAbis") {
                result.success(android.os.Build.SUPPORTED_ABIS.toList())
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.gmstyle.sonora/webview_cookies"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getCookie" -> {
                    val url = call.argument<String>("url")
                    if (url == null) {
                        result.error("INVALID_ARGS", "url is required", null)
                        return@setMethodCallHandler
                    }
                    try {
                        // Flush so httpOnly LOGIN_INFO written mid-redirect is visible.
                        val cm = CookieManager.getInstance()
                        cm.flush()
                        result.success(cm.getCookie(url))
                    } catch (e: Exception) {
                        result.error("COOKIE_ERROR", e.message, null)
                    }
                }
                "clearCookies" -> {
                    try {
                        val cm = CookieManager.getInstance()
                        cm.removeAllCookies {
                            cm.flush()
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        result.error("COOKIE_ERROR", e.message, null)
                    }
                }
                "getDefaultUserAgent" -> {
                    try {
                        result.success(WebSettings.getDefaultUserAgent(this))
                    } catch (e: Exception) {
                        result.error("UA_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.gmstyle.sonora/apk_installer"
        ).setMethodCallHandler { call, result ->
            if (call.method == "installApk") {
                val filePath = call.argument<String>("filePath")
                if (filePath == null) {
                    result.error("INVALID_ARGS", "filePath is required", null)
                    return@setMethodCallHandler
                }
                try {
                    val file = File(filePath)
                    if (!file.exists()) {
                        result.error("FILE_NOT_FOUND", "APK file not found: $filePath", null)
                        return@setMethodCallHandler
                    }
                    val uri = FileProvider.getUriForFile(
                        this,
                        "${applicationContext.packageName}",
                        file
                    )
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("INSTALL_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    companion object {
        @Keep
        @JvmField
        val DRAWABLE_IDS = intArrayOf(
            R.drawable.ic_shuffle,
            R.drawable.ic_repeat,
            R.drawable.ic_favorite,
            R.drawable.ic_favorite_border,
            R.drawable.ic_timer,
        )
    }
}