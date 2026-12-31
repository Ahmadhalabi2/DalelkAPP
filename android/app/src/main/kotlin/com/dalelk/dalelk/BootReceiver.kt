package com.dalelk.dalelk

import android.content.Context
import android.content.Intent
import android.util.Log
import com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.json.JSONArray
import org.json.JSONObject

/**
 * الإضافة تعيد جدولة كل المحفوظ بعد الإقلاع، وما فات وقته يطلقه أندرويد فوراً،
 * فيصل "أذان الفجر الآن" ظهراً لمن كان هاتفه مطفأً. هنا نحذف الفائت ونقدّم المتكرر لموعده القادم.
 */
class BootReceiver : ScheduledNotificationBootReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            dropMissed(context)
        } catch (e: Exception) {
            Log.e("BootReceiver", "Could not prune missed notifications", e)
        }
        super.onReceive(context, intent)
    }

    private fun dropMissed(context: Context) {
        val name = "scheduled_notifications" // الملف والمفتاح كما في الإضافة
        val prefs = context.getSharedPreferences(name, Context.MODE_PRIVATE)
        val all = JSONArray(prefs.getString(name, null) ?: return)
        val kept = JSONArray()
        for (i in 0 until all.length()) {
            val n = all.getJSONObject(i)
            if (moveToFuture(n)) kept.put(n)
        }
        prefs.edit().putString(name, kept.toString()).commit()
    }

    private fun moveToFuture(n: JSONObject): Boolean {
        val zone = ZoneId.of(n.optString("timeZoneName").ifEmpty { return true })
        val now = ZonedDateTime.now(zone)
        var at = LocalDateTime.parse(n.getString("scheduledDateTime")).atZone(zone)
        if (at.isAfter(now.minusMinutes(10))) return true // فات للتو: ما زال مفيداً
        val repeat = n.optString("matchDateTimeComponents")
        if (repeat.isEmpty()) return false
        val step = if (repeat.contains("week", ignoreCase = true)) 7L else 1L
        while (!at.isAfter(now)) at = at.plusDays(step)
        n.put("scheduledDateTime", at.toLocalDateTime().toString())
        return true
    }
}
