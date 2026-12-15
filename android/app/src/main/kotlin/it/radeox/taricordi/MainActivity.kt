package it.radeox.taricordi

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.activity.enableEdgeToEdge
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        const val CHANNEL_NAME = "it.radeox.taricordi/alarms"
        const val SYSTEM_CHANNEL_NAME = "it.radeox.taricordi/system"
        const val ALARM_CHANNEL_ID = "taricordi_alarm_channel"
        const val NOTIFICATION_CHANNEL_ID = "taricordi_notification_channel"
        const val ALARM_REQUEST_CODE = 9001
        const val EXTRA_PAYLOAD_JSON = "extra_payload_json"
        const val EXTRA_NOTIFICATION_ID = "extra_notification_id"
        const val EXTRA_FROM_LOCKSCREEN_ALARM = "extra_from_lockscreen_alarm"
        const val EXTRA_ALREADY_NOTIFIED = "extra_already_notified"
        private const val REQ_POST_NOTIFICATIONS = 4001
        private const val REQ_EXPORT_JSON = 4002
        private const val REQ_IMPORT_JSON = 4003

        @Volatile
        var activeMethodChannel: MethodChannel? = null

        @Volatile
        var isForeground: Boolean = false

        @Volatile
        var isDartReady: Boolean = false
    }

    private var pendingAlarmEvent: Map<String, Any?>? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportContent: String? = null
    private var pendingImportResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        val fromLockscreenAlarm = intent?.getBooleanExtra(EXTRA_FROM_LOCKSCREEN_ALARM, false) == true
        updateLockscreenDisplay(fromLockscreenAlarm)
        AlarmHelper.ensureNotificationChannels(this)
        captureIntentPayload(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val fromLockscreenAlarm = intent.getBooleanExtra(EXTRA_FROM_LOCKSCREEN_ALARM, false)
        updateLockscreenDisplay(fromLockscreenAlarm)
        captureIntentPayload(intent)
        if (isDartReady) {
            dispatchPendingAlarmEvent()
        }
    }

    override fun onResume() {
        super.onResume()
        isForeground = true
    }

    override fun onPause() {
        isForeground = false
        super.onPause()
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
        if (enabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AlarmHelper.ensureNotificationChannels(this)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        activeMethodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "drainPendingEvents" -> {
                    isDartReady = true
                    val alarmEvent = pendingAlarmEvent
                    pendingAlarmEvent = null
                    val actions = AlarmHelper.drainPendingActions(this)
                    result.success(
                        mapOf(
                            "alarmEvent" to alarmEvent,
                            "actions" to actions
                        )
                    )
                }
                "scheduleExactAlarm" -> {
                    val triggerAt = call.argument<Number>("triggerAtMillis")?.toLong()
                    val payloadJson = call.argument<String>("payloadJson")
                    if (triggerAt == null || payloadJson == null) {
                        result.error("INVALID_ARGS", "triggerAtMillis and payloadJson required", null)
                        return@setMethodCallHandler
                    }
                    val rawUpcoming = call.argument<List<*>>("upcomingAlarms")
                    val upcomingAlarms = rawUpcoming?.mapNotNull { entry ->
                        val map = entry as? Map<*, *> ?: return@mapNotNull null
                        val uTrigger = (map["triggerAtMillis"] as? Number)?.toLong() ?: return@mapNotNull null
                        val uPayload = map["payloadJson"] as? String ?: return@mapNotNull null
                        ScheduledAlarmEntry(uTrigger, uPayload)
                    } ?: emptyList()
                    try {
                        AlarmHelper.scheduleExactAlarm(this, triggerAt, payloadJson, upcomingAlarms)
                        result.success(null)
                    } catch (e: SecurityException) {
                        result.error("EXACT_ALARM_PERMISSION_DENIED", e.message, null)
                    }
                }
                "cancelScheduledAlarm" -> {
                    AlarmHelper.cancelScheduledAlarm(this)
                    result.success(null)
                }
                "showLockscreenAlarm" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val title = call.argument<String>("title") ?: "Taricordi"
                    val body = call.argument<String>("body") ?: ""
                    val payloadJson = call.argument<String>("payloadJson") ?: "{}"
                    updateLockscreenDisplay(true)
                    AlarmHelper.showLockscreenAlarmNotification(this, id, title, body, payloadJson)
                    result.success(null)
                }
                "showStandardNotification" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val title = call.argument<String>("title") ?: "Taricordi"
                    val body = call.argument<String>("body") ?: ""
                    val payloadJson = call.argument<String>("payloadJson") ?: "{}"
                    updateLockscreenDisplay(false)
                    AlarmHelper.showStandardReminderNotification(this, id, title, body, payloadJson)
                    result.success(null)
                }
                "setReminderMode" -> {
                    val mode = call.argument<String>("reminderMode") ?: "lockscreenPopup"
                    AlarmHelper.saveReminderMode(this, mode)
                    if (mode == "notification") {
                        updateLockscreenDisplay(false)
                    }
                    result.success(null)
                }
                "cancelNotification" -> {
                    val id = call.argument<Int>("notificationId") ?: 1
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancel(id)
                    AlarmHelper.clearActiveNotificationIdIfMatches(this, id)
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

        val systemChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_CHANNEL_NAME)
        systemChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "exportJsonFile" -> {
                    val fileName = call.argument<String>("fileName") ?: "taricordi-backup.json"
                    val content = call.argument<String>("content") ?: "{}"
                    if (pendingExportResult != null) {
                        result.error("BUSY", "Another export is already in progress", null)
                        return@setMethodCallHandler
                    }
                    pendingExportResult = result
                    pendingExportContent = content
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, fileName)
                    }
                    try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_EXPORT_JSON)
                    } catch (e: ActivityNotFoundException) {
                        pendingExportResult = null
                        pendingExportContent = null
                        result.success(false)
                    }
                }
                "pickJsonFileContent" -> {
                    if (pendingImportResult != null) {
                        result.error("BUSY", "Another import is already in progress", null)
                        return@setMethodCallHandler
                    }
                    pendingImportResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf("application/json", "text/plain", "application/octet-stream")
                        )
                    }
                    try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_IMPORT_JSON)
                    } catch (e: ActivityNotFoundException) {
                        pendingImportResult = null
                        result.success(null)
                    }
                }
                "openExternalUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "getAppVersion" -> {
                    try {
                        val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        result.success(packageInfo.versionName)
                    } catch (_: Exception) {
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_EXPORT_JSON -> {
                val res = pendingExportResult
                val content = pendingExportContent
                pendingExportResult = null
                pendingExportContent = null
                if (res == null) return
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                if (uri == null || content == null) {
                    res.success(false)
                    return
                }
                try {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        out.write(content.toByteArray(Charsets.UTF_8))
                        out.flush()
                    } ?: run {
                        res.success(false)
                        return
                    }
                    res.success(true)
                } catch (e: Exception) {
                    res.error("EXPORT_FAILED", e.message, null)
                }
            }
            REQ_IMPORT_JSON -> {
                val res = pendingImportResult
                pendingImportResult = null
                if (res == null) return
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                if (uri == null) {
                    res.success(null)
                    return
                }
                try {
                    val text = contentResolver.openInputStream(uri)?.use { input ->
                        input.bufferedReader(Charsets.UTF_8).readText()
                    }
                    res.success(text)
                } catch (e: Exception) {
                    res.error("IMPORT_FAILED", e.message, null)
                }
            }
        }
    }

    override fun onDestroy() {
        isForeground = false
        isDartReady = false
        activeMethodChannel = null
        super.onDestroy()
    }

    private fun captureIntentPayload(intent: Intent?) {
        val payloadJson = intent?.getStringExtra(EXTRA_PAYLOAD_JSON) ?: return
        val alreadyNotified = intent.getBooleanExtra(EXTRA_ALREADY_NOTIFIED, false)
        pendingAlarmEvent = mapOf(
            "payloadJson" to payloadJson,
            "alreadyNotified" to alreadyNotified
        )
        intent.removeExtra(EXTRA_PAYLOAD_JSON)
        intent.removeExtra(EXTRA_ALREADY_NOTIFIED)
    }

    private fun dispatchPendingAlarmEvent() {
        val event = pendingAlarmEvent ?: return
        pendingAlarmEvent = null
        activeMethodChannel?.invokeMethod("onAlarmTriggered", event)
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
}
