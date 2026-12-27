package com.calebbyers.rounds

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // limits-1 Part T, the emoji test: throwaway, never merged.
        EmojiTest.register(flutterEngine)
    }
}
