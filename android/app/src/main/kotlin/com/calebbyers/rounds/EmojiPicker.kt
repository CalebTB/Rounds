package com.calebbyers.rounds

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.view.ContextThemeWrapper
import android.view.View
import androidx.emoji2.emojipicker.EmojiPickerView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Google's emoji picker (`androidx.emoji2:emoji2-emojipicker`), behind the
 * hold menu's seventh spot (limits-1 Part B): a view the app draws as a
 * panel under the lifted message
 * (`lib/features/chat/chat_emoji_picker.dart`).
 *
 * The app sends the colour it stands on (`ground`). The picker is made
 * light or dark from that colour, so it follows the app's own Appearance
 * choice and not only the phone's. Each emoji picked is passed to the app
 * as the picker gives it (`text`, on `rounds/emoji_keyboard`).
 */
object EmojiPicker {
    private const val CHANNEL = "rounds/emoji_keyboard"
    private const val VIEW = "rounds/emoji_picker"

    fun register(engine: FlutterEngine) {
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                // The picker is a view the app draws: nothing to open.
                "open", "close" -> result.success(null)
                else -> result.notImplemented()
            }
        }
        engine.platformViewsController.registry.registerViewFactory(VIEW, Factory(channel))
    }

    private class Factory(private val channel: MethodChannel) :
        PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
            Picker(context, channel, args as? Map<*, *>)
    }

    private class Picker(context: Context, channel: MethodChannel, args: Map<*, *>?) :
        PlatformView {
        private val picker: EmojiPickerView

        init {
            val ground = (args?.get("ground") as? Number)?.toInt()
            val config = Configuration(context.resources.configuration)
            if (ground != null) {
                config.uiMode =
                    (config.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
                        (if (isDark(ground)) Configuration.UI_MODE_NIGHT_YES
                        else Configuration.UI_MODE_NIGHT_NO)
            }
            val themed = ContextThemeWrapper(
                context.createConfigurationContext(config),
                R.style.EmojiPicker,
            )
            picker = EmojiPickerView(themed)
            ground?.let { picker.setBackgroundColor(it) }
            picker.setOnEmojiPickedListener { item ->
                channel.invokeMethod("text", mapOf("text" to item.emoji))
            }
        }

        override fun getView(): View = picker

        override fun dispose() {}

        /** Whether a ground colour is a dark one, by how bright it reads. */
        private fun isDark(color: Int): Boolean {
            val bright =
                0.299 * Color.red(color) + 0.587 * Color.green(color) + 0.114 * Color.blue(color)
            return bright < 128
        }
    }
}
