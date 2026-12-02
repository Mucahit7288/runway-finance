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
        private fun buildActionPendingIntent(
            context: Context,
            requestCode: Int,
            actionKey: String
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = "com.leita.leita_wallet.WIDGET_ACTION_$actionKey"
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("widget_action", actionKey)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            return PendingIntent.getActivity(context, requestCode, intent, flags)
        }

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val totalBalance = prefs.getString("flutter.widget_total_balance", "0,00 ₺") ?: "0,00 ₺"
            val dailySpentRaw = prefs.getString("flutter.widget_daily_spent", "0,00 ₺")
            val dailySpent = if (dailySpentRaw.isNullOrBlank()) "0,00 ₺" else dailySpentRaw
            val dailyPercent = try {
                prefs.getLong("flutter.widget_daily_percent", 0L).toInt()
            } catch (_: ClassCastException) {
                prefs.getInt("flutter.widget_daily_percent", 0)
            }.coerceIn(0, 100)

            val views = RemoteViews(context.packageName, R.layout.leita_wallet_widget)
            views.setTextViewText(R.id.tv_widget_balance, totalBalance)
            views.setTextViewText(R.id.tv_widget_daily_summary, "Bugün: $dailySpent")
            views.setProgressBar(R.id.pb_widget_daily, 100, dailyPercent, false)

            views.setOnClickPendingIntent(
                R.id.widget_balance_area,
                buildActionPendingIntent(context, 100, "open_home")
            )
            views.setOnClickPendingIntent(
                R.id.btn_widget_income,
                buildActionPendingIntent(context, 101, "income")
            )
            views.setOnClickPendingIntent(
                R.id.btn_widget_expense,
                buildActionPendingIntent(context, 102, "expense")
            )
            views.setOnClickPendingIntent(
                R.id.btn_widget_voice_ai,
                buildActionPendingIntent(context, 103, "voice_ai")
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
