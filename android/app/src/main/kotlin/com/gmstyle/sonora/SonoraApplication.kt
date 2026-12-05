package com.gmstyle.sonora

import android.app.Application

/**
 * Caches Android TV detection in FlutterSharedPreferences as soon as the
 * Android process starts — before AudioService or MainActivity can spin up a
 * FlutterEngine and run Dart `main()`.
 */
class SonoraApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        AndroidTvDetector.cacheInPreferences(this)
    }
}
