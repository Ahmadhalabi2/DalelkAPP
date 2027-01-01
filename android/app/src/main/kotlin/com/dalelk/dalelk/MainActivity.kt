package com.dalelk.dalelk

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        EventChannel(messenger, "dalelk/compass").setStreamHandler(Compass(applicationContext))
        // إبقاء الشاشة مضاءة أثناء قراءة المصحف
        MethodChannel(messenger, "dalelk/screen").setMethodCallHandler { call, result ->
            if (call.method == "keepOn") {
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(messenger, "dalelk/widget").setMethodCallHandler { call, result ->
            if (call.method == "update") {
                PrayerWidget.save(applicationContext, call.arguments as String)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
