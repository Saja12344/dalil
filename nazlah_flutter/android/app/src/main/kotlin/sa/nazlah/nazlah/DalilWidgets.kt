package sa.nazlah.nazlah

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Dalil home-screen widgets. The Flutter app writes the (already localised)
 * label, title and subtitle for each widget; these providers only draw them.
 */
abstract class DalilWidget(private val key: String) : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dalil_widget).apply {
                setTextViewText(R.id.widget_label, widgetData.getString("${key}_label", null) ?: context.getString(R.string.app_name_dalil))
                setTextViewText(R.id.widget_title, widgetData.getString("${key}_title", null) ?: context.getString(R.string.widget_open_app))
                setTextViewText(R.id.widget_sub, widgetData.getString("${key}_sub", null) ?: "")
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("dalil://widget/$key")),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class NearestWidget : DalilWidget("nearest")

class DiscoverWidget : DalilWidget("discover")

class TopRatedWidget : DalilWidget("top")
