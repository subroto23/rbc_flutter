package com.rbc15.rbc

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.MediaStore
import android.view.WindowManager
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import kotlin.concurrent.thread

/** The app's only screen. Launchers open it through the aliases in the manifest, one per icon stage. */
class HostActivity : FlutterActivity() {
    override fun onStart() {
        super.onStart()
        LauncherMood.opened(this)
    }

    override fun onStop() {
        super.onStop()
        LauncherMood.left(this)
    }

    /**
     * The Menu key (old phones, keyboards, TV remotes) opens an empty menu window over the app, and on
     * Android 10 that window keeps every touch from then on. The app has no such menu, so the key does nothing.
     */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean =
        event.keyCode == KeyEvent.KEYCODE_MENU || super.dispatchKeyEvent(event)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AppUpdateChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        TvCastChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        WebGuard.register(flutterEngine)
        // টিভির রিমোট খোলা থাকলে পর্দা নেভে না
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rbc/screen").setMethodCallHandler { call, result ->
            if (call.method == "keepOn") {
                if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                result.success(null)
            } else result.notImplemented()
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rbc/files").setMethodCallHandler { call, result ->
            when (call.method) {
                "save" -> {
                    val path = call.argument<String>("path")!!
                    val name = call.argument<String>("name")!!
                    val mime = call.argument<String>("mime")!!
                    val main = Handler(Looper.getMainLooper())
                    thread {
                        try {
                            val uri = saveToDownloads(File(path), name, mime)
                            main.post { result.success(uri) }
                        } catch (e: Exception) {
                            main.post { result.error("save_failed", e.message, null) }
                        }
                    }
                }
                "open" -> {
                    val intent = Intent(Intent.ACTION_VIEW)
                        .setDataAndType(Uri.parse(call.argument<String>("uri")!!), call.argument<String>("mime"))
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    }
                }
                "print" -> {
                    printPdf(
                        File(call.argument<String>("path")!!),
                        call.argument<String>("name")!!,
                        call.argument<Double>("width")!!,
                        call.argument<Double>("height")!!,
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun printPdf(file: File, name: String, widthMm: Double, heightMm: Double) {
        val mils = { mm: Double -> (mm / 25.4 * 1000).toInt() }
        val size = if (heightMm > 0) PrintAttributes.MediaSize.ISO_A4
        else PrintAttributes.MediaSize("rbc_roll", "${widthMm.toInt()} mm", mils(widthMm), mils(widthMm * 2.6))
        val adapter = object : PrintDocumentAdapter() {
            override fun onLayout(old: PrintAttributes?, new: PrintAttributes?, cancel: CancellationSignal?, callback: LayoutResultCallback, extras: Bundle?) {
                if (cancel?.isCanceled == true) callback.onLayoutCancelled()
                else callback.onLayoutFinished(PrintDocumentInfo.Builder(name).setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(), old != new)
            }

            override fun onWrite(pages: Array<out PageRange>?, out: ParcelFileDescriptor, cancel: CancellationSignal?, callback: WriteResultCallback) {
                try {
                    FileOutputStream(out.fileDescriptor).use { o -> file.inputStream().use { it.copyTo(o) } }
                    callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
                } catch (e: Exception) {
                    callback.onWriteFailed(e.message)
                }
            }
        }
        (getSystemService(PRINT_SERVICE) as PrintManager)
            .print(name, adapter, PrintAttributes.Builder().setMediaSize(size).setMinMargins(PrintAttributes.Margins.NO_MARGINS).build())
    }

    /** Android 10 থেকে কোনো অনুমতি ছাড়াই Downloads-এ রাখা যায়; আগের ফোনে null। */
    private fun saveToDownloads(file: File, name: String, mime: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, mime)
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/RBC")
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: error("no uri")
        try {
            contentResolver.openOutputStream(uri)!!.use { out -> file.inputStream().use { it.copyTo(out) } }
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
        } catch (e: Exception) {
            contentResolver.delete(uri, null, null)
            throw e
        }
        return uri.toString()
    }
}
