package dev.ironix.dreamfloor

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Draws the home screen widget. A widget is a BroadcastReceiver that fills a
 * RemoteViews layout; the text was saved by Flutter through home_widget.
 */
class PortfolioWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.portfolio_widget)
            views.setTextViewText(
                R.id.widget_value,
                widgetData.getString("value", "Dreamfloor")
            )
            views.setTextViewText(
                R.id.widget_change,
                widgetData.getString("change", "Open the app to load")
            )
            // Teal when up, coral when down.
            val isUp = widgetData.getBoolean("isUp", true)
            views.setTextColor(
                R.id.widget_change,
                if (isUp) 0xFF2DE2C4.toInt() else 0xFFFF6B6B.toInt()
            )
            // Tapping the widget opens the app (an Intent).
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
