package it.radeox.taricordi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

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
                MainActivity.activeMethodChannel?.invokeMethod("onSystemResync", null)
            }
            ACTION_ALARM_TRIGGERED -> {
                if (payloadJson != null) {
                    val channel = MainActivity.activeMethodChannel
                    if (channel != null) {
                        channel.invokeMethod("onAlarmTriggered", mapOf("payloadJson" to payloadJson))
                    } else {
                        val launchIntent = Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                            putExtra(MainActivity.EXTRA_PAYLOAD_JSON, payloadJson)
                            putExtra(MainActivity.EXTRA_FROM_LOCKSCREEN_ALARM, true)
                        }
                        context.startActivity(launchIntent)
                    }
                }
            }
            ACTION_CONFIRM, ACTION_SKIP, ACTION_DELAY, ACTION_DISMISS -> {
                MainActivity.activeMethodChannel?.invokeMethod(
                    "onNotificationAction",
                    mapOf(
                        "action" to action,
                        "notificationId" to notificationId,
                        "payloadJson" to payloadJson
                    )
                )
            }
        }
    }
}
