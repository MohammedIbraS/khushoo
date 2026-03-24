package com.mosquesilence.mosque_silence

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            val prayerName = prefs.getString("widget_prayer_name", "-") ?: "-"
            val prayerTime = prefs.getString("widget_prayer_time", "--:--") ?: "--:--"
            val insideMosque = prefs.getBoolean("widget_inside_mosque", false)
            val mosqueName = prefs.getString("widget_mosque_name", "") ?: ""

            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            views.setTextViewText(R.id.widget_prayer_name, prayerName)
            views.setTextViewText(R.id.widget_prayer_time, prayerTime)

            val statusLabel = if (insideMosque) {
                if (mosqueName.isNotEmpty()) "Inside $mosqueName" else "Inside Mosque"
            } else {
                "Outside Mosque"
            }
            views.setTextViewText(R.id.widget_mosque_status, statusLabel)
            views.setInt(R.id.widget_mosque_status, "setTextColor",
                if (insideMosque) 0xFFB2FFD6.toInt() else 0x80FFFFFF.toInt())

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
