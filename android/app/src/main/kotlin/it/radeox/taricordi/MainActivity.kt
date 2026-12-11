package it.radeox.taricordi

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL_NAME = "it.radeox.taricordi/alarms"
        const val ALARM_CHANNEL_ID = "taricordi_alarm_channel"
        const val NOTIFICATION_CHANNEL_ID = "taricordi_notification_channel"
        const val ALARM_REQUEST_CODE = 9001
        const val EXTRA_PAYLOAD_JSON = "extra_payload_json"
        const val EXTRA_NOTIFICATION_ID = "extra_notification_id"
        const val EXTRA_FROM_LOCKSCREEN_ALARM = "extra_from_lockscreen_alarm"
        private const val REQ_POST_NOTIFICATIONS = 4001

        @Volatile
        var activeMethodChannel: MethodChannel? = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val fromLockscreenAlarm = intent?.getBooleanExtra(EXTRA_FROM_LOCKSCREEN_ALARM, false) == true
        updateLockscreenDisplay(fromLockscreenAlarm)
        ensureNotificationChannels(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val fromLockscreenAlarm = intent.getBooleanExtra(EXTRA_FROM_LOCKSCREEN_ALARM, false)
        updateLockscreenDisplay(fromLockscreenAlarm)
        dispatchIntentPayloadIfPresent(intent)
    }

    private fun updateLockscreenDisplay(enabled: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(enabled)
            setTurnScreenOn(enabled)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (enabled) {
                window.addFlags(flags)
            } else {
                window.clearFlags(flags)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannels(this)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        activeMethodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleExactAlarm" -> {
                    val triggerAt = call.argument<Number>("triggerAtMillis")?.toLong()
                    val payloadJson = call.argument<String>("payloadJson")
                    if (triggerAt == null || payloadJson == null) {
                        result.error("INVALID_ARGS", "triggerAtMillis and payloadJson required", null)
                        return@setMethodCallHandler
                    }
                    try {
                        scheduleExactAlarm(this, triggerAt, payloadJson)
                        result.success(null)
                    } catch (e: SecurityException) {
                        result.error("EXACT_ALARM_PERMISSION_DENIED", e.message, null)
                    }
                }
                "cancelScheduledAlarm" -> {
                    cancelScheduledAlarm(this)
                    result.success(null)
                }
                "showLockscreenAlarm" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val title = call.argument<String>("title") ?: "Taricordi"
                    val body = call.argument<String>("body") ?: ""
                    val payloadJson = call.argument<String>("payloadJson") ?: "{}"
                    updateLockscreenDisplay(true)
                    showLockscreenAlarmNotification(this, id, title, body, payloadJson)
                    result.success(null)
                }
                "showStandardNotification" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val title = call.argument<String>("title") ?: "Taricordi"
                    val body = call.argument<String>("body") ?: ""
                    val payloadJson = call.argument<String>("payloadJson") ?: "{}"
                    showStandardReminderNotification(this, id, title, body, payloadJson)
                    result.success(null)
                }
                "cancelNotification" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancel(id)
                    updateLockscreenDisplay(false)
                    result.success(null)
                }
                "checkPermissions" -> {
                    result.success(checkPermissionsMap(this))
                }
                "openPermissionSettings" -> {
                    val permission = call.argument<String>("permission") ?: ""
                    openPermissionSettings(permission)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        dispatchIntentPayloadIfPresent(intent)
    }

    override fun onDestroy() {
        activeMethodChannel = null
        super.onDestroy()
    }

    private fun dispatchIntentPayloadIfPresent(intent: Intent?) {
        val payloadJson = intent?.getStringExtra(EXTRA_PAYLOAD_JSON) ?: return
        activeMethodChannel?.invokeMethod("onAlarmTriggered", mapOf("payloadJson" to payloadJson))
    }

    private fun openPermissionSettings(permission: String) {
        when (permission) {
            "notifications" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ActivityCompat.requestPermissions(
                        this,
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        REQ_POST_NOTIFICATIONS
                    )
                } else {
                    val i = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    startActivity(i)
                }
            }
            "exactAlarms" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val i = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                        .setData(Uri.parse("package:$packageName"))
                    startActivity(i)
                }
            }
            "fullScreenIntent" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    val i = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                        .setData(Uri.parse("package:$packageName"))
                    startActivity(i)
                }
            }
            "batteryOptimization" -> {
                val i = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(Uri.parse("package:$packageName"))
                startActivity(i)
            }
        }
    }

    private fun checkPermissionsMap(context: Context): Map<String, Boolean> {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager

        val notificationsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            nm.areNotificationsEnabled()
        }

        val exactAlarmsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.canScheduleExactAlarms()
        } else {
            true
        }

        val fullScreenIntentGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            nm.canUseFullScreenIntent()
        } else {
            true
        }

        val batteryOptimizationIgnored = pm.isIgnoringBatteryOptimizations(context.packageName)

        return mapOf(
            "notificationsGranted" to notificationsGranted,
            "exactAlarmsGranted" to exactAlarmsGranted,
            "fullScreenIntentGranted" to fullScreenIntentGranted,
            "batteryOptimizationIgnored" to batteryOptimizationIgnored
        )
    }

    private fun ensureNotificationChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val alarmChannel = NotificationChannel(
            ALARM_CHANNEL_ID,
            "Taricordi Alarms",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Full-screen medication reminder alarms"
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setSound(
                alarmSound,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
        }

        val standardChannel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            "Taricordi Reminders",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Standard medication reminder notifications"
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }

        nm.createNotificationChannel(alarmChannel)
        nm.createNotificationChannel(standardChannel)
    }

    private fun scheduleExactAlarm(context: Context, triggerAtMillis: Long, payloadJson: String) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
            throw SecurityException("SCHEDULE_EXACT_ALARM not granted")
        }

        val intent = Intent(context, TaricordiAlarmReceiver::class.java).apply {
            action = TaricordiAlarmReceiver.ACTION_ALARM_TRIGGERED
            putExtra(EXTRA_PAYLOAD_JSON, payloadJson)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = Intent(context, MainActivity::class.java)
        val showPi = PendingIntent.getActivity(
            context,
            ALARM_REQUEST_CODE + 1,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAtMillis, showPi), pi)
    }

    private fun cancelScheduledAlarm(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, TaricordiAlarmReceiver::class.java).apply {
            action = TaricordiAlarmReceiver.ACTION_ALARM_TRIGGERED
        }
        val pi = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
    }

    private fun showLockscreenAlarmNotification(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
        payloadJson: String
    ) {
        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_PAYLOAD_JSON, payloadJson)
            putExtra(EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(EXTRA_FROM_LOCKSCREEN_ALARM, true)
        }
        val fullScreenPi = PendingIntent.getActivity(
            context,
            notificationId,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val deletePi = buildActionPendingIntent(
            context,
            TaricordiAlarmReceiver.ACTION_DISMISS,
            notificationId,
            payloadJson,
            notificationId * 10 + 4
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, ALARM_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_taricordi)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setFullScreenIntent(fullScreenPi, true)
            .setDeleteIntent(deletePi)
            .setAutoCancel(false)
            .build()

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notificationId, notification)
    }

    private fun showStandardReminderNotification(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
        payloadJson: String
    ) {
        val confirmPi = buildActionPendingIntent(
            context,
            TaricordiAlarmReceiver.ACTION_CONFIRM,
            notificationId,
            payloadJson,
            notificationId * 10 + 1
        )
        val skipPi = buildActionPendingIntent(
            context,
            TaricordiAlarmReceiver.ACTION_SKIP,
            notificationId,
            payloadJson,
            notificationId * 10 + 2
        )
        val delayPi = buildActionPendingIntent(
            context,
            TaricordiAlarmReceiver.ACTION_DELAY,
            notificationId,
            payloadJson,
            notificationId * 10 + 3
        )
        val deletePi = buildActionPendingIntent(
            context,
            TaricordiAlarmReceiver.ACTION_DISMISS,
            notificationId,
            payloadJson,
            notificationId * 10 + 4
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, NOTIFICATION_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_taricordi)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(Notification.Action.Builder(null, "Confirm", confirmPi).build())
            .addAction(Notification.Action.Builder(null, "Skip", skipPi).build())
            .addAction(Notification.Action.Builder(null, "Delay", delayPi).build())
            .setDeleteIntent(deletePi)
            .setAutoCancel(true)
            .build()

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notificationId, notification)
    }

    private fun buildActionPendingIntent(
        context: Context,
        action: String,
        notificationId: Int,
        payloadJson: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, TaricordiAlarmReceiver::class.java).apply {
            this.action = action
            putExtra(EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(EXTRA_PAYLOAD_JSON, payloadJson)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
