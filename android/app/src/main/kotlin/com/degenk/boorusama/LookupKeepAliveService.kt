package com.degenk.boorusama

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Keeps the app's process in the foreground while bulk downloads still look
 * up file links. Those lookups run in Dart, so without this a phone that
 * stops background apps would end an import as soon as the app is left.
 */
class LookupKeepAliveService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val count = intent?.getIntExtra(EXTRA_COUNT, 0) ?: 0
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Getting file links"
        val unit = intent?.getStringExtra(EXTRA_UNIT)
        val notification = buildNotification(count, title, unit)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    private fun buildNotification(count: Int, title: String, unit: String?): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Download preparation",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_launcher_monochrome)
            .setContentTitle(title)
            .setContentText(
                when {
                    unit != null -> "$count $unit"
                    count == 1 -> "1 post waiting"
                    else -> "$count posts waiting"
                },
            )
            .setOngoing(true)
            .setContentIntent(open)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "lookup_keep_alive"
        private const val NOTIFICATION_ID = 7341
        const val EXTRA_COUNT = "count"
        const val EXTRA_TITLE = "title"
        const val EXTRA_UNIT = "unit"
    }
}

class LookupKeepAliveChannel(
    private val context: Context,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "lookup_keep_alive")

    fun register() {
        channel.setMethodCallHandler { call, result ->
            val intent = Intent(context, LookupKeepAliveService::class.java)
            when (call.method) {
                "start" -> {
                    intent.putExtra(
                        LookupKeepAliveService.EXTRA_COUNT,
                        call.argument<Int>("count") ?: 0,
                    )
                    call.argument<String>("title")?.let {
                        intent.putExtra(LookupKeepAliveService.EXTRA_TITLE, it)
                    }
                    call.argument<String>("unit")?.let {
                        intent.putExtra(LookupKeepAliveService.EXTRA_UNIT, it)
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            context.startForegroundService(intent)
                        } else {
                            context.startService(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        // Android refuses foreground starts from the background.
                        Log.w(TAG, "Could not start: ${e.message}")
                        result.success(false)
                    }
                }
                "stop" -> {
                    context.stopService(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        private const val TAG = "LookupKeepAlive"
    }
}
