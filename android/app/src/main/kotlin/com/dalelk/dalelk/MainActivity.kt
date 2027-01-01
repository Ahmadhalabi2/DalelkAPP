package com.dalelk.dalelk

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var backupResult: MethodChannel.Result? = null
    private var backupText: String? = null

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
        MethodChannel(messenger, "dalelk/backup").setMethodCallHandler { call, result ->
            when (call.method) {
                "save" -> ask(
                    SAVE,
                    Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")),
                    result, call.argument<String>("text"),
                )
                // بعض مديري الملفات لا يعرفون نوع json فيخفونه، والمحتوى يُفحص بعد القراءة
                "open" -> ask(OPEN, Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"), result)
                else -> result.notImplemented()
            }
        }
    }

    private fun ask(code: Int, intent: Intent, result: MethodChannel.Result, text: String? = null) {
        backupResult?.success(null)
        backupResult = result
        backupText = text
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), code)
        } catch (e: Exception) {
            backupResult = null
            result.error("picker", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE && requestCode != OPEN) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = backupResult ?: return
        backupResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            result.success(if (requestCode == SAVE) write(uri) else read(uri))
        } catch (e: Exception) {
            result.error("file", e.message, null)
        }
    }

    private fun write(uri: Uri): Boolean {
        contentResolver.openOutputStream(uri, "wt")!!.use { it.write(backupText!!.toByteArray()) }
        return true
    }

    /** نسخة دليلك بضعة كيلوبايتات؛ ما يزيد عن الحد ليس منها. */
    private fun read(uri: Uri): String = contentResolver.openInputStream(uri)!!.use { input ->
        val buffer = ByteArray(MAX_BACKUP)
        var size = 0
        while (size < MAX_BACKUP) {
            val n = input.read(buffer, size, MAX_BACKUP - size)
            if (n < 0) break
            size += n
        }
        String(buffer, 0, size)
    }

    private companion object {
        const val SAVE = 7001
        const val OPEN = 7002
        const val MAX_BACKUP = 2 * 1024 * 1024
    }
}
