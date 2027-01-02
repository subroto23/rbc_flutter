package com.rbc15.rbc

import android.graphics.Bitmap
import android.net.http.SslError
import android.os.Build
import android.os.Message
import android.view.KeyEvent
import android.view.ViewGroup
import android.webkit.ClientCertRequest
import android.webkit.HttpAuthHandler
import android.webkit.RenderProcessGoneDetail
import android.webkit.SafeBrowsingResponse
import android.webkit.SslErrorHandler
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.annotation.RequiresApi
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * Android side of lib/core/services/web_guard.dart.
 *
 * A phone short of memory ends the separate process that draws web pages. Unless the app says it has
 * dealt with that, Android then ends the whole app. webview_flutter does not, so its client is wrapped here.
 */
object WebGuard {
    fun register(engine: FlutterEngine) {
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "rbc/web_guard")
        channel.setMethodCallHandler { call, result ->
            if (call.method != "guard") return@setMethodCallHandler result.notImplemented()
            val id = (call.arguments as Number).toLong()
            val web = WebViewFlutterAndroidExternalApi.getWebView(engine, id)
            if (Build.VERSION.SDK_INT >= 26 && web != null && web.webViewClient !is Client) {
                web.webViewClient = Client(web.webViewClient) { channel.invokeMethod("gone", id) }
            }
            result.success(null)
        }
    }

    /** Passes everything on to the plugin's own client, except the end of the drawing process. */
    @RequiresApi(26)
    private class Client(private val inner: WebViewClient, private val onGone: () -> Unit) : WebViewClient() {
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            (view.parent as? ViewGroup)?.removeView(view)
            onGone()
            return true
        }

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = inner.shouldOverrideUrlLoading(view, request)
        override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) = inner.onPageStarted(view, url, favicon)
        override fun onPageFinished(view: WebView, url: String) = inner.onPageFinished(view, url)
        override fun onPageCommitVisible(view: WebView, url: String) = inner.onPageCommitVisible(view, url)
        override fun onLoadResource(view: WebView, url: String) = inner.onLoadResource(view, url)
        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? = inner.shouldInterceptRequest(view, request)
        override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) = inner.onReceivedError(view, request, error)
        override fun onReceivedHttpError(view: WebView, request: WebResourceRequest, response: WebResourceResponse) = inner.onReceivedHttpError(view, request, response)
        override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) = inner.onReceivedSslError(view, handler, error)
        override fun onReceivedClientCertRequest(view: WebView, request: ClientCertRequest) = inner.onReceivedClientCertRequest(view, request)
        override fun onReceivedHttpAuthRequest(view: WebView, handler: HttpAuthHandler, host: String, realm: String) = inner.onReceivedHttpAuthRequest(view, handler, host, realm)
        override fun onReceivedLoginRequest(view: WebView, realm: String, account: String?, args: String) = inner.onReceivedLoginRequest(view, realm, account, args)
        override fun onFormResubmission(view: WebView, dontResend: Message, resend: Message) = inner.onFormResubmission(view, dontResend, resend)
        override fun doUpdateVisitedHistory(view: WebView, url: String, isReload: Boolean) = inner.doUpdateVisitedHistory(view, url, isReload)
        override fun shouldOverrideKeyEvent(view: WebView, event: KeyEvent) = inner.shouldOverrideKeyEvent(view, event)
        override fun onUnhandledKeyEvent(view: WebView, event: KeyEvent) = inner.onUnhandledKeyEvent(view, event)
        override fun onScaleChanged(view: WebView, oldScale: Float, newScale: Float) = inner.onScaleChanged(view, oldScale, newScale)

        @RequiresApi(27)
        override fun onSafeBrowsingHit(view: WebView, request: WebResourceRequest, threatType: Int, callback: SafeBrowsingResponse) = inner.onSafeBrowsingHit(view, request, threatType, callback)
    }
}
