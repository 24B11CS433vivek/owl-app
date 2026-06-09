package com.example.floating_character

import android.app.*
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.view.*
import android.webkit.WebView
import android.webkit.WebSettings
import androidx.core.app.NotificationCompat

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null

    companion object {
        var currentFile: String = "idle.json"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "SHOW" -> {
                currentFile = intent.getStringExtra("file") ?: "idle.json"
                showOverlay()
            }
            "HIDE" -> hideOverlay()
            "SWITCH" -> {
                currentFile = intent.getStringExtra("file") ?: currentFile
                hideOverlay()
                showOverlay()
            }
        }
        return START_STICKY
    }

    private fun getAnimationName(file: String): String {
        return file.replace("assets/", "")
    }

    private fun showOverlay() {
        if (overlayView != null) {
            windowManager.removeView(overlayView)
            overlayView = null
        }

        startForeground(1, buildNotification())
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val inflater = LayoutInflater.from(this)
        overlayView = inflater.inflate(R.layout.overlay_layout, null)

        // Setup WebView to render Lottie
        val webView = overlayView!!.findViewById<WebView>(R.id.webView)
        webView.setBackgroundColor(0x00000000)
        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.allowFileAccessFromFileURLs = true
        settings.allowUniversalAccessFromFileURLs = true

        val animationName = getAnimationName(currentFile)
        val html = """
            <!DOCTYPE html>
            <html>
            <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                * { margin: 0; padding: 0; background: transparent; }
                body { background: transparent; overflow: hidden; }
                #lottie { width: 200px; height: 200px; }
            </style>
            </head>
            <body>
            <div id="lottie"></div>
            <script src="https://cdnjs.cloudflare.com/ajax/libs/bodymovin/5.12.2/lottie.min.js"></script>
            <script>
                var anim = lottie.loadAnimation({
                    container: document.getElementById('lottie'),
                    renderer: 'svg',
                    loop: true,
                    autoplay: true,
                    path: 'file:///android_asset/flutter_assets/assets/$animationName'
                });
            </script>
            </body>
            </html>
        """.trimIndent()

        webView.loadDataWithBaseURL("file:///android_asset/", html, "text/html", "UTF-8", null)

        val params = WindowManager.LayoutParams(
            200.dpToPx(), 200.dpToPx(),
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 100; y = 300
        }

        var ix = 0; var iy = 0; var tx = 0f; var ty = 0f
        overlayView!!.setOnTouchListener { _, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> { ix = params.x; iy = params.y; tx = e.rawX; ty = e.rawY; true }
                MotionEvent.ACTION_MOVE -> {
                    params.x = ix + (e.rawX - tx).toInt()
                    params.y = iy + (e.rawY - ty).toInt()
                    windowManager.updateViewLayout(overlayView, params); true
                }
                else -> false
            }
        }

        windowManager.addView(overlayView, params)
    }

    private fun hideOverlay() {
        overlayView?.let { windowManager.removeView(it); overlayView = null }
        stopForeground(true)
        stopSelf()
    }

    private fun buildNotification(): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel("overlay", "Overlay", NotificationManager.IMPORTANCE_LOW)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
        return NotificationCompat.Builder(this, "overlay")
            .setContentTitle("🦉 Owl is active")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .build()
    }

    private fun Int.dpToPx() = (this * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        super.onDestroy()
        overlayView?.let { windowManager.removeView(it) }
    }
}
