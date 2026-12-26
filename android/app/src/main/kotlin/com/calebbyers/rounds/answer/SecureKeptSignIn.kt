package com.calebbyers.rounds.answer

import android.content.Context
import com.it_nomads.fluttersecurestorage.FlutterSecureStorage
import com.it_nomads.fluttersecurestorage.FlutterSecureStorageConfig
import com.it_nomads.fluttersecurestorage.SecurePreferencesCallback
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * [KeptSignIn] where the app keeps it (`KeychainSecureValues`): read and
 * written through `flutter_secure_storage`'s own class, so nothing about
 * how it is encrypted is copied here. Tried in `act-0`, with the app closed
 * and a sign-in that had run out.
 *
 * Call it off the main thread: it waits for the storage.
 */
internal class SecureKeptSignIn(
    context: Context,
    private val sessionKey: String,
    private val waitMillis: Long = AnswerTiming.GIVE_UP_AFTER_MILLIS,
) : KeptSignIn {
    private val storage = FlutterSecureStorage(context.applicationContext)
    private var ready = false

    override fun read(): String? =
        with<String> { done -> storage.read(storage.addPrefixToKey(sessionKey), done) }

    override fun write(session: String) {
        with<Void> { done -> storage.write(storage.addPrefixToKey(sessionKey), session, done) }
    }

    private fun <T> with(use: (Done<T>) -> Unit): T? {
        if (!ready) {
            val started = Done<Void>()
            storage.initialize(FlutterSecureStorageConfig(options), started)
            started.await(waitMillis)
            ready = true
        }
        val done = Done<T>()
        use(done)
        return done.await(waitMillis)
    }

    private class Done<T> : SecurePreferencesCallback<T> {
        private val latch = CountDownLatch(1)
        private var value: T? = null
        private var failure: Exception? = null

        override fun onSuccess(result: T) {
            value = result
            latch.countDown()
        }

        override fun onError(e: Exception) {
            failure = e
            latch.countDown()
        }

        fun await(waitMillis: Long): T? {
            check(latch.await(waitMillis, TimeUnit.MILLISECONDS)) { "secure storage timed out" }
            failure?.let { throw it }
            return value
        }
    }

    private companion object {
        /**
         * The options the app's `FlutterSecureStorage()` sends
         * (`AndroidOptions.toMap`, its defaults), so this opens the same
         * storage with the same ciphers. One differs on purpose:
         * `resetOnError` is off. With it on, the package deletes what it
         * can't read, and a press on a notification must never be what
         * signs someone out.
         */
        val options: Map<String, Any> = mapOf(
            "resetOnError" to "false",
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
    }
}
