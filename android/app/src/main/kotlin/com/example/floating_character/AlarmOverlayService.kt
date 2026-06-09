package com.example.floating_character

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.view.*
import android.webkit.WebView
import android.webkit.WebSettings
import androidx.core.app.NotificationCompat

class AlarmOverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private var mediaPlayer: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "SHOW_ALARM") {
            val title     = intent.getStringExtra("title") ?: "Reminder"
            val message   = intent.getStringExtra("message") ?: ""
            val animation = intent.getStringExtra("animation") ?: "assets/wave.json"
            val sound     = intent.getStringExtra("sound") ?: "birds"
            val hardBlock = intent.getBooleanExtra("hardBlock", false)
            val reminderId = intent.getIntExtra("reminderId", 0)
            showAlarmOverlay(title, message, animation, sound, hardBlock, reminderId)
        } else if (intent?.action == "DISMISS") {
            dismissAlarm()
        }
        return START_NOT_STICKY
    }

    private fun showAlarmOverlay(
        title: String,
        message: String,
        animation: String,
        sound: String,
        hardBlock: Boolean,
        reminderId: Int
    ) {
        startForeground(2, buildNotification(title))
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val inflater = LayoutInflater.from(this)
        overlayView = inflater.inflate(R.layout.alarm_overlay_layout, null)

        // Setup WebView
        val webView = overlayView!!.findViewById<WebView>(R.id.alarmWebView)
        webView.setBackgroundColor(0x00000000)
        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.allowFileAccessFromFileURLs = true
        settings.allowUniversalAccessFromFileURLs = true

        val animationName = animation.replace("assets/", "")
        val html = """
            <!DOCTYPE html>
            <html>
            <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                * { margin: 0; padding: 0; background: transparent; }
                body { background: transparent; overflow: hidden;
                       display: flex; justify-content: center; align-items: center;
                       width: 100vw; height: 100vh; }
                #lottie { width: 100vw; height: 100vh; }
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
                    path: 'file:///android_asset/flutter_assets/assets/$animationName'
                });
            </script>
            </body>
            </html>
        """.trimIndent()

        webView.loadDataWithBaseURL("file:///android_asset/", html, "text/html", "UTF-8", null)

        // Title text
        val titleView = overlayView!!.findViewById<android.widget.TextView>(R.id.alarmTitle)
        titleView.text = title

        // Message text
        val messageView = overlayView!!.findViewById<android.widget.TextView>(R.id.alarmMessage)
        messageView.text = message

        // Dismiss button
        val dismissBtn = overlayView!!.findViewById<android.widget.Button>(R.id.dismissButton)
        dismissBtn.setOnClickListener { dismissAlarm() }

        // Snooze button
        val snoozeBtn = overlayView!!.findViewById<android.widget.Button>(R.id.snoozeButton)
        snoozeBtn.setOnClickListener { snoozeAlarm(reminderId) }

        val flags = if (hardBlock) {
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
        } else {
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                WindowManager.LayoutParams.TYPE_PHONE,
            flags,
            PixelFormat.TRANSLUCENT
        )

        // Drag only if not hard block
        if (!hardBlock) {
            var ix = 0; var iy = 0; var tx = 0f; var ty = 0f
            overlayView!!.setOnTouchListener { _, e ->
                when (e.action) {
                    MotionEvent.ACTION_DOWN -> {
                        ix = params.x; iy = params.y
                        tx = e.rawX; ty = e.rawY; true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        params.x = ix + (e.rawX - tx).toInt()
                        params.y = iy + (e.rawY - ty).toInt()
                        windowManager.updateViewLayout(overlayView, params); true
                    }
                    else -> false
                }
            }
        }

        windowManager.addView(overlayView, params)

        // Play sound
        playSound(sound)
    }

    private fun playSound(sound: String) {
        try {
            mediaPlayer?.release()
            val prefs = getSharedPreferences("owl_prefs", Context.MODE_PRIVATE)
            val customSound = prefs.getString("customSound", null)

            if (customSound != null) {
                mediaPlayer = MediaPlayer().apply {
                    setDataSource(customSound)
                    isLooping = true
                    prepare()
                    start()
                }
            } else {
                val resId = when (sound) {
                    "birds"  -> R.raw.birds
                    "alarm"  -> R.raw.alarm
                    "notify" -> R.raw.notify
                    else     -> R.raw.birds
                }
                mediaPlayer = MediaPlayer.create(this, resId).apply {
                    isLooping = true
                    start()
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun snoozeAlarm(reminderId: Int) {
        // snooze 5 minutes
        val snoozeTime = System.currentTimeMillis() + (5 * 60 * 1000)
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, AlarmReceiver::class.java).apply {
            putExtra("reminderId", reminderId)
        }
        val pendingIntent = android.app.PendingIntent.getBroadcast(
            this, reminderId + 10000, intent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, snoozeTime, pendingIntent)
        dismissAlarm()
    }

    private fun dismissAlarm() {
        mediaPlayer?.stop()
        mediaPlayer?.release()
        mediaPlayer = null
        overlayView?.let {
            try { windowManager.removeView(it) } catch (e: Exception) { }
            overlayView = null
        }
        stopForeground(true)
        stopSelf()
    }

    private fun buildNotification(title: String): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel("alarm_overlay", "Alarms",
                NotificationManager.IMPORTANCE_HIGH)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
        return NotificationCompat.Builder(this, "alarm_overlay")
            .setContentTitle("🦉 $title")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .addAction(0, "Dismiss", getDismissPendingIntent())
            .build()
    }

    private fun getDismissPendingIntent(): android.app.PendingIntent {
        val intent = Intent(this, AlarmOverlayService::class.java).apply {
            action = "DISMISS"
        }
        return android.app.PendingIntent.getService(
            this, 0, intent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
    }

    override fun onDestroy() {
        super.onDestroy()
        mediaPlayer?.release()
        overlayView?.let {
            try { windowManager.removeView(it) } catch (e: Exception) { }
        }
    }
}
