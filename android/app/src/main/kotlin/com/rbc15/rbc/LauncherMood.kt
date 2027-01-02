package com.rbc15.rbc

import android.app.Activity
import android.app.ActivityManager
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import androidx.annotation.RequiresApi
import java.io.File

/**
 * অ্যাপ কিছুদিন না খুললে লঞ্চারের আইকন ধাপে ধাপে বদলায়; খুললে আবার আগের মতো।
 *
 * Everything stays on the phone: the only thing kept is the time the app was last on screen.
 * Android closes a task that was opened through a launcher entry when that entry is switched off. So the entries of
 * the later stages go through [WakeActivity], and the icon changes only once the app is no longer showing.
 */
object LauncherMood {
    private class Stage(val alias: String, val afterDays: Int)

    private val stages = listOf(
        Stage("MainActivity", 0),
        Stage("IconStage1", 2),
        Stage("IconStage2", 4),
        Stage("IconStage3", 7),
        Stage("IconStage4", 14),
    )

    private const val DAY = 24 * 60 * 60 * 1000L
    private const val LAST_OPEN = "last_open"
    private const val SETTLE = 1_000L
    private const val RETRY = 15 * 60 * 1000L

    private val handler = Handler(Looper.getMainLooper())
    private var showing = false

    fun opened(context: Context) = safely {
        showing = true
        handler.removeCallbacksAndMessages(null)
        touch(context)
    }

    fun left(context: Context) = safely {
        val app = context.applicationContext
        showing = false
        touch(app)
        if (current(app) == 0) return@safely schedule(app)
        // The alarm is for phones that freeze or end the app before the handler runs.
        alarm(app, System.currentTimeMillis() + RETRY)
        handler.postDelayed({ refresh(app) }, SETTLE)
    }

    /** The icon is a nicety: whatever a phone refuses here, the app itself must go on. */
    private inline fun safely(work: () -> Unit) = try {
        work()
    } catch (e: Exception) {
        Log.w("LauncherMood", "skipped", e)
        Unit
    }

    /** Puts on the stage that fits now, unless the app is in use, and plans the next change. */
    fun refresh(context: Context) {
        val app = context.applicationContext
        try {
            val stage = due(app)
            if (stage != current(app)) {
                if (busy(app)) return alarm(app, System.currentTimeMillis() + RETRY)
                wear(app, stage)
            }
        } catch (e: Exception) {
            Log.w("LauncherMood", "icon not changed", e)
        }
        safely { schedule(app) }
    }

    private fun prefs(context: Context) = context.getSharedPreferences("launcher_mood", Context.MODE_PRIVATE)

    private fun touch(context: Context) =
        prefs(context).edit().putLong(LAST_OPEN, System.currentTimeMillis()).apply()

    /** A missing time (first run after an update) or one in the future (the clock was moved) counts as now. */
    private fun lastOpen(context: Context): Long {
        val now = System.currentTimeMillis()
        val saved = prefs(context).getLong(LAST_OPEN, Long.MAX_VALUE)
        if (saved <= now) return saved
        touch(context)
        return now
    }

    private fun due(context: Context): Int {
        val days = (System.currentTimeMillis() - lastOpen(context)) / DAY
        return stages.indexOfLast { days >= it.afterDays }
    }

    private fun component(context: Context, stage: Int) =
        ComponentName(context.packageName, "com.rbc15.rbc.${stages[stage].alias}")

    private fun isOn(context: Context, stage: Int) =
        when (context.packageManager.getComponentEnabledSetting(component(context, stage))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> stage == 0
            else -> false
        }

    /** The stage that is on; -1 when none or several are, so that the next refresh repairs it. */
    private fun current(context: Context) = stages.indices.filter { isOn(context, it) }.singleOrNull() ?: -1

    /** On screen, or waiting for something it opened on top of itself (photo picker, sign-in), or updating. */
    private fun busy(context: Context): Boolean {
        if (showing) return true
        val tasks = (context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).appTasks
        if (tasks.any { it.taskInfo.topActivity?.packageName.let { top -> top != null && top != context.packageName } }) return true
        // Just left by locking the phone: the app is what comes back when it is unlocked.
        val awake = (context.getSystemService(Context.POWER_SERVICE) as PowerManager).isInteractive
        if (!awake && System.currentTimeMillis() - lastOpen(context) < RETRY - 60_000) return true
        val updates = File(context.cacheDir, "app_update").listFiles().orEmpty()
        return updates.any { System.currentTimeMillis() - it.lastModified() < RETRY }
    }

    private fun wear(context: Context, stage: Int) {
        // New one on first, so that there is never a moment without an icon.
        set(context, stage, true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N_MR1) {
            try {
                moveShortcuts(context, component(context, stage))
            } catch (e: Exception) {
                Log.w("LauncherMood", "shortcuts not moved", e)
            }
        }
        for (other in stages.indices) if (other != stage && isOn(context, other)) set(context, other, false)
    }

    private fun set(context: Context, stage: Int, on: Boolean) = context.packageManager.setComponentEnabledSetting(
        component(context, stage),
        if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
        PackageManager.DONT_KILL_APP,
    )

    /** Long-press shortcuts belong to one launcher entry and are dropped with it, so hand them to the new one. */
    @RequiresApi(Build.VERSION_CODES.N_MR1)
    private fun moveShortcuts(context: Context, entry: ComponentName) {
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        fun moved(old: ShortcutInfo): ShortcutInfo? {
            val intent = old.intent ?: return null
            return ShortcutInfo.Builder(context, old.id)
                .setActivity(entry)
                .setShortLabel(old.shortLabel ?: return null)
                .setLongLabel(old.longLabel ?: old.shortLabel!!)
                .setRank(old.rank)
                .setIcon(Icon.createWithResource(context, R.mipmap.ic_launcher))
                // The screen itself never gets switched off, unlike the entry the shortcut was made with.
                .setIntent(Intent(intent).setClass(context, HostActivity::class.java))
                .build()
        }
        val pinned = manager.pinnedShortcuts.filter { it.isEnabled }.mapNotNull(::moved)
        manager.dynamicShortcuts = manager.dynamicShortcuts.mapNotNull(::moved)
        if (pinned.isNotEmpty()) manager.updateShortcuts(pinned)
    }

    private fun schedule(context: Context) {
        val last = lastOpen(context)
        val now = System.currentTimeMillis()
        stages.map { last + it.afterDays * DAY }.firstOrNull { it > now }?.let { alarm(context, it) }
    }

    /** Within an hour of [at], and without waking the phone: no extra permission, no battery cost. */
    private fun alarm(context: Context, at: Long) {
        val intent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, LauncherMoodReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager)
            .setWindow(AlarmManager.RTC, at, AlarmManager.INTERVAL_HOUR, intent)
    }
}

/** Alarm, phone restart and app update all end up here. */
class LauncherMoodReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = LauncherMood.refresh(context)
}

/** What the icons of stages 1 to 4 open: it passes on to the real screen, in a task that outlives the icon. */
class WakeActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startActivity(Intent(this, HostActivity::class.java).setAction(Intent.ACTION_MAIN).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        finish()
    }
}
