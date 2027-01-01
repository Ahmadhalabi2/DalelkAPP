package com.dalelk.dalelk

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar
import org.json.JSONObject

/**
 * الصلاة القادمة على الشاشة الرئيسية. التطبيق يحسب مواقيت الأيام القادمة ويرسلها عند فتحه،
 * وهنا تُعرض فقط. تتحدّث كل دقيقة ما دام الهاتف مستيقظاً، ولا توقظه.
 */
class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refresh(context)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            TICK, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> refresh(context)
        }
    }

    override fun onDisabled(context: Context) = alarms(context).cancel(tick(context))

    companion object {
        private const val TICK = "com.dalelk.dalelk.WIDGET_TICK"
        private const val STORE = "prayer_widget"
        private val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")
        private val NAME_IDS = intArrayOf(R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4)
        private val TIME_IDS = intArrayOf(R.id.time0, R.id.time1, R.id.time2, R.id.time3, R.id.time4)
        private const val SAFFRON = 0xFFE3A13A.toInt()
        private const val PALE = 0xFFCFE0E0.toInt()

        fun save(context: Context, json: String) {
            context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
                .edit().putString("data", json).apply()
            refresh(context)
        }

        private fun alarms(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        private fun tick(c: Context) = PendingIntent.getBroadcast(
            c, 0, Intent(c, PrayerWidget::class.java).setAction(TICK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        private fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val me = ComponentName(context, PrayerWidget::class.java)
            if (manager.getAppWidgetIds(me).isEmpty()) return
            manager.updateAppWidget(me, build(context))
            val nextMinute = (System.currentTimeMillis() / 60_000 + 1) * 60_000
            val am = alarms(context)
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            if (exact) am.setExact(AlarmManager.RTC, nextMinute, tick(context))
            else am.set(AlarmManager.RTC, nextMinute, tick(context))
        }

        private fun build(context: Context): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.prayer_widget)
            v.setOnClickPendingIntent(
                R.id.root,
                PendingIntent.getActivity(
                    context, 0, Intent(context, MainActivity::class.java)
                        .setAction(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            val raw = context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString("data", null)
            val data = raw?.let { JSONObject(it) }
            val times = data?.getJSONArray("times")
            val now = System.currentTimeMillis()
            val next = (0 until (times?.length() ?: 0)).firstOrNull { times!!.getLong(it) > now }
            if (times == null || next == null) {
                v.setTextViewText(R.id.city, "دليلك")
                v.setTextViewText(R.id.next, if (times == null) "حدّد مدينتك" else "حدّث المواقيت")
                v.setTextViewText(R.id.left, "اضغط لفتح التطبيق")
                v.setTextViewText(R.id.clock, "")
                v.setViewVisibility(R.id.row, View.GONE)
                return v
            }
            v.setViewVisibility(R.id.row, View.VISIBLE)
            v.setTextViewText(R.id.city, data.optString("city").ifEmpty { "دليلك" })
            v.setTextViewText(R.id.next, NAMES[next % 5])
            v.setTextViewText(R.id.clock, clock(times.getLong(next), true))
            v.setTextViewText(R.id.left, remaining(times.getLong(next) - now))
            val day = next - next % 5
            for (i in 0 until 5) {
                val color = if (day + i == next) SAFFRON else PALE
                v.setTextViewText(NAME_IDS[i], NAMES[i])
                v.setTextViewText(TIME_IDS[i], clock(times.getLong(day + i), false))
                v.setTextColor(NAME_IDS[i], color)
                v.setTextColor(TIME_IDS[i], color)
            }
            return v
        }

        private fun ar(text: Any) = text.toString().map {
            if (it in '0'..'9') '\u0660' + (it - '0') else it
        }.joinToString("")

        private fun clock(ms: Long, suffix: Boolean): String {
            val c = Calendar.getInstance().apply { timeInMillis = ms }
            val h = c.get(Calendar.HOUR_OF_DAY)
            val hour = if (h % 12 == 0) 12 else h % 12
            val minute = c.get(Calendar.MINUTE).toString().padStart(2, '0')
            return ar("$hour:$minute") + if (!suffix) "" else if (h < 12) " ص" else " م"
        }

        /** «بعد ساعتين و١٢ دقيقة» */
        private fun remaining(ms: Long): String {
            val minutes = ((ms + 59_999) / 60_000).toInt()
            val parts = listOf(
                count(minutes / 60, "ساعة", "ساعتين", "ساعات"),
                count(minutes % 60, "دقيقة", "دقيقتين", "دقائق"),
            ).filter { it.isNotEmpty() }
            return "بعد " + parts.joinToString(" و")
        }

        private fun count(n: Int, one: String, two: String, few: String) = when (n) {
            0 -> ""
            1 -> one
            2 -> two
            in 3..10 -> "${ar(n)} $few"
            else -> "${ar(n)} $one"
        }
    }
}
