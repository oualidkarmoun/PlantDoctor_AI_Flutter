package ma.eniad.plant_doctor_ai

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Widget d'écran d'accueil : affiche la dernière analyse enregistrée.
 * Les textes sont préparés côté Flutter (HomeWidgetService) et lus ici.
 */
class PlantDoctorWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val title = widgetData.getString("widget_title", null) ?: "Aucune analyse"
        val details = widgetData.getString("widget_details", null)
            ?: "Analysez une feuille pour la voir ici"
        val color = try {
            Color.parseColor(widgetData.getString("widget_color", null) ?: "#2E7D32")
        } catch (e: IllegalArgumentException) {
            Color.parseColor("#2E7D32")
        }

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.plant_doctor_widget).apply {
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_details, details)
                setInt(R.id.widget_stripe, "setBackgroundColor", color)
                // Toucher le widget ouvre l'application.
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
