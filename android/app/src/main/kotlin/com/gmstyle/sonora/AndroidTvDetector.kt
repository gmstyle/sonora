package com.gmstyle.sonora

import android.app.UiModeManager
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration

/**
 * Shared Android TV / Leanback / remote-only STB detection usable from both
 * [SonoraApplication] (before any FlutterEngine starts) and [MainActivity].
 */
object AndroidTvDetector {
    const val PREFS_NAME = "FlutterSharedPreferences"
    const val PREFS_KEY_IS_ANDROID_TV = "flutter.sonora_native_is_android_tv"

    /**
     * Hybrid STBs / Google TV boxes often omit FEATURE_LEANBACK or report a
     * non-television uiMode while still being remote-only. Combine several
     * signals so Sonora still opens TvShell on those devices.
     */
    fun isAndroidTv(context: Context): Boolean {
        return diagnostics(context)["result"] as Boolean
    }

    fun diagnostics(context: Context): Map<String, Any> {
        val pm = context.packageManager
        val uiModeManager =
            context.getSystemService(Context.UI_MODE_SERVICE) as? UiModeManager
        val uiModeTelevision =
            uiModeManager?.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
        val configTelevision =
            (context.resources.configuration.uiMode and Configuration.UI_MODE_TYPE_MASK) ==
                Configuration.UI_MODE_TYPE_TELEVISION
        val leanback = pm.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
        val leanbackOnly =
            pm.hasSystemFeature(PackageManager.FEATURE_LEANBACK_ONLY)
        val touchscreen = pm.hasSystemFeature(PackageManager.FEATURE_TOUCHSCREEN)
        val faketouch = pm.hasSystemFeature(PackageManager.FEATURE_FAKETOUCH)
        val characteristicsTv = hasTvBuildCharacteristic()
        // Remote-first boxes: no real touchscreen (faketouch alone is OK for
        // "touch-capable remote" shells that still need D-pad UI).
        val remoteOnly = !touchscreen
        val result =
            uiModeTelevision ||
                configTelevision ||
                leanback ||
                leanbackOnly ||
                characteristicsTv ||
                remoteOnly
        return mapOf(
            "uiModeTelevision" to uiModeTelevision,
            "configTelevision" to configTelevision,
            "leanback" to leanback,
            "leanbackOnly" to leanbackOnly,
            "touchscreen" to touchscreen,
            "faketouch" to faketouch,
            "characteristicsTv" to characteristicsTv,
            "remoteOnly" to remoteOnly,
            "result" to result,
            "model" to android.os.Build.MODEL,
            "device" to android.os.Build.DEVICE,
        )
    }

    /**
     * Persists the live detection result into Flutter's SharedPreferences so
     * headless FlutterEngine startups (e.g. AudioService at boot) can read it
     * before [MainActivity.configureFlutterEngine] registers MethodChannels.
     *
     * Always writes both `true` and `false` on every process start so a
     * restored backup cannot leave a stale value across devices.
     */
    fun cacheInPreferences(context: Context): Boolean {
        val isTv = isAndroidTv(context)
        try {
            context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(PREFS_KEY_IS_ANDROID_TV, isTv)
                .apply()
        } catch (_: Exception) {
            // Ignore if storage is temporarily unavailable (e.g. locked state).
        }
        return isTv
    }

    private fun hasTvBuildCharacteristic(): Boolean {
        return try {
            val clazz = Class.forName("android.os.SystemProperties")
            val get = clazz.getMethod(
                "get",
                String::class.java,
                String::class.java,
            )
            val raw = get.invoke(null, "ro.build.characteristics", "") as String
            raw.split(',').any { it.trim().equals("tv", ignoreCase = true) }
        } catch (_: Exception) {
            false
        }
    }
}
