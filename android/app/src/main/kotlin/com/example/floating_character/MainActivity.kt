package com.example.floating_character

import android.content.Intent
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Overlay channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OVERLAY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "showOverlay" -> {
                    if (Settings.canDrawOverlays(this)) {
                        val file = call.argument<String>("file") ?: "assets/idle.json"
                        startService(Intent(this, OverlayService::class.java).apply {
                            action = "SHOW"
                            putExtra("file", file)
                        })
                        result.success(true)
                    } else {
                        startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                        result.success(false)
                    }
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
                else -> result.notImplemented()
            }
        }

        // Install channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, INSTALL_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "installApk") {
                val path = call.argument<String>("path")
                if (path != null) {
                    val file = File(path)
                    val uri = FileProvider.getUriForFile(
                        this,
                        "$packageName.provider",
                        file
                    )
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                } else {
                    result.error("ERROR", "Path is null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
