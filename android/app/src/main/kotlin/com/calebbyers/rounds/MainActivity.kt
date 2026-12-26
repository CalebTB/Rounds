package com.calebbyers.rounds

import android.content.Intent
import android.os.Bundle
import com.calebbyers.rounds.answer.AnswerTap
import com.calebbyers.rounds.answer.AnswerTapChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * The app's one screen, which Flutter draws in. It also hands Dart the tap
 * on a notification Rounds drew itself (act-1, [AnswerTapChannel]): the tap
 * that opened the app, and each one after it.
 */
class MainActivity : FlutterActivity() {
    private var taps: AnswerTapChannel? = null
    private var openedBy: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Read first: Flutter's engine is set up inside super.onCreate. Not
        // when Android is putting the screen back, which hands over the
        // same intent again.
        if (savedInstanceState == null) openedBy = AnswerTap.dataOf(intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = AnswerTapChannel(flutterEngine.dartExecutor.binaryMessenger)
        openedBy?.let(channel::tapped)
        openedBy = null
        taps = channel
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        taps?.close()
        taps = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        AnswerTap.dataOf(intent)?.let { taps?.tapped(it) }
    }
}
