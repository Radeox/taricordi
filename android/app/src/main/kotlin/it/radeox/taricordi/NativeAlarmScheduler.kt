package it.radeox.taricordi

import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone

data class ScheduledAlarmEntry(
    val triggerAtMillis: Long,
    val payloadJson: String
)

data class DoseEntry(
    val medicineId: Int,
    val scheduledAtMillis: Long,
    val label: String? = null
) {
    val key: String get() = "$medicineId:$scheduledAtMillis"
}

data class ParsedAlarmPayload(
    val notificationId: Int,
    val dueAtMillis: Long,
    val doses: List<DoseEntry>,
    val title: String,
    val body: String,
    val reminderMode: String,
    val reRemindIntervalMinutes: Int,
    val defaultDelayMinutes: Int
) {
    fun toJsonString(): String {
        val dosesArray = JSONArray()
        for (d in doses) {
            dosesArray.put(
                JSONObject().apply {
                    put("medicineId", d.medicineId)
                    put("scheduledAt", d.scheduledAtMillis)
                    if (!d.label.isNullOrBlank()) {
                        put("label", d.label)
                    }
                }
            )
        }
        return JSONObject().apply {
            put("notificationId", notificationId)
            put("dueAt", dueAtMillis)
            put("doses", dosesArray)
            put("title", title)
            put("body", body)
            put("reminderMode", reminderMode)
            put("reRemindIntervalMinutes", reRemindIntervalMinutes)
            put("defaultDelayMinutes", defaultDelayMinutes)
        }.toString()
    }
}

data class BackgroundTriggerResult(
    val displayPayloadJson: String,
    val nextAlarm: ScheduledAlarmEntry?,
    val updatedUpcomingQueue: List<ScheduledAlarmEntry>
)

data class BackgroundActionResult(
    val nextAlarm: ScheduledAlarmEntry?,
    val updatedUpcomingQueue: List<ScheduledAlarmEntry>
)

data class RebootRestoreResult(
    val notifyPayloadJson: String?,
    val nextAlarm: ScheduledAlarmEntry?,
    val updatedUpcomingQueue: List<ScheduledAlarmEntry>
)

object NativeAlarmScheduler {
    private const val TWELVE_HOURS_MILLIS = 12L * 60L * 60L * 1000L
    private const val IMMEDIATE_TRIGGER_DELAY_MILLIS = 1_000L

    fun notificationIdFor(dueAtMillis: Long): Int {
        val minuteEpoch = (dueAtMillis / 60_000L).toInt() and 0x7FFFFFFF
        return if (minuteEpoch == 0) 1 else minuteEpoch
    }

    fun isSameLocalDay(
        aMillis: Long,
        bMillis: Long,
        timeZone: TimeZone = TimeZone.getDefault()
    ): Boolean {
        val calA = Calendar.getInstance(timeZone).apply { timeInMillis = aMillis }
        val calB = Calendar.getInstance(timeZone).apply { timeInMillis = bMillis }
        return calA.get(Calendar.YEAR) == calB.get(Calendar.YEAR) &&
            calA.get(Calendar.DAY_OF_YEAR) == calB.get(Calendar.DAY_OF_YEAR)
    }

    fun parsePayload(payloadJson: String): ParsedAlarmPayload? {
        return try {
            val obj = JSONObject(payloadJson)
            val rawDoses = obj.optJSONArray("doses") ?: return null
            val doses = mutableListOf<DoseEntry>()
            for (i in 0 until rawDoses.length()) {
                val d = rawDoses.optJSONObject(i) ?: continue
                if (!d.has("medicineId") || !d.has("scheduledAt")) continue
                val label = d.optString("label").takeIf { it.isNotBlank() }
                doses.add(
                    DoseEntry(
                        medicineId = d.getInt("medicineId"),
                        scheduledAtMillis = d.getLong("scheduledAt"),
                        label = label
                    )
                )
            }
            if (doses.isEmpty()) return null
            val dueAt = obj.optLong("dueAt", System.currentTimeMillis())
            val notifId = obj.optInt("notificationId", notificationIdFor(dueAt))
                .let { if (it <= 0) notificationIdFor(dueAt) else it }
            ParsedAlarmPayload(
                notificationId = notifId,
                dueAtMillis = dueAt,
                doses = doses,
                title = obj.optString("title").takeIf { it.isNotBlank() } ?: "Taricordi",
                body = obj.optString("body").takeIf { it.isNotBlank() }
                    ?: buildBody(doses, "Time to take your medicine"),
                reminderMode = obj.optString("reminderMode").takeIf { it.isNotBlank() }
                    ?: "lockscreenPopup",
                reRemindIntervalMinutes = obj.optInt("reRemindIntervalMinutes", 15).coerceAtLeast(1),
                defaultDelayMinutes = obj.optInt("defaultDelayMinutes", 30).coerceAtLeast(1)
            )
        } catch (_: Exception) {
            null
        }
    }

    fun encodeUpcomingQueue(entries: List<ScheduledAlarmEntry>): String {
        val array = JSONArray()
        for (entry in entries) {
            array.put(
                JSONObject().apply {
                    put("triggerAtMillis", entry.triggerAtMillis)
                    put("payloadJson", entry.payloadJson)
                }
            )
        }
        return array.toString()
    }

    fun decodeUpcomingQueue(rawJson: String?): List<ScheduledAlarmEntry> {
        if (rawJson.isNullOrBlank()) return emptyList()
        val result = mutableListOf<ScheduledAlarmEntry>()
        try {
            val array = JSONArray(rawJson)
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                val triggerAt = obj.optLong("triggerAtMillis", -1L)
                val payloadJson = obj.optString("payloadJson").takeIf { it.isNotBlank() } ?: continue
                if (triggerAt > 0L) {
                    result.add(ScheduledAlarmEntry(triggerAt, payloadJson))
                }
            }
        } catch (_: Exception) {
            return emptyList()
        }
        return result.sortedBy { it.triggerAtMillis }
    }

    fun onAlarmTriggered(
        nowMillis: Long,
        firedPayloadJson: String,
        upcomingQueue: List<ScheduledAlarmEntry>,
        timeZone: TimeZone = TimeZone.getDefault()
    ): BackgroundTriggerResult {
        val fired = parsePayload(firedPayloadJson)
            ?: return BackgroundTriggerResult(firedPayloadJson, null, upcomingQueue)

        val sortedQueue = upcomingQueue.sortedBy { it.triggerAtMillis }.toMutableList()
        var activeDoses = fired.doses
        var dosesMerged = false

        // Absorb any queued entries that are already due at or before nowMillis.
        while (sortedQueue.isNotEmpty() && sortedQueue.first().triggerAtMillis <= nowMillis) {
            val dueEntry = sortedQueue.removeAt(0)
            if (isSameLocalDay(dueEntry.triggerAtMillis, nowMillis, timeZone)) {
                val parsedDue = parsePayload(dueEntry.payloadJson)
                if (parsedDue != null) {
                    val merged = mergeDoses(activeDoses, parsedDue.doses)
                    if (merged.size != activeDoses.size) {
                        dosesMerged = true
                    }
                    activeDoses = merged
                }
            }
        }

        val displayPayload = if (dosesMerged) {
            fired.copy(
                notificationId = notificationIdFor(nowMillis),
                dueAtMillis = nowMillis,
                doses = activeDoses,
                body = buildBody(activeDoses, fired.body)
            )
        } else {
            fired
        }

        val reRemindAt = nowMillis + fired.reRemindIntervalMinutes.coerceAtLeast(1) * 60_000L
        val nextUpcoming = sortedQueue.firstOrNull()

        return if (nextUpcoming == null || reRemindAt < nextUpcoming.triggerAtMillis) {
            val reRemindPayload = displayPayload.copy(
                notificationId = notificationIdFor(reRemindAt),
                dueAtMillis = reRemindAt,
                doses = activeDoses,
                body = buildBody(activeDoses, displayPayload.body)
            )
            BackgroundTriggerResult(
                displayPayloadJson = displayPayload.toJsonString(),
                nextAlarm = ScheduledAlarmEntry(reRemindAt, reRemindPayload.toJsonString()),
                updatedUpcomingQueue = sortedQueue
            )
        } else {
            sortedQueue.removeAt(0)
            val parsedNext = parsePayload(nextUpcoming.payloadJson)
            val nextEntry = if (parsedNext != null &&
                isSameLocalDay(nextUpcoming.triggerAtMillis, nowMillis, timeZone)
            ) {
                val mergedDoses = mergeDoses(activeDoses, parsedNext.doses)
                val mergedPayload = parsedNext.copy(
                    notificationId = notificationIdFor(nextUpcoming.triggerAtMillis),
                    dueAtMillis = nextUpcoming.triggerAtMillis,
                    doses = mergedDoses,
                    body = buildBody(mergedDoses, parsedNext.body)
                )
                ScheduledAlarmEntry(nextUpcoming.triggerAtMillis, mergedPayload.toJsonString())
            } else {
                nextUpcoming
            }
            BackgroundTriggerResult(
                displayPayloadJson = displayPayload.toJsonString(),
                nextAlarm = nextEntry,
                updatedUpcomingQueue = sortedQueue
            )
        }
    }

    fun onActionConfirmOrSkip(
        nowMillis: Long,
        actedPayloadJson: String?,
        currentScheduledAlarm: ScheduledAlarmEntry?,
        upcomingQueue: List<ScheduledAlarmEntry>,
        timeZone: TimeZone = TimeZone.getDefault()
    ): BackgroundActionResult {
        val actedKeys = actedPayloadJson
            ?.let { parsePayload(it) }
            ?.doses
            ?.map { it.key }
            ?.toSet()
            ?: emptySet()

        val combined = buildList {
            if (currentScheduledAlarm != null) add(currentScheduledAlarm)
            addAll(upcomingQueue)
        }

        val filtered = filterAndNormalizeEntries(
            entries = combined,
            excludeDoseKeys = actedKeys,
            nowMillis = nowMillis,
            timeZone = timeZone
        )

        if (filtered.isEmpty()) {
            return BackgroundActionResult(nextAlarm = null, updatedUpcomingQueue = emptyList())
        }

        val remaining = filtered.toMutableList()
        val first = popNextEffectiveEntry(remaining, nowMillis, timeZone)
        return BackgroundActionResult(nextAlarm = first, updatedUpcomingQueue = remaining)
    }

    fun onActionDelay(
        nowMillis: Long,
        actedPayloadJson: String?,
        currentScheduledAlarm: ScheduledAlarmEntry?,
        upcomingQueue: List<ScheduledAlarmEntry>,
        timeZone: TimeZone = TimeZone.getDefault()
    ): BackgroundActionResult {
        val acted = actedPayloadJson?.let { parsePayload(it) }
            ?: return onActionConfirmOrSkip(
                nowMillis = nowMillis,
                actedPayloadJson = actedPayloadJson,
                currentScheduledAlarm = currentScheduledAlarm,
                upcomingQueue = upcomingQueue,
                timeZone = timeZone
            )

        val actedKeys = acted.doses.map { it.key }.toSet()
        val delayedUntil = nowMillis + acted.defaultDelayMinutes.coerceAtLeast(1) * 60_000L

        val combined = buildList {
            if (currentScheduledAlarm != null) add(currentScheduledAlarm)
            addAll(upcomingQueue)
        }

        val filtered = filterAndNormalizeEntries(
            entries = combined,
            excludeDoseKeys = actedKeys,
            nowMillis = nowMillis,
            timeZone = timeZone
        ).toMutableList()

        val delayedPayload = acted.copy(
            notificationId = notificationIdFor(delayedUntil),
            dueAtMillis = delayedUntil,
            body = buildBody(acted.doses, acted.body)
        )
        filtered.add(ScheduledAlarmEntry(delayedUntil, delayedPayload.toJsonString()))

        val normalized = mergeSameMinuteEntries(filtered.sortedBy { it.triggerAtMillis }).toMutableList()
        val first = popNextEffectiveEntry(normalized, nowMillis, timeZone)
        return BackgroundActionResult(nextAlarm = first, updatedUpcomingQueue = normalized)
    }

    fun onActionDismiss(
        nowMillis: Long,
        actedPayloadJson: String?,
        currentScheduledAlarm: ScheduledAlarmEntry?,
        upcomingQueue: List<ScheduledAlarmEntry>,
        timeZone: TimeZone = TimeZone.getDefault()
    ): BackgroundActionResult {
        val acted = actedPayloadJson?.let { parsePayload(it) }
            ?: return onActionConfirmOrSkip(
                nowMillis = nowMillis,
                actedPayloadJson = actedPayloadJson,
                currentScheduledAlarm = currentScheduledAlarm,
                upcomingQueue = upcomingQueue,
                timeZone = timeZone
            )

        val actedKeys = acted.doses.map { it.key }.toSet()
        val reRemindAt = nowMillis + acted.reRemindIntervalMinutes.coerceAtLeast(1) * 60_000L

        val combined = buildList {
            if (currentScheduledAlarm != null) add(currentScheduledAlarm)
            addAll(upcomingQueue)
        }

        val remaining = filterAndNormalizeEntries(
            entries = combined,
            excludeDoseKeys = actedKeys,
            nowMillis = nowMillis,
            timeZone = timeZone
        ).toMutableList()

        val nextUpcoming = remaining.firstOrNull()
        return if (nextUpcoming == null || reRemindAt < nextUpcoming.triggerAtMillis) {
            val reRemindPayload = acted.copy(
                notificationId = notificationIdFor(reRemindAt),
                dueAtMillis = reRemindAt,
                body = buildBody(acted.doses, acted.body)
            )
            BackgroundActionResult(
                nextAlarm = ScheduledAlarmEntry(reRemindAt, reRemindPayload.toJsonString()),
                updatedUpcomingQueue = remaining
            )
        } else {
            val popped = popNextEffectiveEntry(remaining, nowMillis, timeZone)
                ?: return BackgroundActionResult(null, emptyList())
            val parsedNext = parsePayload(popped.payloadJson)
            val finalNext = if (parsedNext != null &&
                isSameLocalDay(parsedNext.dueAtMillis, nowMillis, timeZone)
            ) {
                val mergedDoses = mergeDoses(acted.doses, parsedNext.doses)
                val mergedPayload = parsedNext.copy(
                    notificationId = notificationIdFor(parsedNext.dueAtMillis),
                    doses = mergedDoses,
                    body = buildBody(mergedDoses, parsedNext.body)
                )
                ScheduledAlarmEntry(popped.triggerAtMillis, mergedPayload.toJsonString())
            } else {
                popped
            }
            BackgroundActionResult(nextAlarm = finalNext, updatedUpcomingQueue = remaining)
        }
    }

    fun onRestoreAfterReboot(
        nowMillis: Long,
        persistedAlarm: ScheduledAlarmEntry?,
        upcomingQueue: List<ScheduledAlarmEntry>,
        timeZone: TimeZone = TimeZone.getDefault()
    ): RebootRestoreResult {
        if (persistedAlarm != null && persistedAlarm.triggerAtMillis > nowMillis) {
            return RebootRestoreResult(
                notifyPayloadJson = null,
                nextAlarm = persistedAlarm,
                updatedUpcomingQueue = upcomingQueue.sortedBy { it.triggerAtMillis }
            )
        }

        if (persistedAlarm != null &&
            nowMillis - persistedAlarm.triggerAtMillis <= TWELVE_HOURS_MILLIS &&
            isSameLocalDay(persistedAlarm.triggerAtMillis, nowMillis, timeZone)
        ) {
            val triggered = onAlarmTriggered(
                nowMillis = nowMillis,
                firedPayloadJson = persistedAlarm.payloadJson,
                upcomingQueue = upcomingQueue,
                timeZone = timeZone
            )
            return RebootRestoreResult(
                notifyPayloadJson = triggered.displayPayloadJson,
                nextAlarm = triggered.nextAlarm,
                updatedUpcomingQueue = triggered.updatedUpcomingQueue
            )
        }

        // Persisted alarm was absent or stale (>12h or previous day): promote next valid alarm.
        val futureEntries = upcomingQueue
            .filter { it.triggerAtMillis > nowMillis }
            .sortedBy { it.triggerAtMillis }
        return if (futureEntries.isNotEmpty()) {
            RebootRestoreResult(
                notifyPayloadJson = null,
                nextAlarm = futureEntries.first(),
                updatedUpcomingQueue = futureEntries.drop(1)
            )
        } else {
            RebootRestoreResult(
                notifyPayloadJson = null,
                nextAlarm = null,
                updatedUpcomingQueue = emptyList()
            )
        }
    }

    private fun filterAndNormalizeEntries(
        entries: List<ScheduledAlarmEntry>,
        excludeDoseKeys: Set<String>,
        nowMillis: Long,
        timeZone: TimeZone
    ): List<ScheduledAlarmEntry> {
        val kept = mutableListOf<ScheduledAlarmEntry>()
        for (entry in entries) {
            // Drop stale alarms from previous local days that are already in the past.
            if (entry.triggerAtMillis <= nowMillis &&
                !isSameLocalDay(entry.triggerAtMillis, nowMillis, timeZone)
            ) {
                continue
            }
            val parsed = parsePayload(entry.payloadJson) ?: continue
            val remainingDoses = parsed.doses.filter { it.key !in excludeDoseKeys }
            if (remainingDoses.isEmpty()) continue
            val updated = if (remainingDoses.size == parsed.doses.size) {
                entry
            } else {
                val rebuilt = parsed.copy(
                    doses = remainingDoses,
                    body = buildBody(remainingDoses, parsed.body)
                )
                ScheduledAlarmEntry(entry.triggerAtMillis, rebuilt.toJsonString())
            }
            kept.add(updated)
        }
        return mergeSameMinuteEntries(kept.sortedBy { it.triggerAtMillis })
    }

    private fun mergeSameMinuteEntries(
        sortedEntries: List<ScheduledAlarmEntry>
    ): List<ScheduledAlarmEntry> {
        if (sortedEntries.size <= 1) return sortedEntries
        val result = mutableListOf<ScheduledAlarmEntry>()
        for (entry in sortedEntries) {
            val prev = result.lastOrNull()
            if (prev != null && (prev.triggerAtMillis / 60_000L) == (entry.triggerAtMillis / 60_000L)) {
                val prevParsed = parsePayload(prev.payloadJson)
                val currParsed = parsePayload(entry.payloadJson)
                if (prevParsed != null && currParsed != null) {
                    val mergedDoses = mergeDoses(prevParsed.doses, currParsed.doses)
                    val mergedTrigger = minOf(prev.triggerAtMillis, entry.triggerAtMillis)
                    val mergedPayload = prevParsed.copy(
                        notificationId = notificationIdFor(mergedTrigger),
                        dueAtMillis = mergedTrigger,
                        doses = mergedDoses,
                        body = buildBody(mergedDoses, prevParsed.body)
                    )
                    result[result.lastIndex] = ScheduledAlarmEntry(mergedTrigger, mergedPayload.toJsonString())
                    continue
                }
            }
            result.add(entry)
        }
        return result
    }

    private fun popNextEffectiveEntry(
        remaining: MutableList<ScheduledAlarmEntry>,
        nowMillis: Long,
        timeZone: TimeZone
    ): ScheduledAlarmEntry? {
        if (remaining.isEmpty()) return null
        val first = remaining.removeAt(0)
        if (first.triggerAtMillis > nowMillis) {
            return first
        }

        // First entry is already due today (<= nowMillis): absorb any other same-day due entries
        // and schedule immediately (+1s) so the user is notified right away.
        var baseParsed = parsePayload(first.payloadJson) ?: return ScheduledAlarmEntry(
            nowMillis + IMMEDIATE_TRIGGER_DELAY_MILLIS,
            first.payloadJson
        )
        var mergedDoses = baseParsed.doses
        while (remaining.isNotEmpty() && remaining.first().triggerAtMillis <= nowMillis) {
            val extra = remaining.removeAt(0)
            if (isSameLocalDay(extra.triggerAtMillis, nowMillis, timeZone)) {
                val parsedExtra = parsePayload(extra.payloadJson)
                if (parsedExtra != null) {
                    mergedDoses = mergeDoses(mergedDoses, parsedExtra.doses)
                }
            }
        }
        val immediateAt = nowMillis + IMMEDIATE_TRIGGER_DELAY_MILLIS
        val rebuilt = baseParsed.copy(
            notificationId = notificationIdFor(immediateAt),
            dueAtMillis = baseParsed.dueAtMillis,
            doses = mergedDoses,
            body = buildBody(mergedDoses, baseParsed.body)
        )
        return ScheduledAlarmEntry(immediateAt, rebuilt.toJsonString())
    }

    private fun mergeDoses(primary: List<DoseEntry>, secondary: List<DoseEntry>): List<DoseEntry> {
        val byKey = LinkedHashMap<String, DoseEntry>()
        for (d in primary) {
            byKey[d.key] = d
        }
        for (d in secondary) {
            val existing = byKey[d.key]
            if (existing == null) {
                byKey[d.key] = d
            } else if (existing.label.isNullOrBlank() && !d.label.isNullOrBlank()) {
                byKey[d.key] = existing.copy(label = d.label)
            }
        }
        return byKey.values.sortedWith(
            compareBy<DoseEntry> { it.scheduledAtMillis }.thenBy { it.medicineId }
        )
    }

    private fun buildBody(doses: List<DoseEntry>, fallbackBody: String): String {
        val labels = doses.mapNotNull { it.label?.takeIf { l -> l.isNotBlank() } }
        return if (labels.isNotEmpty()) {
            labels.joinToString(", ")
        } else {
            fallbackBody.ifBlank { "Time to take your medicine" }
        }
    }
}
