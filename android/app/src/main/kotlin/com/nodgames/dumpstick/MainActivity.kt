package com.nodgames.controlsurvive

import android.os.Bundle
import com.google.android.gms.games.PlayGamesSdk
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Play Games proje kimliği ayarlanmadıysa SDK başlatılmaz ve bulut kaydı
    // kapalı kalır; böylece eksik yapılandırma oyunu çökertmez.
    private var playGamesReady = false

    override fun onCreate(savedInstanceState: Bundle?) {
        val projectId = getString(R.string.game_services_project_id).trim()
        if (projectId.isNotEmpty() && projectId != "0") {
            try {
                PlayGamesSdk.initialize(this)
                playGamesReady = true
            } catch (e: Exception) {
                playGamesReady = false
            }
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pod_fighter/cloud_save")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPlayGamesReady" -> result.success(playGamesReady)
                    else -> result.notImplemented()
                }
            }
    }
}
