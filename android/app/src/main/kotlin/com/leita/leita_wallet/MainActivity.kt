package com.leita.leita_wallet

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.provider.Telephony
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.leitawallet/native_bridge"
    private var methodChannel: MethodChannel? = null
    private var smsReceiver: BroadcastReceiver? = null
    private var bankNotificationReceiver: BroadcastReceiver? = null
    private var pendingWidgetAction: String? = null
    private var pendingSharedContent: Map<String, String>? = null
    private var soundPool: SoundPool? = null
    private val soundMap = mutableMapOf<String, Int>()

    private fun initSoundPool() {
        try {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val pool = SoundPool.Builder()
                .setMaxStreams(4)
                .setAudioAttributes(attrs)
                .build()
            soundMap.clear()
            soundMap["tap"] = pool.load(this, R.raw.sfx_tap, 1)
            soundMap["tab"] = pool.load(this, R.raw.sfx_tab, 1)
            soundMap["income"] = pool.load(this, R.raw.sfx_income, 1)
            soundMap["expense"] = pool.load(this, R.raw.sfx_expense, 1)
            soundMap["transfer"] = pool.load(this, R.raw.sfx_transfer, 1)
            soundMap["success"] = pool.load(this, R.raw.sfx_success, 1)
            soundMap["unlock"] = pool.load(this, R.raw.sfx_unlock, 1)
            soundMap["voice_start"] = pool.load(this, R.raw.sfx_voice_start, 1)
            soundMap["warning"] = pool.load(this, R.raw.sfx_warning, 1)
            soundMap["delete"] = pool.load(this, R.raw.sfx_delete, 1)
            soundPool = pool
        } catch (_: Exception) {
            soundPool = null
        }
    }

    private fun playUiSound(effect: String?, volume: Float) {
        try {
            if (effect.isNullOrEmpty()) return
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            if (!prefs.getBoolean("flutter.ui_sounds_enabled", true)) return
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return
            }
            val soundId = soundMap[effect] ?: return
            val clampedVol = volume.coerceIn(0f, 1f)
            soundPool?.play(soundId, clampedVol, clampedVol, 1, 0, 1.0f)
        } catch (_: Exception) {}
    }

    private fun extractWidgetAction(intent: Intent?): String? {
        val action = intent?.getStringExtra("widget_action")?.trim()
        intent?.removeExtra("widget_action")
        return if (!action.isNullOrEmpty() && action != "open_home") action else null
    }

    private fun applyScreenSecurity(enabled: Boolean) {
        runOnUiThread {
            try {
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
            } catch (_: Exception) {}
        }
    }

    private fun extractSharedContent(intent: Intent?): Map<String, String>? {
        if (intent?.action != Intent.ACTION_SEND) return null
        val mime = intent.type?.lowercase() ?: ""
        return try {
            if (mime == "text/plain") {
                val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
                if (!text.isNullOrEmpty()) {
                    intent.removeExtra(Intent.EXTRA_TEXT)
                    mapOf("type" to "text", "text" to text, "mimeType" to mime)
                } else null
            } else {
                @Suppress("DEPRECATION")
                val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
                if (uri != null) {
                    val resolvedMime = contentResolver.getType(uri) ?: mime
                    val ext = when {
                        resolvedMime.contains("pdf") -> "pdf"
                        resolvedMime.contains("png") -> "png"
                        resolvedMime.contains("webp") -> "webp"
                        else -> "jpg"
                    }
                    val targetFile = File(cacheDir, "shared_receipt_${System.currentTimeMillis()}.$ext")
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(targetFile).use { output ->
                            input.copyTo(output)
                        }
                    }
                    intent.removeExtra(Intent.EXTRA_STREAM)
                    if (targetFile.exists() && targetFile.length() > 0) {
                        mapOf(
                            "type" to "file",
                            "path" to targetFile.absolutePath,
                            "mimeType" to resolvedMime
                        )
                    } else null
                } else null
            }
        } catch (_: Exception) {
            null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()
        pendingWidgetAction = pendingWidgetAction ?: extractWidgetAction(intent)
        pendingSharedContent = pendingSharedContent ?: extractSharedContent(intent)
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val flagSecureEnabled = prefs.getBoolean("flutter.security_flag_secure", false)
            applyScreenSecurity(flagSecureEnabled)
        } catch (_: Exception) {}

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "showSystemNotification" -> {
                    val title = call.argument<String>("title") ?: "LeitaWalleT"
                    val body = call.argument<String>("body") ?: ""
                    showNotification(title, body)
                    result.success(true)
                }
                "updateHomeWidget" -> {
                    updateWidgets()
                    result.success(true)
                }
                "playUiSound" -> {
                    val effect = call.argument<String>("effect")
                    val volume = (call.argument<Double>("volume") ?: 0.65).toFloat()
                    playUiSound(effect, volume)
                    result.success(true)
                }
                "getInitialWidgetAction" -> {
                    val action = pendingWidgetAction
                    pendingWidgetAction = null
                    result.success(action)
                }
                "getInitialSharedContent" -> {
                    val shared = pendingSharedContent
                    pendingSharedContent = null
                    result.success(shared)
                }
                "setScreenSecurity" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    applyScreenSecurity(enabled)
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        prefs.edit().putBoolean("flutter.security_flag_secure", enabled).apply()
                    } catch (_: Exception) {}
                    result.success(true)
                }
                "getClipboardTimestamp" -> {
                    try {
                        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                        val ts = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            clipboard.primaryClipDescription?.timestamp ?: 0L
                        } else {
                            0L
                        }
                        result.success(ts)
                    } catch (e: Exception) {
                        result.success(0L)
                    }
                }
                "isNotificationListenerEnabled" -> {
                    result.success(isNotificationListenerEnabled())
                }
                "openNotificationListenerSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        registerSmsReceiver()
        registerBankNotificationReceiver()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractWidgetAction(intent)
        if (action != null) {
            if (methodChannel != null) {
                methodChannel?.invokeMethod("onWidgetAction", action)
            } else {
                pendingWidgetAction = action
            }
        }
        val shared = extractSharedContent(intent)
        if (shared != null) {
            if (methodChannel != null) {
                methodChannel?.invokeMethod("onSharedContent", shared)
            } else {
                pendingSharedContent = shared
            }
        }
    }

    private fun showNotification(title: String, body: String) {
        try {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = "leita_wallet_alerts"

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    channelId,
                    "LeitaWalleT Bildirimleri",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply {
                    description = "Harcama limitleri ve finansal bildirimler"
                }
                notificationManager.createNotificationChannel(channel)
            }

            val intent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            val notificationBuilder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                android.app.Notification.Builder(this, channelId)
            } else {
                @Suppress("DEPRECATION")
                android.app.Notification.Builder(this)
            }.apply {
                setContentTitle(title)
                setContentText(body)
                setSmallIcon(R.drawable.ic_stat_leita)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    setColor(0xFF006D43.toInt())
                }
                setContentIntent(pendingIntent)
                setAutoCancel(true)
            }
            val builder = notificationBuilder.build()

            notificationManager.notify((System.currentTimeMillis() % 10000).toInt(), builder)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun updateWidgets() {
        try {
            val appWidgetManager = AppWidgetManager.getInstance(applicationContext)
            val componentName = ComponentName(applicationContext, LeitaWalletWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
            if (appWidgetIds.isNotEmpty()) {
                val intent = Intent(applicationContext, LeitaWalletWidgetProvider::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, appWidgetIds)
                }
                applicationContext.sendBroadcast(intent)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun registerSmsReceiver() {
        try {
            val filter = IntentFilter("android.provider.Telephony.SMS_RECEIVED")
            smsReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (intent?.action == "android.provider.Telephony.SMS_RECEIVED") {
                        try {
                            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
                            val fullMessage = StringBuilder()
                            for (msg in messages) {
                                fullMessage.append(msg.displayMessageBody)
                            }
                            val smsText = fullMessage.toString()
                            if (smsText.isNotEmpty()) {
                                methodChannel?.invokeMethod("onSmsReceived", smsText)
                            }
                        } catch (e: Exception) {
                            e.printStackTrace()
                        }
                    }
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(smsReceiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(smsReceiver, filter)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        return try {
            val enabledListeners = Settings.Secure.getString(
                contentResolver,
                "enabled_notification_listeners"
            )
            enabledListeners?.contains(packageName) == true
        } catch (_: Exception) {
            false
        }
    }

    private fun registerBankNotificationReceiver() {
        try {
            val filter = IntentFilter(BankNotificationListenerService.ACTION_BANK_NOTIFICATION)
            bankNotificationReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (intent?.action == BankNotificationListenerService.ACTION_BANK_NOTIFICATION) {
                        val text = intent.getStringExtra(BankNotificationListenerService.EXTRA_TEXT)
                            ?.trim()
                            .orEmpty()
                        if (text.isNotEmpty()) {
                            try {
                                val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                                prefs.edit().remove("flutter.pending_bank_notification").apply()
                            } catch (_: Exception) {}
                            methodChannel?.invokeMethod("onSmsReceived", text)
                        }
                    }
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(bankNotificationReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(bankNotificationReceiver, filter)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            soundPool?.release()
            soundPool = null
        } catch (_: Exception) {}
        smsReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
        bankNotificationReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }
}
