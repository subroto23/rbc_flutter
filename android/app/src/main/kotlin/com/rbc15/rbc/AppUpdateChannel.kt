package com.rbc15.rbc

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Own subclass so the manifest entry never clashes with a plugin's FileProvider. */
class UpdateFileProvider : FileProvider()

/** Android side of lib/features/update: installed version, and installing a downloaded APK. */
object AppUpdateChannel {
    private const val NAME = "com.rbc15.rbc/update"
    private const val DIR = "app_update"
    private const val INSTALLED = "com.rbc15.rbc.UPDATE_INSTALLED"

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "info" -> result.success(
                        mapOf(
                            "versionCode" to versionCode(activity),
                            "versionName" to activity.packageManager.getPackageInfo(activity.packageName, 0).versionName,
                            "abis" to Build.SUPPORTED_ABIS.toList(),
                            "dir" to File(activity.cacheDir, DIR).apply { mkdirs() }.path,
                        ),
                    )
                    "canInstall" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || activity.packageManager.canRequestPackageInstalls(),
                    )
                    "openInstallSettings" -> {
                        activity.startActivity(
                            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")),
                        )
                        result.success(null)
                    }
                    "check" -> result.success(check(activity, call.argument<String>("path")!!))
                    "install" -> {
                        val uri = FileProvider.getUriForFile(
                            activity,
                            "${activity.packageName}.app_update",
                            File(call.argument<String>("path")!!),
                        )
                        activity.startActivity(
                            Intent(Intent.ACTION_VIEW)
                                .setDataAndType(uri, "application/vnd.android.package-archive")
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
                        )
                        result.success(null)
                    }
                    "installSession" -> installSession(activity, File(call.argument<String>("path")!!), result)
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("update", e.message, null)
            }
        }
    }

    /**
     * The second way to install: through a session of our own, because that one tells why it failed, while Android's
     * installer screen only says "App not installed". Answers with the reason; on success Android ends this app first.
     */
    private fun installSession(activity: Activity, apk: File, result: MethodChannel.Result) {
        val app = activity.applicationContext
        val main = Handler(Looper.getMainLooper())
        val installer = app.packageManager.packageInstaller
        var answered = false
        fun answer(status: Int, message: String?) = main.post {
            if (answered) return@post
            answered = true
            result.success(mapOf("status" to status, "message" to (message ?: "")))
        }
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
                if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                    @Suppress("DEPRECATION")
                    val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                    try {
                        activity.startActivity(confirm)
                        return
                    } catch (e: Exception) {
                        answer(PackageInstaller.STATUS_FAILURE, e.message)
                    }
                } else {
                    answer(status, intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE))
                }
                app.unregisterReceiver(this)
            }
        }
        ContextCompat.registerReceiver(app, receiver, IntentFilter(INSTALLED), ContextCompat.RECEIVER_NOT_EXPORTED)
        Thread {
            try {
                installer.mySessions.forEach { runCatching { installer.abandonSession(it.sessionId) } }
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                params.setAppPackageName(app.packageName)
                params.setSize(apk.length())
                val id = installer.createSession(params)
                installer.openSession(id).use { session ->
                    session.openWrite("app", 0, apk.length()).use { out ->
                        apk.inputStream().use { it.copyTo(out, 1 shl 16) }
                        session.fsync(out)
                    }
                    val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
                    val done = PendingIntent.getBroadcast(app, id, Intent(INSTALLED).setPackage(app.packageName), flags)
                    session.commit(done.intentSender)
                }
            } catch (e: Exception) {
                runCatching { app.unregisterReceiver(receiver) }
                answer(PackageInstaller.STATUS_FAILURE, e.message)
            }
        }.start()
    }

    @Suppress("DEPRECATION")
    private fun versionCode(activity: Activity): Long {
        val info = activity.packageManager.getPackageInfo(activity.packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
    }

    /**
     * "ok", "broken" (not a readable APK of this app) or "other_key" (signed with a different key,
     * so Android would refuse to install it over this app).
     */
    @Suppress("DEPRECATION")
    private fun check(activity: Activity, path: String): String {
        val pm = activity.packageManager
        val flag = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val apk = pm.getPackageArchiveInfo(path, flag) ?: return "broken"
        if (apk.packageName != activity.packageName) return "broken"
        val theirs = signers(apk)
        val ours = signers(pm.getPackageInfo(activity.packageName, flag))
        // Some Android versions do not report the signer of a file. Android itself still checks it.
        if (theirs.isEmpty() || ours.isEmpty()) return "ok"
        return if (theirs == ours) "ok" else "other_key"
    }

    @Suppress("DEPRECATION")
    private fun signers(info: PackageInfo): Set<String> {
        val list = if (Build.VERSION.SDK_INT >= 28) info.signingInfo?.apkContentsSigners else info.signatures
        return list?.map { it.toCharsString() }?.toSet() ?: emptySet()
    }
}
