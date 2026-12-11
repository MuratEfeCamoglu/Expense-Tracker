package com.example.expense_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

/** Home screen widget: this month's spending and what is left of the budget. */
class MonthWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, views(context))
    }

    companion object {
        private const val PREFS = "month_widget"

        /** Stores the texts the app formatted and redraws every placed widget. */
        fun save(context: Context, title: String, spent: String, budget: String?, over: Boolean) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("title", title)
                .putString("spent", spent)
                .putString("budget", budget)
                .putBoolean("over", over)
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, MonthWidgetProvider::class.java))
            for (id in ids) manager.updateAppWidget(id, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.month_widget)
            views.setTextViewText(
                R.id.widget_title,
                prefs.getString("title", null) ?: context.getString(R.string.month_widget_label),
            )
            views.setTextViewText(R.id.widget_spent, prefs.getString("spent", null) ?: "—")
            val budget = prefs.getString("budget", null)
            if (budget == null) {
                views.setViewVisibility(R.id.widget_budget, View.GONE)
            } else {
                views.setViewVisibility(R.id.widget_budget, View.VISIBLE)
                views.setTextViewText(R.id.widget_budget, budget)
                views.setTextColor(
                    R.id.widget_budget,
                    context.getColor(
                        if (prefs.getBoolean("over", false)) R.color.widget_over else R.color.widget_muted,
                    ),
                )
            }
            val launch = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(
                    context, 0, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            return views
        }
    }
}
