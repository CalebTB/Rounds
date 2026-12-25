package com.calebbyers.rounds

import android.app.ActivityManager
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Process
import android.os.SystemClock
import android.util.Log
import com.it_nomads.fluttersecurestorage.FlutterSecureStorage
import com.it_nomads.fluttersecurestorage.FlutterSecureStorageConfig
import com.it_nomads.fluttersecurestorage.SecurePreferencesCallback
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread
import org.json.JSONArray
import org.json.JSONObject

/**
 * act-0, the phone test (throwaway, never merged): a button on a
 * notification saves an answer while Rounds stays closed. The button's
 * PendingIntent goes to [Act0Receiver], a broadcast receiver, not to the
 * activity, so nothing comes to the front. The receiver reads the session
 * flutter_secure_storage keeps, refreshes it if it has run out, and writes
 * the person's own row in `rsvps`, all in Kotlin with no Flutter engine.
 */
object Act0 {
    const val ANSWER = "com.calebbyers.rounds.ACT0_ANSWER"
    const val POST = "com.calebbyers.rounds.ACT0_POST"
    private const val CHANNEL = "act0"
    private const val TEST_ID = 9100
    private val labels = mapOf("going" to "Going", "maybe" to "Maybe")

    @Volatile var activityEverCreated = false

    private fun prefs(context: Context) =
        context.getSharedPreferences("act0", Context.MODE_PRIVATE)

    fun arm(context: Context, url: String, key: String, sessionKey: String) {
        prefs(context).edit().putString("url", url).putString("key", key)
            .putString("sessionKey", sessionKey).apply()
        log(context, JSONObject().put("what", "dart-arm"))
        thread {
            Thread.sleep(3000) // let the app's own start refresh the session first
            postTest(context)
        }
    }

    /** Finds the next plan and puts up the test notification. */
    fun postTest(context: Context) {
        try {
            val config = Config.read(context)
            val session = freshSession(context, config)
            val target = nextPlan(config, session)
            showTest(context, target)
            log(context, JSONObject().put("what", "posted").put("event", target.eventId)
                .put("offers", target.answer))
        } catch (e: Exception) {
            log(context, JSONObject().put("what", "post-failed").put("error", e.toString()))
            show(context, TEST_ID + 2, "Test couldn't be set up", e.message ?: e.toString(), null)
        }
    }

    fun answer(context: Context, intent: Intent) {
        val eventId = intent.getStringExtra("event_id") ?: return
        val answer = intent.getStringExtra("answer") ?: return
        if (answer !in labels) return
        val title = intent.getStringExtra("event_title") ?: "the plan"
        val state = ActivityManager.RunningAppProcessInfo()
        ActivityManager.getMyMemoryState(state)
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        val record = JSONObject()
            .put("what", "button").put("event", eventId).put("answer", answer)
            .put("importance", state.importance)
            .put("activityEverCreated", activityEverCreated)
            .put("processAgeSec",
                (SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime()) / 100 / 10.0)
            .put("deviceLocked", keyguard.isDeviceLocked)
            .put("keyguardUp", keyguard.isKeyguardLocked)
        val started = SystemClock.elapsedRealtime()
        try {
            val config = Config.read(context)
            val before = readSession(context, config)
            val session = freshSession(context, config)
            record.put("refreshed", session.getString("access_token") != before.getString("access_token"))
            val userId = session.getJSONObject("user").getString("id")
            val body = JSONObject().put("event_id", eventId).put("user_id", userId)
                .put("response", answer)
            val rows = JSONArray(
                send(config, "POST", "/rest/v1/rsvps?on_conflict=event_id,user_id",
                    body.toString(), session.getString("access_token"),
                    "resolution=merge-duplicates,return=representation"))
            record.put("ok", true).put("updatedAt", rows.getJSONObject(0).optString("updated_at"))
            show(context, TEST_ID + 1, "Saved: ${labels[answer]} to $title",
                "Sent by the button. Rounds stayed closed.", null)
            showTest(context, Target(eventId, title, if (answer == "going") "maybe" else "going"))
        } catch (e: Exception) {
            record.put("ok", false).put("error", e.toString())
            show(context, TEST_ID + 1, "That didn't go through", e.message ?: e.toString(), null)
        }
        record.put("ms", SystemClock.elapsedRealtime() - started)
        log(context, record)
    }

    // The test notifications

    private data class Target(val eventId: String, val title: String, val answer: String)

    private fun showTest(context: Context, target: Target) {
        val intent = Intent(context, Act0Receiver::class.java).setAction(ANSWER)
            .putExtra("event_id", target.eventId).putExtra("event_title", target.title)
            .putExtra("answer", target.answer)
        val pending = PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val action = Notification.Action.Builder(0, labels[target.answer], pending).build()
        show(context, TEST_ID, "Test: ${target.title}",
            "Press ${labels[target.answer]}. Don't open Rounds.", action)
    }

    private fun show(context: Context, id: Int, title: String, text: String, action: Notification.Action?) {
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "act-0 test", NotificationManager.IMPORTANCE_HIGH))
        val builder = Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title).setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
        if (action != null) builder.addAction(action)
        manager.notify(id, builder.build())
    }

    // The server

    private class Config(val url: String, val key: String, val sessionKey: String) {
        companion object {
            fun read(context: Context): Config {
                val p = prefs(context)
                return Config(
                    p.getString("url", null) ?: error("Rounds hasn't been opened since this build went on"),
                    p.getString("key", null) ?: error("no key"),
                    p.getString("sessionKey", null) ?: error("no session key"))
            }
        }
    }

    private fun freshSession(context: Context, config: Config): JSONObject {
        val kept = readSession(context, config)
        if (kept.optDouble("expires_at", 0.0) > System.currentTimeMillis() / 1000.0 + 60) return kept
        val fresh = send(config, "POST", "/auth/v1/token?grant_type=refresh_token",
            JSONObject().put("refresh_token", kept.getString("refresh_token")).toString(), null, null)
        storage<Void>(context) { s, done -> s.write(s.addPrefixToKey(config.sessionKey), fresh, done) }
        return JSONObject(fresh)
    }

    private fun nextPlan(config: Config, session: JSONObject): Target {
        val now = URLEncoder.encode(Instant.now().toString(), "UTF-8")
        val rows = JSONArray(send(config, "GET",
            "/rest/v1/events?select=id,title,rsvps(user_id,response)&status=eq.scheduled" +
                "&ends_at=gt.$now&order=ends_at.asc&limit=1",
            null, session.getString("access_token"), null))
        if (rows.length() == 0) error("no coming plan to answer")
        val plan = rows.getJSONObject(0)
        val me = session.getJSONObject("user").getString("id")
        val answers = plan.optJSONArray("rsvps") ?: JSONArray()
        var mine: String? = null
        for (i in 0 until answers.length()) {
            val a = answers.getJSONObject(i)
            if (a.getString("user_id") == me) mine = a.getString("response")
        }
        return Target(plan.getString("id"), plan.getString("title"),
            if (mine == "going") "maybe" else "going")
    }

    private fun send(config: Config, method: String, path: String, body: String?,
                     bearer: String?, prefer: String?): String {
        val connection = URL(config.url + path).openConnection() as HttpURLConnection
        connection.requestMethod = method
        connection.connectTimeout = 8000
        connection.readTimeout = 8000
        connection.setRequestProperty("apikey", config.key)
        connection.setRequestProperty("Content-Type", "application/json")
        if (bearer != null) connection.setRequestProperty("Authorization", "Bearer $bearer")
        if (prefer != null) connection.setRequestProperty("Prefer", prefer)
        if (body != null) {
            connection.doOutput = true
            connection.outputStream.use { it.write(body.toByteArray()) }
        }
        val code = connection.responseCode
        val text = (if (code in 200..299) connection.inputStream else connection.errorStream)
            ?.bufferedReader()?.readText() ?: ""
        if (code !in 200..299) error("the server said $code: ${text.take(160)}")
        return text
    }

    // The session, as flutter_secure_storage keeps it (its default options)

    private val storageOptions = hashMapOf<String, Any>(
        "resetOnError" to "true",
        "migrateOnAlgorithmChange" to "true",
        "migrateWithBackup" to "false",
        "enforceBiometrics" to "false",
        "requireBiometricsPerOperation" to "false",
        "keyCipherAlgorithm" to "RSA_ECB_OAEPwithSHA_256andMGF1Padding",
        "storageCipherAlgorithm" to "AES_GCM_NoPadding",
        "biometricType" to "biometricOrDeviceCredential",
        "requireBiometricConfirmation" to "true",
        "preferencesKeyPrefix" to "",
        "storageNamespace" to "",
        "biometricPromptTitle" to "Authenticate to access",
        "biometricPromptSubtitle" to "Use biometrics or device credentials",
        "biometricPromptNegativeButton" to "Cancel",
    )

    private class Done<T> : SecurePreferencesCallback<T> {
        val latch = CountDownLatch(1)
        var value: T? = null
        var failure: Exception? = null
        override fun onSuccess(result: T) { value = result; latch.countDown() }
        override fun onError(e: Exception) { failure = e; latch.countDown() }
        fun await(): T? {
            if (!latch.await(8, TimeUnit.SECONDS)) error("secure storage timed out")
            failure?.let { throw it }
            return value
        }
    }

    private fun <T> storage(context: Context, use: (FlutterSecureStorage, Done<T>) -> Unit): T? {
        val store = FlutterSecureStorage(context.applicationContext)
        val ready = Done<Void>()
        store.initialize(FlutterSecureStorageConfig(storageOptions), ready)
        ready.await()
        val done = Done<T>()
        use(store, done)
        return done.await()
    }

    private fun readSession(context: Context, config: Config): JSONObject {
        val kept = storage<String>(context) { s, done -> s.read(s.addPrefixToKey(config.sessionKey), done) }
            ?: error("nobody is signed in")
        return JSONObject(kept)
    }

    fun log(context: Context, record: JSONObject) {
        record.put("at", Instant.now().toString())
        Log.i("act0", record.toString())
        synchronized(this) {
            File(context.filesDir, "act0-log.jsonl").appendText(record.toString() + "\n")
        }
    }
}

/** Gets the button's tap, with no activity. Not exported: only the app's
 *  own PendingIntent reaches it. */
class Act0Receiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Act0.ANSWER) return
        val pending = goAsync()
        thread {
            try {
                Act0.answer(context.applicationContext, intent)
            } finally {
                pending.finish()
            }
        }
    }
}

/** Stands in for a push arriving: adb asks for a test notification. In the
 *  debug manifest only, and only for callers holding DUMP, as adb does. */
class Act0PostReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Act0.POST) return
        val pending = goAsync()
        thread {
            try {
                Act0.postTest(context.applicationContext)
            } finally {
                pending.finish()
            }
        }
    }
}
