package com.leita.leita_wallet

import android.app.Notification
import android.content.Context
import android.content.Intent
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class BankNotificationListenerService : NotificationListenerService() {

    companion object {
        const val ACTION_BANK_NOTIFICATION = "com.leita.leita_wallet.BANK_NOTIFICATION_RECEIVED"
        const val EXTRA_TEXT = "extra_text"

        private val BANK_PACKAGE_KEYWORDS = listOf(
            "akbank",
            "garanti",
            "iscep",
            "isbank",
            "ykb",
            "yapikredi",
            "ziraat",
            "finansbank",
            "enpara",
            "papara",
            "vakifbank",
            "halkbank",
            "denizbank",
            "kuveytturk",
            "qnb"
        )

        private val EXPENSE_KEYWORDS = listOf(
            "tl",
            "₺",
            "harcama",
            "kart",
            "ödeme",
            "odeme",
            "işlem",
            "islem"
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName?.lowercase() ?: return
        if (pkg == packageName.lowercase()) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()

        val body = if (bigText.isNotEmpty()) bigText else text
        val combinedText = listOf(title, body).filter { it.isNotEmpty() }.joinToString(" - ").trim()
        if (combinedText.isEmpty()) return

        val lowerText = combinedText.lowercase()
        val hasDigits = combinedText.any { it.isDigit() }
        val isBankPkg = BANK_PACKAGE_KEYWORDS.any { pkg.contains(it) }
        val hasBankOrExpenseText = EXPENSE_KEYWORDS.any { lowerText.contains(it) } && hasDigits

        if (!isBankPkg && !hasBankOrExpenseText) return
        if (!hasDigits) return

        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit().putString("flutter.pending_bank_notification", combinedText).apply()
        } catch (_: Exception) {}

        try {
            val intent = Intent(ACTION_BANK_NOTIFICATION).apply {
                setPackage(packageName)
                putExtra(EXTRA_TEXT, combinedText)
            }
            sendBroadcast(intent)
        } catch (_: Exception) {}
    }
}
