package com.studyhub.studyhub_flutter

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

class StudyHubAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            rescheduleSavedAlarms(context)
            return
        }

        val id = intent.getIntExtra("alarm_id", 0)
        val title = intent.getStringExtra("title") ?: "StudyHub"
        val body = intent.getStringExtra("body") ?: ""
        showNotification(context, id, title, body)
        removeSavedAlarm(context, id)
    }

    companion object {
        private const val CHANNEL_ID = "studyhub_alarms"
        private const val PREFS_NAME = "studyhub_exact_alarms"
        private const val KEY_ALARMS = "alarms_json"

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_ID,
                        "StudyHub Alerts",
                        NotificationManager.IMPORTANCE_HIGH
                    )
                    ch.enableVibration(true)
                    mgr.createNotificationChannel(ch)
                }
            }
        }

        fun showNotification(context: Context, id: Int, title: String, body: String) {
            ensureChannel(context)
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val contentPi = if (launchIntent != null) {
                PendingIntent.getActivity(
                    context,
                    id,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            } else {
                null
            }

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                android.app.Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                android.app.Notification.Builder(context)
            }
                .setSmallIcon(context.applicationInfo.icon)
                .setContentTitle(title)
                .setContentText(body)
                .setAutoCancel(true)

            if (contentPi != null) {
                builder.setContentIntent(contentPi)
            }

            val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            mgr.notify(id, builder.build())
        }

        fun scheduleExact(
            context: Context,
            id: Int,
            triggerAtMs: Long,
            title: String,
            body: String,
            persist: Boolean = true
        ) {
            if (triggerAtMs <= System.currentTimeMillis()) return
            val alarmMgr = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, StudyHubAlarmReceiver::class.java).apply {
                putExtra("alarm_id", id)
                putExtra("title", title)
                putExtra("body", body)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmMgr.canScheduleExactAlarms()) {
                    alarmMgr.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmMgr.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                } else {
                    alarmMgr.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                }
            } catch (_: SecurityException) {
                alarmMgr.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            }

            if (persist) {
                saveAlarm(context, id, triggerAtMs, title, body)
            }
        }

        fun cancelAlarm(context: Context, id: Int) {
            val alarmMgr = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, StudyHubAlarmReceiver::class.java)
            val pi = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) {
                alarmMgr.cancel(pi)
                pi.cancel()
            }
            removeSavedAlarm(context, id)
        }

        private fun saveAlarm(context: Context, id: Int, triggerAtMs: Long, title: String, body: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString(KEY_ALARMS, "[]") ?: "[]")
            val next = JSONArray()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optInt("id") != id) {
                    next.put(obj)
                }
            }
            next.put(JSONObject().apply {
                put("id", id)
                put("triggerAtMs", triggerAtMs)
                put("title", title)
                put("body", body)
            })
            prefs.edit().putString(KEY_ALARMS, next.toString()).apply()
        }

        private fun removeSavedAlarm(context: Context, id: Int) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString(KEY_ALARMS, "[]") ?: "[]")
            val next = JSONArray()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optInt("id") != id) {
                    next.put(obj)
                }
            }
            prefs.edit().putString(KEY_ALARMS, next.toString()).apply()
        }

        fun rescheduleSavedAlarms(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString(KEY_ALARMS, "[]") ?: "[]")
            val now = System.currentTimeMillis()
            val kept = JSONArray()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val id = obj.optInt("id")
                val triggerAt = obj.optLong("triggerAtMs")
                val title = obj.optString("title", "StudyHub")
                val body = obj.optString("body", "")
                if (triggerAt > now) {
                    scheduleExact(context, id, triggerAt, title, body, persist = false)
                    kept.put(obj)
                }
            }
            prefs.edit().putString(KEY_ALARMS, kept.toString()).apply()
        }
    }
}
