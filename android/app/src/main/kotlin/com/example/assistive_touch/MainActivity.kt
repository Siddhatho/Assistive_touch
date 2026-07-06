package com.example.assistive_touch

import android.content.Context
import android.os.PowerManager
import android.provider.Settings
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.assistive_touch/battery").setMethodCallHandler { call, result ->
            when (call.method) {
                "isBatteryOptimized" -> {
                    val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                    // Returns true if the system is optimizing power (NOT whitelisted yet)
                    val isIgnoring = powerManager.isIgnoringBatteryOptimizations(packageName)
                    result.success(!isIgnoring)
                }
                "requestExemption" -> {
                    val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                        data = Uri.parse("package:$packageName")
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}

