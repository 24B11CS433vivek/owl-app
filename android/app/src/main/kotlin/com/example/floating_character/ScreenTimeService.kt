package com.example.floating_character

import android.app.*
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.*
import android.webkit.WebView
import android.webkit.WebSettings
import androidx.core.app.NotificationCompat

class ScreenTimeService : Service() {

    private lateinit var windowManager: WindowManager
    private var blockView: View? = null
    private val handler = Handler(Looper.getMainLooper())
    private var isBlockShowing = false
    private var currentBlockedPackage = ""

    private val checkRunnable = object : Runnable {
        override fun run() {
            checkForegroundApp()
            handler.postDelayed(this, 5000) // check every 5 seconds
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "START" -> {
                startForeground(3, buildNotification())
                handler.post(checkRunnable)
            }
            "STOP" -> {
                handler.removeCallbacks(checkRunnable)
                hideBlock()
                stopForeground(true)
                stopSelf()
            }
            "UNBLOCK" -> {
                hideBlock()
            }
        }
        return START_STICKY
    }

    private fun checkForegroundApp() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return

        val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val endTime = System.currentTimeMillis()
        val startTime = endTime - (24 * 60 * 60 * 1000) // last 24 hours

        val stats = usageStatsManager.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY, startTime, endTime
        )

        // get current foreground app
        val foregroundApp = stats
            ?.filter { it.lastTimeUsed > (endTime - 5000) }
            ?.maxByOrNull { it.lastTimeUsed }
            ?.packageName ?: return

        // skip our own app
        if (foregroundApp == packageName) return

        // check rules from shared prefs
        val prefs = getSharedPreferences("screen_time_rules", Context.MODE_PRIVATE)
        val allRules = prefs.all

        for ((key, value) in allRules) {
            if (!key.startsWith("rule_")) continue
            val parts = (value as? String)?.split("|") ?: continue
            if (parts.size < 3) continue

            val packageName = parts[0]
            val limitMinutes = parts[1].toLongOrNull() ?: continue
            val isActive = parts[2] == "1"

            if (!isActive || packageName != foregroundApp) continue

            // calculate today's usage for this app
            val appStats = stats.filter { it.packageName == packageName }
            val totalMinutes = appStats.sumOf { it.totalTimeInForeground } / 60000

            // warn at 80% of limit
            val warnAt = (limitMinutes * 0.8).toLong()

            if (totalMinutes >= limitMinutes) {
                // hard block
                if (!isBlockShowing || currentBlockedPackage != packageName) {
                    showBlock(packageName, totalMinutes, limitMinutes)
                }
            } else if (totalMinutes >= warnAt) {
                // warn
                sendWarningNotification(packageName, limitMinutes - totalMinutes)
            }
        }
    }

    private fun showBlock(packageName: String, usedMinutes: Long, limitMinutes: Long) {
        if (isBlockShowing) return
        isBlockShowing = true
        currentBlockedPackage = packageName

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val inflater = LayoutInflater.from(this)
        blockView = inflater.inflate(R.layout.block_overlay_layout, null)

        // Setup WebView with angry animation
        val webView = blockView!!.findViewById<WebView>(R.id.blockWebView)
        webView.setBackgroundColor(0x00000000)
        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.allowFileAccessFromFileURLs = true
        settings.allowUniversalAccessFromFileURLs = true

        val html = """
            <!DOCTYPE html>
            <html>
            <head>
            <style>
                * { margin: 0; padding: 0; background: transparent; }
                body { background: transparent; overflow: hidden;
                       display: flex; justify-content: center; align-items: center;
                       width: 100vw; height: 60vh; }
                #lottie { width: 250px; height: 250px; }
            </style>
            </head>
            <body>
            <div id="lottie"></div>
            <script src="file:///android_asset/flutter_assets/assets/lottie.min.js"></script>
            <script>
                lottie.loadAnimation({
                    container: document.getElementById('lottie'),
                    renderer: 'svg',
                    loop: true,
                    autoplay: true,
                    path: 'file:///android_asset/flutter_assets/assets/angry.json'
                });
            </script>
            </body>
            </html>
        """.trimIndent()

        webView.loadDataWithBaseURL("file:///android_asset/", html, "text/html", "UTF-8", null)

        // message
        val msgView = blockView!!.findViewById<android.widget.TextView>(R.id.blockMessage)
        msgView.text = "🦉 Screen time limit reached!\nYou've used $usedMinutes/$limitMinutes minutes today."

        // unblock button
        val unblockBtn = blockView!!.findViewById<android.widget.Button>(R.id.unblockButton)
        unblockBtn.setOnClickListener { hideBlock() }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        )

        windowManager.addView(blockView, params)
    }

    private fun hideBlock() {
        blockView?.let {
            try { windowManager.removeView(it) } catch (e: Exception) { }
            blockView = null
        }
        isBlockShowing = false
        currentBlockedPackage = ""
    }

    private fun sendWarningNotification(packageName: String, minutesLeft: Long) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel("screentime", "Screen Time",
                NotificationManager.IMPORTANCE_HIGH)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
        val notification = NotificationCompat.Builder(this, "screentime")
            .setContentTitle("⚠️ Screen Time Warning")
            .setContentText("$packageName — $minutesLeft minutes left!")
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .build()
        getSystemService(NotificationManager::class.java).notify(8888, notification)
    }

    private fun buildNotification(): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel("screentime_service", "Screen Time Monitor",
                NotificationManager.IMPORTANCE_LOW)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
        return NotificationCompat.Builder(this, "screentime_service")
            .setContentTitle("🦉 Owl is watching your screen time")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .build()
    }

    override fun onDestroy() {
        super.onDestroy()
        handler.removeCallbacks(checkRunnable)
        hideBlock()
    }
}
