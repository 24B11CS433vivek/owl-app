package com.example.floating_character

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val OVERLAY_CHANNEL = "com.example.floating_character/overlay"
    private val INSTALL_CHANNEL = "com.example.floating_character/install"
    private val ALARM_CHANNEL = "com.example.floating_character/alarm"
    private val SCREEN_CHANNEL = "com.example.floating_character/screentime"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OVERLAY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showOverlay" -> {
                        val file = call.argument<String>("file") ?: "assets/idle.json"
                        startService(Intent(this, OverlayService::class.java).apply {
                            action = "SHOW"
                            putExtra("file", file)
                        })
                        result.success(true)
                    }
                    "hideOverlay" -> {
                        startService(Intent(this, OverlayService::class.java).apply { action = "HIDE" })
                        result.success(true)
                    }
                    "switchAnimation" -> {
                        val file = call.argument<String>("file") ?: "assets/idle.json"
                        startService(Intent(this, OverlayService::class.java).apply {
                            action = "SWITCH"
                            putExtra("file", file)
                        })
                        result.success(true)
                    }
                    "updateSize" -> {
                        val size = call.argument<Double>("size") ?: 200.0
                        startService(Intent(this, OverlayService::class.java).apply {
                            action = "RESIZE"
                            putExtra("size", size.toFloat())
                        })
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // Keep other channels minimal for now to reduce errors
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, INSTALL_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "installApk") result.success(true)
                else result.notImplemented()
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL)
            .setMethodCallHandler { call, result -> result.success(true) }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_CHANNEL)
            .setMethodCallHandler { call, result -> result.success(true) }
    }
}
