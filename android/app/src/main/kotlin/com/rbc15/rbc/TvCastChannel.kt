package com.rbc15.rbc

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import androidx.annotation.RequiresApi
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.function.Consumer

/**
 * Android side of lib/features/cast/screen_cast.dart: opens the phone's own "show screen on a TV"
 * page, and tells Dart whether this app can be seen on another screen.
 */
class TvCastChannel private constructor(private val activity: Activity, messenger: BinaryMessenger) :
    DefaultLifecycleObserver, DisplayManager.DisplayListener {

    private val channel = MethodChannel(messenger, "rbc/tv_cast")
    private val displays = activity.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
    private val recording = try {
        if (Build.VERSION.SDK_INT >= 35) Recording(activity) { publish() } else null
    } catch (e: RuntimeException) { // a phone that refuses this must still open the app
        null
    }
    private var last: Boolean? = null

    init {
        displays.registerDisplayListener(this, Handler(Looper.getMainLooper()))
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "shown" -> result.success(shown())
                "open" -> result.success(open())
                "openHomeApp" -> result.success(openHomeApp())
                // A view flag, separate from the window flag that the TV remote (rbc/screen) sets and clears
                "keepOn" -> {
                    activity.window.decorView.keepScreenOn = call.arguments == true
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Miracast, Smart View and a cable add a presentation display. Android 15+ also reports screen capture. */
    private fun shown() =
        displays.getDisplays(DisplayManager.DISPLAY_CATEGORY_PRESENTATION).isNotEmpty() || recording?.visible == true

    private fun publish() {
        val now = shown()
        if (now == last) return
        last = now
        channel.invokeMethod("shown", now)
    }

    private fun open(): Boolean {
        val samsung = listOf(
            Intent("com.samsung.wfd.LAUNCH_WFD_PICKER_DLG"),
            Intent().setClassName("com.samsung.android.smartmirroring", "com.samsung.android.smartmirroring.CastingActivity"),
        )
        val common = listOf(Intent("android.settings.CAST_SETTINGS"), Intent("android.settings.WIFI_DISPLAY_SETTINGS"))
        return (if (Build.MANUFACTURER.equals("samsung", true)) samsung + common else common).any(::launch)
    }

    private fun openHomeApp(): Boolean =
        activity.packageManager.getLaunchIntentForPackage("com.google.android.apps.chromecast.app")?.let(::launch) ?: false

    private fun launch(intent: Intent) = try {
        activity.startActivity(intent)
        true
    } catch (e: Exception) { // not on this phone, or not open to other apps
        false
    }

    override fun onDisplayAdded(id: Int) = publish()
    override fun onDisplayRemoved(id: Int) = publish()
    override fun onDisplayChanged(id: Int) = publish()

    override fun onDestroy(owner: LifecycleOwner) {
        displays.unregisterDisplayListener(this)
        recording?.stop()
        channel.setMethodCallHandler(null)
    }

    @RequiresApi(35)
    private class Recording(activity: Activity, onChange: () -> Unit) {
        private val windows = activity.windowManager
        private val callback: Consumer<Int> = Consumer {
            visible = it == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
            onChange()
        }
        var visible: Boolean = windows.addScreenRecordingCallback(activity.mainExecutor, callback) == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
            private set

        fun stop() = windows.removeScreenRecordingCallback(callback)
    }

    companion object {
        fun register(activity: Activity, messenger: BinaryMessenger) {
            val cast = TvCastChannel(activity, messenger)
            (activity as? LifecycleOwner)?.lifecycle?.addObserver(cast)
        }
    }
}
