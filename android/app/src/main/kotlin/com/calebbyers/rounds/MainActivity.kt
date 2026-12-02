package com.calebbyers.rounds

import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Check your email's "Open mail app" (Sprint 4, decision 9). The
        // Dart side is lib/core/mail/phone_mail_app_opener.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MAIL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    OPEN_MAIL_APP -> result.success(openMailApp())
                    else -> result.notImplemented()
                }
            }
    }

    /// Opens the email app the person uses, at its inbox. False when the
    /// phone has none.
    private fun openMailApp(): Boolean {
        val intent = Intent.makeMainSelectorActivity(
            Intent.ACTION_MAIN,
            Intent.CATEGORY_APP_EMAIL,
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(intent)
            true
        } catch (notFound: ActivityNotFoundException) {
            false
        }
    }

    private companion object {
        const val MAIL_CHANNEL = "rounds/mail_app"
        const val OPEN_MAIL_APP = "openMailApp"
    }
}
