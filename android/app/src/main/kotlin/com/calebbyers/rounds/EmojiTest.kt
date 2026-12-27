package com.calebbyers.rounds

import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.SystemClock
import android.view.ContextThemeWrapper
import android.view.View
import androidx.emoji2.emojipicker.EmojiPickerView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * The emoji test (limits-1 Part T): Google's emoji picker
 * (`androidx.emoji2:emoji2-emojipicker`) as a view a Flutter screen can
 * draw. Throwaway: nothing here ships and its branch is never merged. The
 * screen is `tool/emoji_test/emoji_test_screen.dart`.
 *
 * The picker is made light or dark as the screen asks (`dark`), on the
 * ground colour it sends (`ground`), so it follows the app's own choice
 * and not only the phone's. Each emoji picked is passed to the screen as
 * the picker gives it.
 */
object EmojiTest {
    private const val CHANNEL = "rounds/emoji_test"
    private const val VIEW = "rounds/emoji_test_picker"

    fun register(engine: FlutterEngine) {
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> result.success(
                    mapOf(
                        "phone" to "${Build.MANUFACTURER} ${Build.MODEL}",
                        "system" to "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
                    ),
                )
                // The picker is a view the screen draws: nothing to open.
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
            val made = SystemClock.uptimeMillis()
            val dark = args?.get("dark") == true
            val config = Configuration(context.resources.configuration)
            config.uiMode =
                (config.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
                    (if (dark) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO)
            val themed = ContextThemeWrapper(
                context.createConfigurationContext(config),
                R.style.EmojiTestPicker,
            )
            picker = EmojiPickerView(themed)
            (args?.get("ground") as? Number)?.let { picker.setBackgroundColor(it.toInt()) }
            picker.setOnEmojiPickedListener { item ->
                channel.invokeMethod(
                    "text",
                    mapOf("text" to item.emoji, "variants" to item.variants.size),
                )
            }
            picker.post {
                channel.invokeMethod(
                    "picker",
                    mapOf("ms" to (SystemClock.uptimeMillis() - made).toInt()),
                )
            }
        }

        override fun getView(): View = picker

        override fun dispose() {}
    }
}
