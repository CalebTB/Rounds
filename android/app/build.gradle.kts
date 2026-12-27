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

    defaultConfig {
        // The same id as iPhone's bundle id (Caleb, Dec 2). It never changes
        // once the app is on Google Play.
        // limits-1 Part T, the emoji test: its own id, so it installs
        // beside Rounds and never replaces it. This branch is never merged.
        applicationId = "com.calebbyers.rounds.emojitest"
        minSdk = flutter.minSdkVersion
        // Google Play takes new apps and updates only when they target
        // Android 16 (API 36) or later, from Aug 31, 2026 (Sprint 17.5).
        targetSdk = maxOf(flutter.targetSdkVersion, 36)
        // From pubspec.yaml's version: the name before the +, the code after.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // limits-1 Part T, the emoji test: Google's emoji picker (Caleb's yes
    // to adding it, Dec 27, amendment 1 of the limits and search plan).
    implementation("androidx.emoji2:emoji2-emojipicker:1.7.0")
}
