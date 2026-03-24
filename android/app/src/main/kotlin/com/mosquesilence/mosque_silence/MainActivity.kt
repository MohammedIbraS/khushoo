package com.mosquesilence.mosque_silence

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.mosquesilence/ringer"
    private var savedRingerMode: Int = AudioManager.RINGER_MODE_NORMAL

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasDndPermission" -> result.success(hasDndPermission())
                    "requestDndPermission" -> {
                        requestDndPermission()
                        result.success(null)
                    }
                    "silencePhone" -> {
                        silencePhone()
                        result.success(null)
                    }
                    "restoreRinger" -> {
                        restoreRinger()
                        result.success(null)
                    }
                    "getRingerMode" -> result.success(getRingerModeString())
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasDndPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.isNotificationPolicyAccessGranted
        } else {
            true
        }
    }

    private fun requestDndPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            startActivity(intent)
        }
    }

    private fun silencePhone() {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        // Save current mode before silencing
        savedRingerMode = audio.ringerMode
        if (hasDndPermission()) {
            audio.ringerMode = AudioManager.RINGER_MODE_SILENT
        }
    }

    private fun restoreRinger() {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (hasDndPermission()) {
            audio.ringerMode = savedRingerMode
        }
    }

    private fun getRingerModeString(): String {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return when (audio.ringerMode) {
            AudioManager.RINGER_MODE_SILENT -> "silent"
            AudioManager.RINGER_MODE_VIBRATE -> "vibrate"
            else -> "normal"
        }
    }
}
