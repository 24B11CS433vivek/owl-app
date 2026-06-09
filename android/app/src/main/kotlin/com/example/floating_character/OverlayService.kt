package com.example.floating_character

import android.app.*
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.*
import android.webkit.WebView
import android.webkit.WebSettings
import androidx.core.app.NotificationCompat
import java.util.Calendar

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private var webView: WebView? = null
    private lateinit var prefs: SharedPreferences
    private var overlaySize: Int = 200
    private var currentParams: WindowManager.LayoutParams? = null
    private val handler = Handler(Looper.getMainLooper())

    companion object {
        var currentFile: String = "assets/idle.json"
    }

    // smart auto-animation check every 60 seconds
    private val autoAnimRunnable = object : Runnable {
        override fun run() {
            if (prefs.getBoolean("autoAnimations", true)) {
                checkAutoAnimation()
            }
            handler.postDelayed(this, 60000)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        prefs = getSharedPreferences("owl_prefs", MODE_PRIVATE)
        currentFile = prefs.getString("last_animation", "assets/idle.json") ?: "assets/idle.json"
        overlaySize = prefs.getFloat("overlaySize", 200f).toInt()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "SHOW" -> {
                currentFile = intent.getStringExtra("file") ?: currentFile
                prefs.edit().putString("last_animation", currentFile).apply()
                showOverlay()
                handler.post(autoAnimRunnable)
            }
            "HIDE" -> {
                handler.removeCallbacks(autoAnimRunnable)
                hideOverlay()
            }
            "SWITCH" -> {
                currentFile = intent.getStringExtra("file") ?: currentFile
                prefs.edit().putString("last_animation", currentFile).apply()
                if (overlayView != null) switchAnimationInPlace()
                else showOverlay()
            }
            "RESIZE" -> {
                val size = intent.getFloatExtra("size", 200f).toInt()
                overlaySize = size
                prefs.edit().putFloat("overlaySize", size.toFloat()).apply()
                resizeOverlay(size)
            }
            "AUTO_SWITCH" -> {
                val file = intent.getStringExtra("file") ?: return START_STICKY
                if (file != currentFile) {
                    currentFile = file
                    if (overlayView != null) switchAnimationInPlace()
                }
            }
        }
        return START_STICKY
    }

    private fun checkAutoAnimation() {
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)

        // time based auto animations
        val autoFile = when {
            hour in 5..7   -> "assets/wave.json"   // morning wake up
            hour in 8..11  -> "assets/study.json"  // study time
            hour in 12..13 -> "assets/dance.json"  // lunch
            hour in 14..17 -> "assets/study.json"  // afternoon work
            hour in 18..20 -> "assets/vibe.json"   // evening chill
            hour in 21..22 -> "assets/sleep.json"  // wind down
            hour >= 23 || hour < 5 -> "assets/sleep.json" // night
            else -> null
        }

        // app usage based
        val appFile = getForegroundAppAnimation()

        // app usage takes priority over time
        val finalFile = appFile ?: autoFile ?: return

        if (finalFile != currentFile) {
            currentFile = finalFile
            prefs.edit().putString("last_animation", currentFile).apply()
            switchAnimationInPlace()
        }
    }

    private fun getForegroundAppAnimation(): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return null
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val end = System.currentTimeMillis()
            val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, end - 5000, end)
            val pkg = stats?.maxByOrNull { it.lastTimeUsed }?.packageName ?: return null
            when {
                pkg.contains("youtube")  -> "assets/vibe.json"
                pkg.contains("spotify")  -> "assets/vibe.json"
                pkg.contains("netflix")  -> "assets/vibe.json"
                pkg.contains("music")    -> "assets/dance.json"
                pkg.contains("chrome")   -> "assets/study.json"
                pkg.contains("docs")     -> "assets/study.json"
                pkg.contains("calendar") -> "assets/popup.json"
                pkg.contains("clock")    -> "assets/wave.json"
                pkg.contains("camera")   -> "assets/wave.json"
                pkg.contains("gallery")  -> "assets/vibe.json"
                pkg.contains("maps")     -> "assets/spider.json"
                else -> null
            }
        } catch (e: Exception) { null }
    }

    private fun getAnimationName(file: String) = file.replace("assets/", "")

    private fun switchAnimationInPlace() {
        val animationName = getAnimationName(currentFile)
        val js = """
            anim.destroy();
            anim = lottie.loadAnimation({
                container: document.getElementById('lottie'),
                renderer: 'svg',
                loop: true,
                autoplay: true,
                path: 'file:///android_asset/flutter_assets/assets/$animationName'
            });
        """.trimIndent()
        webView?.post { webView?.evaluateJavascript(js, null) }
    }

    private fun resizeOverlay(size: Int) {
        currentParams?.let { params ->
            params.width = size.dpToPx()
            params.height = size.dpToPx()
            try {
                windowManager.updateViewLayout(overlayView, params)
            } catch (e: Exception) { }
        }
    }

    private fun showOverlay() {
        if (overlayView != null) {
            try { windowManager.removeView(overlayView) } catch (e: Exception) { }
            overlayView = null
            webView = null
        }

        startForeground(1, buildNotification())
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val inflater = LayoutInflater.from(this)
        overlayView = inflater.inflate(R.layout.overlay_layout, null)

        webView = overlayView!!.findViewById<WebView>(R.id.webView)
        webView!!.setBackgroundColor(0x00000000)
        val settings: WebSettings = webView!!.settings
        settings.javaScriptEnabled = true
        settings.allowFileAccessFromFileURLs = true
        settings.allowUniversalAccessFromFileURLs = true

        val animationName = getAnimationName(currentFile)
        val sizePx = overlaySize

        val html = """
            <!DOCTYPE html>
            <html>
            <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                * { margin: 0; padding: 0; background: transparent; }
                body { background: transparent; overflow: hidden;
                       display: flex; justify-content: center; align-items: center;
                       width: ${sizePx}px; height: ${sizePx}px; }
                #lottie { width: ${sizePx}px; height: ${sizePx}px; }
            </style>
            </head>
            <body>
            <div id="lottie"></div>
            <script src="file:///android_asset/flutter_assets/assets/lottie.min.js"></script>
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

        webView!!.loadDataWithBaseURL("file:///android_asset/", html, "text/html", "UTF-8", null)

        val params = WindowManager.LayoutParams(
            sizePx.dpToPx(), sizePx.dpToPx(),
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

        currentParams = params

        var ix = 0; var iy = 0; var tx = 0f; var ty = 0f
        var lastTapTime = 0L

        overlayView!!.setOnTouchListener { _, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> {
                    ix = params.x; iy = params.y
                    tx = e.rawX; ty = e.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = ix + (e.rawX - tx).toInt()
                    params.y = iy + (e.rawY - ty).toInt()
                    windowManager.updateViewLayout(overlayView, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    // double tap to minimize/maximize
                    val now = System.currentTimeMillis()
                    if (now - lastTapTime < 300) {
                        toggleSize(params)
                    }
                    lastTapTime = now
                    true
                }
                else -> false
            }
        }

        windowManager.addView(overlayView, params)
    }

    private fun toggleSize(params: WindowManager.LayoutParams) {
        val minSize = 60.dpToPx()
        val normalSize = overlaySize.dpToPx()
        val isMinimized = params.width == minSize

        params.width = if (isMinimized) normalSize else minSize
        params.height = if (isMinimized) normalSize else minSize

        try { windowManager.updateViewLayout(overlayView, params) } catch (e: Exception) { }
    }

    private fun hideOverlay() {
        overlayView?.let {
            try { windowManager.removeView(it) } catch (e: Exception) { }
            overlayView = null
            webView = null
        }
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
        handler.removeCallbacks(autoAnimRunnable)
        overlayView?.let { try { windowManager.removeView(it) } catch (e: Exception) { } }
    }
}
