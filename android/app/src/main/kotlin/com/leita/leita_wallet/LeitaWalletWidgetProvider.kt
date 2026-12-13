package com.leita.leita_wallet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.os.Build
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.widget.RemoteViews
import org.json.JSONArray
import kotlin.math.max
import kotlin.math.roundToInt

class LeitaWalletWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    private data class AccountSegment(
        val name: String,
        val balance: Double,
        val colorInt: Int
    )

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

        private fun parseSegments(rawJson: String?): List<AccountSegment> {
            if (rawJson.isNullOrBlank()) return emptyList()
            return try {
                val arr = JSONArray(rawJson)
                val list = mutableListOf<AccountSegment>()
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val name = obj.optString("name", "").trim()
                    val balance = obj.optDouble("balance", 0.0)
                    val colorHex = obj.optString("color", "#10B981")
                    if (name.isEmpty() || balance <= 0.0) continue
                    val colorInt = try {
                        Color.parseColor(colorHex)
                    } catch (_: Exception) {
                        Color.parseColor("#10B981")
                    }
                    list.add(AccountSegment(name = name, balance = balance, colorInt = colorInt))
                }
                list
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun shortAccountLabel(name: String): String {
            val cleaned = name
                .replace(" Hesabı", "", ignoreCase = true)
                .replace(" Bankası", "", ignoreCase = true)
                .replace(" Bankasi", "", ignoreCase = true)
                .replace(" Kredi Kartı", "", ignoreCase = true)
                .replace(" Türk", "", ignoreCase = true)
                .trim()
            val candidate = if (cleaned.isNotEmpty()) cleaned else name
            return if (candidate.length > 10) candidate.substring(0, 10) else candidate
        }

        private fun buildSegmentsBitmap(segments: List<AccountSegment>): Bitmap {
            val width = 640
            val height = 16
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)

            val clipPath = Path().apply {
                addRoundRect(
                    RectF(0f, 0f, width.toFloat(), height.toFloat()),
                    height / 2f,
                    height / 2f,
                    Path.Direction.CW
                )
            }
            canvas.clipPath(clipPath)

            val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#1E293B")
            }
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), trackPaint)

            if (segments.isEmpty()) return bitmap

            val total = segments.sumOf { it.balance }
            if (total <= 0.0) return bitmap

            val visible = segments.take(6)
            val gapPx = if (visible.size > 1) 4f else 0f
            val totalGap = gapPx * (visible.size - 1)
            val usableWidth = max(1f, width.toFloat() - totalGap)
            val minSegWidth = if (visible.size <= 4) 24f else 16f

            val rawWidths = visible.map { (it.balance / total).toFloat() * usableWidth }
            val adjusted = rawWidths.map { max(it, minSegWidth) }
            val adjustedSum = adjusted.sum()
            val scale = if (adjustedSum > usableWidth) usableWidth / adjustedSum else 1f

            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            var cursor = 0f
            for (i in visible.indices) {
                paint.color = visible[i].colorInt
                val segWidth = if (i == visible.lastIndex) {
                    max(4f, width.toFloat() - cursor)
                } else {
                    adjusted[i] * scale
                }
                canvas.drawRect(cursor, 0f, cursor + segWidth, height.toFloat(), paint)
                cursor += segWidth + gapPx
            }
            return bitmap
        }

        private fun buildLegendText(segments: List<AccountSegment>): CharSequence {
            if (segments.isEmpty()) return "Hesap ekleyerek varlık dağılımını görün"
            val total = segments.sumOf { it.balance }
            if (total <= 0.0) return "Hesap ekleyerek varlık dağılımını görün"

            val builder = SpannableStringBuilder()
            val maxItems = 3
            val shown = segments.take(maxItems)
            val labelColor = Color.parseColor("#CBD5E1")
            val pctColor = Color.parseColor("#94A3B8")

            shown.forEachIndexed { index, seg ->
                if (index > 0) {
                    builder.append("   ")
                }
                val dotStart = builder.length
                builder.append("● ")
                builder.setSpan(
                    ForegroundColorSpan(seg.colorInt),
                    dotStart,
                    builder.length,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                )

                val nameStart = builder.length
                builder.append(shortAccountLabel(seg.name))
                builder.setSpan(
                    ForegroundColorSpan(labelColor),
                    nameStart,
                    builder.length,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                )

                val pct = max(1, ((seg.balance / total) * 100.0).roundToInt())
                val pctStart = builder.length
                builder.append(" %$pct")
                builder.setSpan(
                    ForegroundColorSpan(pctColor),
                    pctStart,
                    builder.length,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                )
            }

            if (segments.size > maxItems) {
                val extraStart = builder.length
                builder.append("  +${segments.size - maxItems}")
                builder.setSpan(
                    ForegroundColorSpan(pctColor),
                    extraStart,
                    builder.length,
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                )
            }
            return builder
        }

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val totalBalance = prefs.getString("flutter.widget_total_balance", "0,00 ₺") ?: "0,00 ₺"
            val segments = parseSegments(prefs.getString("flutter.widget_account_segments", null))

            val views = RemoteViews(context.packageName, R.layout.leita_wallet_widget)
            views.setTextViewText(R.id.tv_widget_balance, totalBalance)
            views.setImageViewBitmap(R.id.iv_widget_segments_bar, buildSegmentsBitmap(segments))
            views.setTextViewText(R.id.tv_widget_legend, buildLegendText(segments))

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
