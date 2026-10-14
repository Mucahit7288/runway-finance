package com.leita.leita_wallet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

class LeitaWalletWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

            val totalBalance = prefs.getString("flutter.widget_total_balance", "0,00 ₺") ?: "0,00 ₺"
            val dailySpent = prefs.getString("flutter.widget_daily_spent", "0 ₺ / 1.000 ₺") ?: "0 ₺ / 1.000 ₺"
            val monthlySpent = prefs.getString("flutter.widget_monthly_spent", "0 ₺ / 25.000 ₺") ?: "0 ₺ / 25.000 ₺"
            val dailyPercent = try {
                prefs.getInt("flutter.widget_daily_percent", 0)
            } catch (_: Exception) {
                try {
                    prefs.getLong("flutter.widget_daily_percent", 0L).toInt()
                } catch (_: Exception) {
                    0
                }
            }

            val views = RemoteViews(context.packageName, R.layout.leita_wallet_widget)
            views.setTextViewText(R.id.tv_widget_balance, totalBalance)
            views.setTextViewText(R.id.tv_widget_daily, dailySpent)
            views.setTextViewText(R.id.tv_widget_monthly, monthlySpent)
            views.setProgressBar(R.id.pb_widget_progress, 100, dailyPercent.coerceIn(0, 100), false)

            // Open app on click
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
