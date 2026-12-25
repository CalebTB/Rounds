package com.calebbyers.rounds

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        Act0.activityEverCreated = true
        super.onCreate(savedInstanceState)
    }

    // act-0, the phone test (throwaway, never merged).
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rounds/act0")
            .setMethodCallHandler { call, result ->
                if (call.method == "arm") {
                    Act0.arm(
                        applicationContext,
                        call.argument<String>("url")!!,
                        call.argument<String>("key")!!,
                        call.argument<String>("sessionKey")!!,
                    )
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
