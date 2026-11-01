package com.bynalab.hafiz_test

import android.app.UiModeManager
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hafiz_pro/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceTraits" -> result.success(
                        mapOf(
                            "isTelevision" to isTelevision(),
                            "hasMicrophone" to packageManager.hasSystemFeature(
                                PackageManager.FEATURE_MICROPHONE
                            ),
                            "hasTouchscreen" to packageManager.hasSystemFeature(
                                PackageManager.FEATURE_TOUCHSCREEN
                            ),
                        )
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun isTelevision(): Boolean {
        val uiMode = getSystemService(Context.UI_MODE_SERVICE) as? UiModeManager
        if (uiMode?.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION) return true
        return packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
    }
}
