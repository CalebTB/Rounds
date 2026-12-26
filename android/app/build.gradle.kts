import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The upload key for Google Play (Sprint 17.5), read from android/key.properties,
// which is git-ignored, as is the key file it names. Its four lines:
//   storeFile=/absolute/path/to/rounds-upload.jks
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
// With no file, a release build is signed with the debug key and Gradle warns, so a
// fresh clone still builds. Google re-signs what Play gets with its own key
// (Play App Signing); this one only proves an upload came from Caleb.
val uploadKeyFile = rootProject.file("key.properties")
val uploadKey = Properties().apply {
    if (uploadKeyFile.exists()) uploadKeyFile.inputStream().use { load(it) }
}

// Answering from a notification (act-1) is Kotlin with no Flutter engine, so
// it can't read the app's Dart settings. It gets the server's address and
// publishable key from the same place the app does: the settings file a
// build names with --dart-define-from-file, which Flutter hands to Gradle as
// `dart-defines`, each `NAME=value` in base64 with commas between. They go
// into BuildConfig below, so there is nothing new to fill in. Neither is a
// secret: both ship inside the app's Dart code already.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?).orEmpty()
        .split(",")
        .filter { it.isNotEmpty() }
        .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        .filter { "=" in it }
        .associate { it.substringBefore("=") to it.substringAfter("=") }
val answerSettings = listOf("SUPABASE_URL", "SUPABASE_PUBLISHABLE_KEY")
val missingAnswerSettings = answerSettings.filter { dartDefines[it].isNullOrEmpty() }

/** [value] as Java source for a string. */
fun javaString(value: String): String =
    "\"" + value.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

android {
    namespace = "com.calebbyers.rounds"
    // permission_handler (Sprint 6, Allow notifications) compiles against
    // Android 17's APIs, one past Flutter 3.50's template. The compile SDK
    // moves for that alone; targetSdk is set below for Google Play.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // BuildConfig carries the two settings above to the Kotlin code.
    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        // The same id as iPhone's bundle id (Caleb, Dec 2). It never changes
        // once the app is on Google Play.
        applicationId = "com.calebbyers.rounds"
        minSdk = flutter.minSdkVersion
        // Google Play takes new apps and updates only when they target
        // Android 16 (API 36) or later, from Aug 31, 2026 (Sprint 17.5).
        targetSdk = maxOf(flutter.targetSdkVersion, 36)
        // From pubspec.yaml's version: the name before the +, the code after.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        answerSettings.forEach { name ->
            buildConfigField("String", name, javaString(dartDefines[name].orEmpty()))
        }
    }

    signingConfigs {
        if (uploadKeyFile.exists()) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (uploadKeyFile.exists()) {
                signingConfigs.getByName("upload")
            } else {
                logger.warn(
                    "Rounds: no android/key.properties, so release builds are " +
                        "signed with the debug key. Google Play won't take them.",
                )
                signingConfigs.getByName("debug")
            }
        }
    }
}

// A build for a phone fails without the two settings: its notification
// buttons could never reach the server. A debug build still builds without
// them, as CI's does with no settings file, and a press there says it didn't
// go through.
tasks.matching { it.name == "preReleaseBuild" || it.name == "preProfileBuild" }.configureEach {
    val missing = missingAnswerSettings
    doFirst {
        if (missing.isNotEmpty()) {
            throw GradleException(
                "Rounds: ${missing.joinToString(" and ")} missing. Build with " +
                    "--dart-define-from-file and the settings file the app runs with.",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// The tests of answering from a notification (src/test), which run on this
// computer with no phone: ./gradlew :app:testDebugUnitTest. org.json stands
// in for Android's own, which a plain test can't call.
dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20250517")
}
