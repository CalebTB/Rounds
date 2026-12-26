package com.calebbyers.rounds.answer

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * How a tap on a notification Rounds drew reaches Dart. Such a tap doesn't
 * come through `firebase_messaging` (`getInitialMessage`,
 * `onMessageOpenedApp`), which only knows the notifications Firebase drew.
 *
 * On the channel [NAME], each tap is a map of strings with the keys
 * `PushTarget.fromData` reads:
 * - Dart calls `openedApp` once it is listening, and gets the tap that
 *   opened the app, or null. A tap that came before Dart asked waits for
 *   that call.
 * - After that, each tap arrives as a call to `tap` on the Dart side.
 */
internal class AnswerTapChannel(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, NAME)
    private var waiting: Map<String, String>? = null
    private var listening = false

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == OPENED_APP) {
                listening = true
                result.success(waiting)
                waiting = null
            } else {
                result.notImplemented()
            }
        }
    }

    /** A tap on a notification, with where it goes. */
    fun tapped(data: Map<String, String>) {
        if (listening) channel.invokeMethod(TAP, data) else waiting = data
    }

    /** Stops answering Dart, when its engine goes away. */
    fun close() = channel.setMethodCallHandler(null)

    companion object {
        const val NAME = "com.calebbyers.rounds/answer_taps"
        const val OPENED_APP = "openedApp"
        const val TAP = "tap"
    }
}
