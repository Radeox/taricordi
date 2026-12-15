package it.radeox.taricordi

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

class TaricordiAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_ALARM_TRIGGERED = "it.radeox.taricordi.ACTION_ALARM_TRIGGERED"
        const val ACTION_CONFIRM = "it.radeox.taricordi.ACTION_CONFIRM"
        const val ACTION_SKIP = "it.radeox.taricordi.ACTION_SKIP"
        const val ACTION_DELAY = "it.radeox.taricordi.ACTION_DELAY"
        const val ACTION_DISMISS = "it.radeox.taricordi.ACTION_DISMISS"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val payloadJson = intent.getStringExtra(MainActivity.EXTRA_PAYLOAD_JSON)
        val notificationId = intent.getIntExtra(MainActivity.EXTRA_NOTIFICATION_ID, -1)

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                val channel = MainActivity.activeMethodChannel
                if (MainActivity.isDartReady && channel != null) {
                    channel.invokeMethod("onSystemResync", null)
                } else {
                    AlarmHelper.restorePersistedAlarm(context)
                }
            }
            ACTION_ALARM_TRIGGERED -> {
                AlarmHelper.clearPersistedAlarm(context)
                if (payloadJson != null) {
                    val channel = MainActivity.activeMethodChannel
                    if (MainActivity.isForeground && MainActivity.isDartReady && channel != null) {
                        channel.invokeMethod(
                            "onAlarmTriggered",
                            mapOf(
                                "payloadJson" to payloadJson,
                                "alreadyNotified" to false
                            )
                        )
                    } else {
                        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
                        val wakeLock = pm.newWakeLock(
                            PowerManager.PARTIAL_WAKE_LOCK,
                            "taricordi:alarm_receiver"
                        )
                        try {
                            wakeLock.acquire(5_000L)
                            val triggerResult = AlarmHelper.prepareAlarmTriggeredInBackground(context, payloadJson)
                            AlarmHelper.showNotificationFromPayload(
                                context,
                                triggerResult.displayPayloadJson,
                                attemptDirectLaunch = true
                            )
                            AlarmHelper.scheduleFallbackReRemindIfNeeded(context, triggerResult)
                        } finally {
                            if (wakeLock.isHeld) {
                                wakeLock.release()
                            }
                        }
                    }
                }
            }
            ACTION_CONFIRM, ACTION_SKIP, ACTION_DELAY, ACTION_DISMISS -> {
                val actedAtMillis = System.currentTimeMillis()
                if (notificationId > 0) {
                    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancel(notificationId)
                    AlarmHelper.clearActiveNotificationIdIfMatches(context, notificationId)
                }
                val channel = MainActivity.activeMethodChannel
                if (MainActivity.isDartReady && channel != null) {
                    channel.invokeMethod(
                        "onNotificationAction",
                        mapOf(
                            "action" to action,
                            "notificationId" to notificationId,
                            "payloadJson" to payloadJson,
                            "actedAtMillis" to actedAtMillis
                        )
                    )
                } else {
                    AlarmHelper.enqueuePendingAction(
                        context,
                        action,
                        notificationId,
                        payloadJson,
                        actedAtMillis
                    )
                    when (action) {
                        ACTION_CONFIRM, ACTION_SKIP -> {
                            val armedNext = AlarmHelper.handleResolvedActionInBackground(context, payloadJson)
                            if (!armedNext) {
                                AlarmHelper.cancelScheduledAlarm(context)
                            }
                        }
                        ACTION_DELAY -> {
                            val armedNext = AlarmHelper.handleDelayActionInBackground(context, payloadJson)
                            if (!armedNext) {
                                AlarmHelper.cancelScheduledAlarm(context)
                            }
                        }
                        ACTION_DISMISS -> {
                            if (payloadJson != null) {
                                AlarmHelper.scheduleFallbackReRemindIfNeeded(context, payloadJson)
                            }
                        }
                    }
                }
            }
        }
    }
}
