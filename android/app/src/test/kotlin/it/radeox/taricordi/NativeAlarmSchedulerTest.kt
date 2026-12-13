package it.radeox.taricordi

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class NativeAlarmSchedulerTest {
    private val utc: TimeZone = TimeZone.getTimeZone("UTC")

    private fun utcMillis(year: Int, month: Int, day: Int, hour: Int, minute: Int, second: Int = 0): Long {
        return Calendar.getInstance(utc).apply {
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1)
            set(Calendar.DAY_OF_MONTH, day)
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, second)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
    }

    private fun makePayload(
        dueAt: Long,
        doses: List<DoseEntry>,
        reRemindMinutes: Int = 15,
        defaultDelayMinutes: Int = 30
    ): String {
        val body = doses.mapNotNull { it.label }.joinToString(", ").ifBlank { "Med" }
        return ParsedAlarmPayload(
            notificationId = NativeAlarmScheduler.notificationIdFor(dueAt),
            dueAtMillis = dueAt,
            doses = doses,
            title = "Taricordi",
            body = body,
            reminderMode = "lockscreenPopup",
            reRemindIntervalMinutes = reRemindMinutes,
            defaultDelayMinutes = defaultDelayMinutes
        ).toJsonString()
    }

    @Test
    fun skip1900InBackgroundArms1930AndRefiresWhenUnanswered() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1901 = utcMillis(2026, 6, 1, 19, 1)
        val t1915 = utcMillis(2026, 6, 1, 19, 15)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)
        val t1945 = utcMillis(2026, 6, 1, 19, 45)
        val t2100 = utcMillis(2026, 6, 1, 21, 0)

        val payload1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 15)
        val payload1930 = makePayload(
            t1930,
            listOf(DoseEntry(2, t1930, "MedB (1)"), DoseEntry(3, t1930, "MedC (2)")),
            reRemindMinutes = 15
        )
        val payload2100 = makePayload(t2100, listOf(DoseEntry(4, t2100, "MedD (1)")), reRemindMinutes = 15)
        val initialQueue = listOf(
            ScheduledAlarmEntry(t1930, payload1930),
            ScheduledAlarmEntry(t2100, payload2100)
        )

        // 1) 19:00 fires in background -> arms 19:15 re-remind, keeps 19:30 and 21:00 in queue
        val triggered1900 = NativeAlarmScheduler.onAlarmTriggered(t1900, payload1900, initialQueue, utc)
        assertNotNull(triggered1900.nextAlarm)
        assertEquals(t1915, triggered1900.nextAlarm!!.triggerAtMillis)
        assertEquals(2, triggered1900.updatedUpcomingQueue.size)

        // 2) User skips 19:00 from notification at 19:01 -> cancels 19:15 re-remind and arms 19:30!
        val afterSkip = NativeAlarmScheduler.onActionConfirmOrSkip(
            nowMillis = t1901,
            actedPayloadJson = triggered1900.displayPayloadJson,
            currentScheduledAlarm = triggered1900.nextAlarm,
            upcomingQueue = triggered1900.updatedUpcomingQueue,
            timeZone = utc
        )
        assertNotNull(afterSkip.nextAlarm)
        assertEquals(t1930, afterSkip.nextAlarm!!.triggerAtMillis)
        val armed1930 = NativeAlarmScheduler.parsePayload(afterSkip.nextAlarm!!.payloadJson)!!
        assertEquals(listOf(2, 3), armed1930.doses.map { it.medicineId })
        assertEquals("MedB (1), MedC (2)", armed1930.body)
        assertEquals(listOf(t2100), afterSkip.updatedUpcomingQueue.map { it.triggerAtMillis })

        // 3) 19:30 fires in background and goes unanswered -> arms 19:45 re-remind!
        val triggered1930 = NativeAlarmScheduler.onAlarmTriggered(
            t1930,
            afterSkip.nextAlarm!!.payloadJson,
            afterSkip.updatedUpcomingQueue,
            utc
        )
        assertNotNull(triggered1930.nextAlarm)
        assertEquals(t1945, triggered1930.nextAlarm!!.triggerAtMillis)
        val armed1945 = NativeAlarmScheduler.parsePayload(triggered1930.nextAlarm!!.payloadJson)!!
        assertEquals(listOf(2, 3), armed1945.doses.map { it.medicineId })
    }

    @Test
    fun skip1900WhenFallbackAlreadyMerged1930KeepsOnly1930() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1902 = utcMillis(2026, 6, 1, 19, 2)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)

        // reRemindIntervalMinutes = 45 (> 30m gap to 19:30)
        val payload1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 45)
        val payload1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), reRemindMinutes = 45)

        // 19:00 fires -> next alarm is 19:30 with [MedA, MedB] merged
        val triggered = NativeAlarmScheduler.onAlarmTriggered(
            t1900,
            payload1900,
            listOf(ScheduledAlarmEntry(t1930, payload1930)),
            utc
        )
        assertEquals(t1930, triggered.nextAlarm!!.triggerAtMillis)
        assertEquals(
            listOf(1, 2),
            NativeAlarmScheduler.parsePayload(triggered.nextAlarm!!.payloadJson)!!.doses.map { it.medicineId }
        )

        // User skips 19:00 at 19:02 -> MedA removed, MedB remains armed for 19:30!
        val afterSkip = NativeAlarmScheduler.onActionConfirmOrSkip(
            nowMillis = t1902,
            actedPayloadJson = payload1900,
            currentScheduledAlarm = triggered.nextAlarm,
            upcomingQueue = triggered.updatedUpcomingQueue,
            timeZone = utc
        )
        assertNotNull(afterSkip.nextAlarm)
        assertEquals(t1930, afterSkip.nextAlarm!!.triggerAtMillis)
        val parsed = NativeAlarmScheduler.parsePayload(afterSkip.nextAlarm!!.payloadJson)!!
        assertEquals(listOf(2), parsed.doses.map { it.medicineId })
        assertEquals("MedB (1)", parsed.body)
    }

    @Test
    fun skip1900After1930AlreadyPassedFires1930Immediately() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)
        val t1935 = utcMillis(2026, 6, 1, 19, 35)

        val payload1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 15)
        val payload1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), reRemindMinutes = 15)

        val afterSkip = NativeAlarmScheduler.onActionConfirmOrSkip(
            nowMillis = t1935,
            actedPayloadJson = payload1900,
            currentScheduledAlarm = ScheduledAlarmEntry(utcMillis(2026, 6, 1, 19, 45), payload1900),
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, payload1930)),
            timeZone = utc
        )
        assertNotNull(afterSkip.nextAlarm)
        assertEquals(t1935 + 1_000L, afterSkip.nextAlarm!!.triggerAtMillis)
        val parsed = NativeAlarmScheduler.parsePayload(afterSkip.nextAlarm!!.payloadJson)!!
        assertEquals(listOf(2), parsed.doses.map { it.medicineId })
    }

    @Test
    fun consecutiveBackgroundActionsChainThroughEntireQueueAndCancelWhenEmpty() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)
        val t2100 = utcMillis(2026, 6, 1, 21, 0)

        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")))
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")))
        val p2100 = makePayload(t2100, listOf(DoseEntry(3, t2100, "MedC (1)")))

        // Skip 19:00 -> arms 19:30
        val step1 = NativeAlarmScheduler.onActionConfirmOrSkip(
            t1900,
            p1900,
            ScheduledAlarmEntry(utcMillis(2026, 6, 1, 19, 15), p1900),
            listOf(ScheduledAlarmEntry(t1930, p1930), ScheduledAlarmEntry(t2100, p2100)),
            utc
        )
        assertEquals(t1930, step1.nextAlarm!!.triggerAtMillis)

        // Confirm 19:30 -> arms 21:00
        val step2 = NativeAlarmScheduler.onActionConfirmOrSkip(
            t1930,
            step1.nextAlarm!!.payloadJson,
            ScheduledAlarmEntry(utcMillis(2026, 6, 1, 19, 45), p1930),
            step1.updatedUpcomingQueue,
            utc
        )
        assertEquals(t2100, step2.nextAlarm!!.triggerAtMillis)

        // Skip 21:00 -> queue empty -> returns null so AlarmHelper cancels alarm
        val step3 = NativeAlarmScheduler.onActionConfirmOrSkip(
            t2100,
            step2.nextAlarm!!.payloadJson,
            ScheduledAlarmEntry(utcMillis(2026, 6, 1, 21, 15), p2100),
            step2.updatedUpcomingQueue,
            utc
        )
        assertNull(step3.nextAlarm)
        assertTrue(step3.updatedUpcomingQueue.isEmpty())
    }

    @Test
    fun delay1900Past1930Fires1930AloneFirstAndQueuesDelayed1900() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1901 = utcMillis(2026, 6, 1, 19, 1)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)
        val t2001 = utcMillis(2026, 6, 1, 20, 1)

        // defaultDelayMinutes = 60 -> 19:01 + 60m = 20:01 (> 19:30)
        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), defaultDelayMinutes = 60)
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), defaultDelayMinutes = 60)

        val result = NativeAlarmScheduler.onActionDelay(
            nowMillis = t1901,
            actedPayloadJson = p1900,
            currentScheduledAlarm = ScheduledAlarmEntry(utcMillis(2026, 6, 1, 19, 15), p1900),
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, p1930)),
            timeZone = utc
        )

        // 19:30 fires first with ONLY MedB (MedA is snoozed until 20:01)
        assertEquals(t1930, result.nextAlarm!!.triggerAtMillis)
        assertEquals(
            listOf(2),
            NativeAlarmScheduler.parsePayload(result.nextAlarm!!.payloadJson)!!.doses.map { it.medicineId }
        )
        // 20:01 MedA is queued right after 19:30
        assertEquals(1, result.updatedUpcomingQueue.size)
        assertEquals(t2001, result.updatedUpcomingQueue.single().triggerAtMillis)
        assertEquals(
            listOf(1),
            NativeAlarmScheduler.parsePayload(result.updatedUpcomingQueue.single().payloadJson)!!.doses.map { it.medicineId }
        )
    }

    @Test
    fun delay1900Before1930FiresDelayedFirstAndKeeps1930InQueue() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1901 = utcMillis(2026, 6, 1, 19, 1)
        val t1911 = utcMillis(2026, 6, 1, 19, 11)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)

        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), defaultDelayMinutes = 10)
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), defaultDelayMinutes = 10)

        val result = NativeAlarmScheduler.onActionDelay(
            nowMillis = t1901,
            actedPayloadJson = p1900,
            currentScheduledAlarm = ScheduledAlarmEntry(utcMillis(2026, 6, 1, 19, 15), p1900),
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, p1930)),
            timeZone = utc
        )

        assertEquals(t1911, result.nextAlarm!!.triggerAtMillis)
        assertEquals(
            listOf(1),
            NativeAlarmScheduler.parsePayload(result.nextAlarm!!.payloadJson)!!.doses.map { it.medicineId }
        )
        assertEquals(listOf(t1930), result.updatedUpcomingQueue.map { it.triggerAtMillis })
    }

    @Test
    fun dismiss1900MergesWith1930WhenReRemindExceedsGapAndRespectsMidnightBoundary() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)
        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 45)
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), reRemindMinutes = 45)

        val sameDay = NativeAlarmScheduler.onActionDismiss(
            nowMillis = t1900,
            actedPayloadJson = p1900,
            currentScheduledAlarm = null,
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, p1930)),
            timeZone = utc
        )
        assertEquals(t1930, sameDay.nextAlarm!!.triggerAtMillis)
        assertEquals(
            listOf(1, 2),
            NativeAlarmScheduler.parsePayload(sameDay.nextAlarm!!.payloadJson)!!.doses.map { it.medicineId }
        )

        // Midnight boundary: 23:50 dismissed with 30m re-remind, next alarm is tomorrow 00:05
        val t2350 = utcMillis(2026, 6, 1, 23, 50)
        val t0005NextDay = utcMillis(2026, 6, 2, 0, 5)
        val p2350 = makePayload(t2350, listOf(DoseEntry(1, t2350, "LateMed (1)")), reRemindMinutes = 30)
        val p0005 = makePayload(t0005NextDay, listOf(DoseEntry(2, t0005NextDay, "EarlyMed (1)")), reRemindMinutes = 30)

        val crossedMidnight = NativeAlarmScheduler.onActionDismiss(
            nowMillis = t2350,
            actedPayloadJson = p2350,
            currentScheduledAlarm = null,
            upcomingQueue = listOf(ScheduledAlarmEntry(t0005NextDay, p0005)),
            timeZone = utc
        )
        assertEquals(t0005NextDay, crossedMidnight.nextAlarm!!.triggerAtMillis)
        assertEquals(
            listOf(2),
            NativeAlarmScheduler.parsePayload(crossedMidnight.nextAlarm!!.payloadJson)!!.doses.map { it.medicineId }
        )
    }

    @Test
    fun unanswered1900MergesWith1930AcrossMultipleReReminds() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1915 = utcMillis(2026, 6, 1, 19, 15)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)

        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 15)
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), reRemindMinutes = 15)

        val r1 = NativeAlarmScheduler.onAlarmTriggered(t1900, p1900, listOf(ScheduledAlarmEntry(t1930, p1930)), utc)
        assertEquals(t1915, r1.nextAlarm!!.triggerAtMillis)

        val r2 = NativeAlarmScheduler.onAlarmTriggered(t1915, r1.nextAlarm!!.payloadJson, r1.updatedUpcomingQueue, utc)
        assertEquals(t1930, r2.nextAlarm!!.triggerAtMillis)
        val merged1930 = NativeAlarmScheduler.parsePayload(r2.nextAlarm!!.payloadJson)!!
        assertEquals(listOf(1, 2), merged1930.doses.map { it.medicineId })
        assertEquals("MedA (1), MedB (1)", merged1930.body)
    }

    @Test
    fun rebootRestoreNotifiesMissedSameDayAlarmAndSchedulesNextAlarm() {
        val t1900 = utcMillis(2026, 6, 1, 19, 0)
        val t1910 = utcMillis(2026, 6, 1, 19, 10)
        val t1925 = utcMillis(2026, 6, 1, 19, 25)
        val t1930 = utcMillis(2026, 6, 1, 19, 30)

        val p1900 = makePayload(t1900, listOf(DoseEntry(1, t1900, "MedA (1)")), reRemindMinutes = 15)
        val p1930 = makePayload(t1930, listOf(DoseEntry(2, t1930, "MedB (1)")), reRemindMinutes = 15)

        // Device reboots at 19:10 after missing 19:00 -> notifies 19:00 AND arms 19:25 (keeping 19:30 in queue)
        val restored = NativeAlarmScheduler.onRestoreAfterReboot(
            nowMillis = t1910,
            persistedAlarm = ScheduledAlarmEntry(t1900, p1900),
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, p1930)),
            timeZone = utc
        )
        assertNotNull(restored.notifyPayloadJson)
        assertEquals(t1925, restored.nextAlarm!!.triggerAtMillis)
        assertEquals(listOf(t1930), restored.updatedUpcomingQueue.map { it.triggerAtMillis })

        // Device reboots next morning at 07:00 after stale previous-day alarm -> promotes future alarm without notifying yesterday's
        val tNextMorning = utcMillis(2026, 6, 2, 7, 0)
        val tNext1900 = utcMillis(2026, 6, 2, 19, 0)
        val pNext1900 = makePayload(tNext1900, listOf(DoseEntry(1, tNext1900, "MedA (1)")))
        val staleRestored = NativeAlarmScheduler.onRestoreAfterReboot(
            nowMillis = tNextMorning,
            persistedAlarm = ScheduledAlarmEntry(t1900, p1900),
            upcomingQueue = listOf(ScheduledAlarmEntry(t1930, p1930), ScheduledAlarmEntry(tNext1900, pNext1900)),
            timeZone = utc
        )
        assertNull(staleRestored.notifyPayloadJson)
        assertEquals(tNext1900, staleRestored.nextAlarm!!.triggerAtMillis)
    }
}
