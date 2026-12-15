package it.radeox.taricordi

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

object AlarmHelper {
    private const val PREFS_NAME = "taricordi_alarm_prefs"
    private const val KEY_TRIGGER_AT_MILLIS = "scheduled_trigger_at_millis"
    private const val KEY_PAYLOAD_JSON = "scheduled_payload_json"
    private const val KEY_UPCOMING_ALARMS_JSON = "upcoming_alarms_json"
    private const val KEY_PENDING_ACTIONS = "pending_notification_actions"
    private const val KEY_ACTIVE_NOTIFICATION_ID = "active_notification_id"
    private const val KEY_REMINDER_MODE = "reminder_mode"

    fun ensureNotificationChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val alarmChannel = NotificationChannel(
            MainActivity.ALARM_CHANNEL_ID,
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
            MainActivity.NOTIFICATION_CHANNEL_ID,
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

    fun scheduleExactAlarm(
        context: Context,
        triggerAtMillis: Long,
        payloadJson: String,
        upcomingAlarms: List<ScheduledAlarmEntry>? = null
    ) {
        ensureNotificationChannels(context)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
            throw SecurityException("SCHEDULE_EXACT_ALARM not granted")
        }

        val intent = Intent(context, TaricordiAlarmReceiver::class.java).apply {
            action = TaricordiAlarmReceiver.ACTION_ALARM_TRIGGERED
            putExtra(MainActivity.EXTRA_PAYLOAD_JSON, payloadJson)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            MainActivity.ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = Intent(context, MainActivity::class.java)
        val showPi = PendingIntent.getActivity(
            context,
            MainActivity.ALARM_REQUEST_CODE + 1,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAtMillis, showPi), pi)
        savePersistedAlarm(context, triggerAtMillis, payloadJson)
        saveReminderMode(context, parsePayloadMetadata(payloadJson).reminderMode)
        if (upcomingAlarms != null) {
            saveUpcomingAlarms(context, upcomingAlarms)
        }
    }

    fun cancelScheduledAlarm(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, TaricordiAlarmReceiver::class.java).apply {
            action = TaricordiAlarmReceiver.ACTION_ALARM_TRIGGERED
        }
        val pi = PendingIntent.getBroadcast(
            context,
            MainActivity.ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        clearPersistedAlarm(context)
        clearUpcomingAlarms(context)
    }

    fun saveReminderMode(context: Context, reminderMode: String) {
        val normalized = if (reminderMode == "notification") "notification" else "lockscreenPopup"
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_REMINDER_MODE, normalized).apply()
    }

    fun loadReminderMode(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_REMINDER_MODE, null)
    }

    fun resolveEffectiveReminderMode(persistedMode: String?, payloadMode: String?): String {
        if (persistedMode == "notification" || persistedMode == "lockscreenPopup") {
            return persistedMode
        }
        if (payloadMode == "notification" || payloadMode == "lockscreenPopup") {
            return payloadMode
        }
        return "lockscreenPopup"
    }

    fun showNotificationFromPayload(
        context: Context,
        payloadJson: String,
        attemptDirectLaunch: Boolean = false
    ) {
        ensureNotificationChannels(context)
        val parsed = parsePayloadMetadata(payloadJson)
        val effectiveMode = resolveEffectiveReminderMode(
            loadReminderMode(context),
            parsed.reminderMode
        )
        if (effectiveMode == "notification") {
            showStandardReminderNotification(
                context = context,
                notificationId = parsed.notificationId,
                title = parsed.title,
                body = parsed.body,
                payloadJson = payloadJson
            )
        } else {
            showLockscreenAlarmNotification(
                context = context,
                notificationId = parsed.notificationId,
                title = parsed.title,
                body = parsed.body,
                payloadJson = payloadJson,
                alreadyNotified = true,
                attemptDirectLaunch = attemptDirectLaunch
            )
        }
    }

    fun showLockscreenAlarmNotification(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
        payloadJson: String,
        alreadyNotified: Boolean = true,
        attemptDirectLaunch: Boolean = false
    ) {
        ensureNotificationChannels(context)
        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
            putExtra(MainActivity.EXTRA_PAYLOAD_JSON, payloadJson)
            putExtra(MainActivity.EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(MainActivity.EXTRA_FROM_LOCKSCREEN_ALARM, true)
            putExtra(MainActivity.EXTRA_ALREADY_NOTIFIED, alreadyNotified)
        }
        val fullScreenPi = PendingIntent.getActivity(
            context,
            notificationId,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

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
            Notification.Builder(context, MainActivity.ALARM_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_MAX)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_taricordi)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(fullScreenPi)
            .setFullScreenIntent(fullScreenPi, true)
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_confirm),
                    confirmPi
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_skip),
                    skipPi
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_delay),
                    delayPi
                ).build()
            )
            .setDeleteIntent(deletePi)
            .setOngoing(true)
            .setAutoCancel(false)
            .build()

        replaceActiveNotificationId(context, notificationId)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notificationId, notification)

        if (attemptDirectLaunch && !MainActivity.isForeground) {
            try {
                context.startActivity(fullScreenIntent)
            } catch (_: Exception) {
                // OS/OEM blocked background activity launch; posted fullScreenIntent notification serves as fallback.
            }
        }
    }

    fun showStandardReminderNotification(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
        payloadJson: String
    ) {
        ensureNotificationChannels(context)
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPi = PendingIntent.getActivity(
            context,
            notificationId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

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
            Notification.Builder(context, MainActivity.NOTIFICATION_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_taricordi)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openPi)
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_confirm),
                    confirmPi
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_skip),
                    skipPi
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    null,
                    context.getString(R.string.notif_action_delay),
                    delayPi
                ).build()
            )
            .setDeleteIntent(deletePi)
            .setAutoCancel(true)
            .build()

        replaceActiveNotificationId(context, notificationId)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notificationId, notification)
    }

    fun replaceActiveNotificationId(context: Context, notificationId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val previousId = prefs.getInt(KEY_ACTIVE_NOTIFICATION_ID, -1)
        if (previousId > 0 && previousId != notificationId) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(previousId)
        }
        prefs.edit().putInt(KEY_ACTIVE_NOTIFICATION_ID, notificationId).apply()
    }

    fun clearActiveNotificationIdIfMatches(context: Context, notificationId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val currentId = prefs.getInt(KEY_ACTIVE_NOTIFICATION_ID, -1)
        if (currentId == notificationId) {
            prefs.edit().remove(KEY_ACTIVE_NOTIFICATION_ID).apply()
        }
    }

    fun restorePersistedAlarm(context: Context) {
        val persisted = loadPersistedAlarm(context)
        val upcoming = loadUpcomingAlarms(context)
        if (persisted == null && upcoming.isEmpty()) return

        val result = NativeAlarmScheduler.onRestoreAfterReboot(
            nowMillis = System.currentTimeMillis(),
            persistedAlarm = persisted,
            upcomingQueue = upcoming
        )
        if (result.notifyPayloadJson != null) {
            showNotificationFromPayload(context, result.notifyPayloadJson)
        }
        val next = result.nextAlarm
        if (next != null) {
            try {
                scheduleExactAlarm(context, next.triggerAtMillis, next.payloadJson, result.updatedUpcomingQueue)
            } catch (_: SecurityException) {
                // Exact alarm permission revoked; will resync when app opens.
            }
        } else {
            clearPersistedAlarm(context)
            clearUpcomingAlarms(context)
        }
    }

    fun prepareAlarmTriggeredInBackground(context: Context, payloadJson: String): BackgroundTriggerResult {
        return NativeAlarmScheduler.onAlarmTriggered(
            nowMillis = System.currentTimeMillis(),
            firedPayloadJson = payloadJson,
            upcomingQueue = loadUpcomingAlarms(context)
        )
    }

    fun scheduleFallbackReRemindIfNeeded(context: Context, triggerResult: BackgroundTriggerResult) {
        val next = triggerResult.nextAlarm
        if (next != null) {
            try {
                scheduleExactAlarm(
                    context,
                    next.triggerAtMillis,
                    next.payloadJson,
                    triggerResult.updatedUpcomingQueue
                )
            } catch (_: SecurityException) {
                // Exact alarm permission revoked; ignore.
            }
        } else {
            saveUpcomingAlarms(context, triggerResult.updatedUpcomingQueue)
        }
    }

    fun scheduleFallbackReRemindIfNeeded(context: Context, payloadJson: String) {
        val result = NativeAlarmScheduler.onActionDismiss(
            nowMillis = System.currentTimeMillis(),
            actedPayloadJson = payloadJson,
            currentScheduledAlarm = loadPersistedAlarm(context),
            upcomingQueue = loadUpcomingAlarms(context)
        )
        applyBackgroundActionResult(context, result)
    }

    fun handleResolvedActionInBackground(context: Context, payloadJson: String?): Boolean {
        val result = NativeAlarmScheduler.onActionConfirmOrSkip(
            nowMillis = System.currentTimeMillis(),
            actedPayloadJson = payloadJson,
            currentScheduledAlarm = loadPersistedAlarm(context),
            upcomingQueue = loadUpcomingAlarms(context)
        )
        return applyBackgroundActionResult(context, result)
    }

    fun handleDelayActionInBackground(context: Context, payloadJson: String?): Boolean {
        val result = NativeAlarmScheduler.onActionDelay(
            nowMillis = System.currentTimeMillis(),
            actedPayloadJson = payloadJson,
            currentScheduledAlarm = loadPersistedAlarm(context),
            upcomingQueue = loadUpcomingAlarms(context)
        )
        return applyBackgroundActionResult(context, result)
    }

    private fun applyBackgroundActionResult(
        context: Context,
        result: BackgroundActionResult
    ): Boolean {
        val next = result.nextAlarm ?: return false
        return try {
            scheduleExactAlarm(
                context,
                next.triggerAtMillis,
                next.payloadJson,
                result.updatedUpcomingQueue
            )
            true
        } catch (_: SecurityException) {
            // Exact alarm permission revoked; ignore.
            false
        }
    }

    fun loadPersistedAlarm(context: Context): ScheduledAlarmEntry? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val triggerAt = prefs.getLong(KEY_TRIGGER_AT_MILLIS, -1L)
        val payloadJson = prefs.getString(KEY_PAYLOAD_JSON, null) ?: return null
        if (triggerAt <= 0L) return null
        return ScheduledAlarmEntry(triggerAt, payloadJson)
    }

    fun saveUpcomingAlarms(context: Context, entries: List<ScheduledAlarmEntry>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putString(KEY_UPCOMING_ALARMS_JSON, NativeAlarmScheduler.encodeUpcomingQueue(entries))
            .apply()
    }

    fun loadUpcomingAlarms(context: Context): List<ScheduledAlarmEntry> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return NativeAlarmScheduler.decodeUpcomingQueue(prefs.getString(KEY_UPCOMING_ALARMS_JSON, null))
    }

    fun clearUpcomingAlarms(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove(KEY_UPCOMING_ALARMS_JSON).apply()
    }

    fun savePersistedAlarm(context: Context, triggerAtMillis: Long, payloadJson: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putLong(KEY_TRIGGER_AT_MILLIS, triggerAtMillis)
            .putString(KEY_PAYLOAD_JSON, payloadJson)
            .apply()
    }

    fun clearPersistedAlarm(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .remove(KEY_TRIGGER_AT_MILLIS)
            .remove(KEY_PAYLOAD_JSON)
            .apply()
    }

    fun enqueuePendingAction(
        context: Context,
        action: String,
        notificationId: Int,
        payloadJson: String?,
        actedAtMillis: Long = System.currentTimeMillis()
    ) {
        if (payloadJson == null) return
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_PENDING_ACTIONS, null)
        val array = try {
            if (raw != null) JSONArray(raw) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }
        array.put(
            JSONObject().apply {
                put("action", action)
                put("notificationId", notificationId)
                put("payloadJson", payloadJson)
                put("actedAtMillis", actedAtMillis)
            }
        )
        prefs.edit().putString(KEY_PENDING_ACTIONS, array.toString()).apply()
    }

    fun drainPendingActions(context: Context): List<Map<String, Any?>> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_PENDING_ACTIONS, null) ?: return emptyList()
        prefs.edit().remove(KEY_PENDING_ACTIONS).apply()
        val result = mutableListOf<Map<String, Any?>>()
        try {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                result.add(
                    mapOf(
                        "action" to obj.optString("action"),
                        "notificationId" to obj.optInt("notificationId", -1),
                        "payloadJson" to obj.optString("payloadJson"),
                        "actedAtMillis" to obj.optLong("actedAtMillis", -1L)
                    )
                )
            }
        } catch (_: Exception) {
            // Ignore corrupted queue entries.
        }
        return result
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
            putExtra(MainActivity.EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(MainActivity.EXTRA_PAYLOAD_JSON, payloadJson)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private data class PayloadMetadata(
        val notificationId: Int,
        val title: String,
        val body: String,
        val reminderMode: String,
        val reRemindIntervalMinutes: Int
    )

    private fun parsePayloadMetadata(payloadJson: String): PayloadMetadata {
        return try {
            val obj = JSONObject(payloadJson)
            PayloadMetadata(
                notificationId = obj.optInt("notificationId", 1).let { if (it <= 0) 1 else it },
                title = obj.optString("title").takeIf { it.isNotBlank() } ?: "Taricordi",
                body = obj.optString("body").takeIf { it.isNotBlank() } ?: "Time to take your medicine",
                reminderMode = obj.optString("reminderMode").takeIf { it.isNotBlank() } ?: "lockscreenPopup",
                reRemindIntervalMinutes = obj.optInt("reRemindIntervalMinutes", 5).coerceAtLeast(1)
            )
        } catch (_: Exception) {
            PayloadMetadata(
                notificationId = 1,
                title = "Taricordi",
                body = "Time to take your medicine",
                reminderMode = "lockscreenPopup",
                reRemindIntervalMinutes = 5
            )
        }
    }
}
