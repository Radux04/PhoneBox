package net.oxog.phonebox.deskpanel

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/** What the panel does when the computer's screen goes off or comes back. */
enum class ScreenFollow {
    NONE, DARKEN, WAKE;

    companion object {
        /**
         * [was] is the last known answer (null: none yet, so a panel opened while the computer sleeps is not darkened).
         * Only a panel that is in front darkens, and only a panel that darkened this way ([following]) wakes the phone.
         */
        fun step(was: Boolean?, off: Boolean, inFront: Boolean, following: Boolean) = when {
            off && was == false && inFront && !following -> DARKEN
            !off && following -> WAKE
            else -> NONE
        }

        /** Escaped quotes inside a JSON string can never match this. */
        fun isOff(state: String) = state.contains("\"screenOff\":true")
    }
}

/** Keeps the panel's connection alive while its screen is off, so the computer can light it again. Runs only meanwhile. */
class ScreenFollowService : Service() {
    private var wake: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            if (Build.VERSION.SDK_INT >= 34) startForeground(8, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            else startForeground(8, notification())
        } catch (_: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }
        // shortcut: a phone off its charger stops listening after 16 h, raise it if computers sleep longer than that
        if (wake == null) wake = (getSystemService(POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "PhoneBox:follow").apply { acquire(16 * 3_600_000L) }
        @Suppress("DEPRECATION") // its replacement only works with the screen on
        if (wifi == null) wifi = (applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager)
            ?.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "PhoneBox:follow")?.apply { acquire() }
        return START_NOT_STICKY
    }

    private fun notification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(NotificationChannel("follow", "PhoneBox", NotificationManager.IMPORTANCE_MIN))
            Notification.Builder(this, "follow")
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_MIN)
        }
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
        return builder.setSmallIcon(R.drawable.ic_tile).setContentTitle("PhoneBox").setContentIntent(open).setOngoing(true).build()
    }

    override fun onDestroy() {
        wake?.let { if (it.isHeld) it.release() }
        wifi?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }
}
