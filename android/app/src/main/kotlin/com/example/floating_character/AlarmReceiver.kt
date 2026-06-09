package com.example.floating_character

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val title = intent.getStringExtra("title") ?: "Reminder"
        val message = intent.getStringExtra("message") ?: ""
        val animation = intent.getStringExtra("animation") ?: "assets/wave.json"
        val sound = intent.getStringExtra("sound") ?: "birds"
        val hardBlock = intent.getBooleanExtra("hardBlock", false)
        val reminderId = intent.getIntExtra("reminderId", 0)
        val isRepeating = intent.getBooleanExtra("isRepeating", false)
        val repeatType = intent.getStringExtra("repeatType") ?: "none"

        // Start alarm overlay service
        val serviceIntent = Intent(context, AlarmOverlayService::class.java).apply {
            action = "SHOW_ALARM"
            putExtra("title", title)
            putExtra("message", message)
            putExtra("animation", animation)
            putExtra("sound", sound)
            putExtra("hardBlock", hardBlock)
            putExtra("reminderId", reminderId)
            putExtra("isRepeating", isRepeating)
            putExtra("repeatType", repeatType)
        }

        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
