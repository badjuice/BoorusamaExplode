package com.bbflight.background_downloader

import android.content.Context
import androidx.core.app.NotificationManagerCompat
import android.util.Log
import androidx.work.WorkerParameters
import kotlinx.coroutines.delay
import kotlinx.serialization.json.Json

/**
 * Worker that updates the notification for a task, given a
 * NotificationConfig and a TaskStatus.
 *
 * Used to update a task notification initiated from the Dart side, when
 * no actual TaskWorker is active for the task, e.g. when failing for the
 * last time on retry.  We need a [TaskWorker] in order to call the
 * [NotificationService] to update the associated notification.
 *
 * Note this implementation is only valid for two situations:
 * - taskStatus is null -> deletes the notification
 * - taskStatus is TaskStatus.failed -> displays error notification if needed
 */
class UpdateNotificationWorker(applicationContext: Context, workerParams: WorkerParameters) :
    TaskWorker(applicationContext, workerParams) {

    companion object {
        const val keyTaskStatusOrdinal = "taskStatusOrdinal"
        const val uniqueWorkName = "com.bbflight.background_downloader.notificationUpdates"
    }

    override suspend fun doWork(): Result {
        // Older requests carried their update as input data.
        inputData.getString(keyTask)?.let { taskJson ->
            apply(
                PendingNotificationUpdate(
                    taskJson,
                    inputData.getString(keyNotificationConfig),
                    inputData.getInt(keyTaskStatusOrdinal, -1).takeIf { it != -1 }
                )
            )
        }
        // Drain twice with a pause, so updates added while this worker is
        // finishing (when a new request would be dropped as a duplicate) are
        // still shown.
        repeat(2) {
            while (true) {
                val update = NotificationService.pendingNotificationUpdates.poll() ?: break
                try {
                    apply(update)
                } catch (e: Exception) {
                    Log.w(BDPlugin.TAG, "Notification update failed: ${e.javaClass.simpleName}")
                }
            }
            delay(300)
        }
        return Result.success()
    }

    private suspend fun apply(update: PendingNotificationUpdate) {
        task = bdJson.decodeFromString(update.taskJson)
        notificationConfigJsonString = update.notificationConfigJson
        notificationConfig =
            if (notificationConfigJsonString != null) bdJson.decodeFromString(notificationConfigJsonString!!) else null
        notificationId = task.taskId.hashCode()
        val ordinal = update.taskStatusOrdinal
        if (ordinal == null) {
            with(NotificationManagerCompat.from(applicationContext)) {
                cancel(notificationId)
            }
        } else {
            NotificationService.updateNotification(this, TaskStatus.entries[ordinal])
        }
    }
}
