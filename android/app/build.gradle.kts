import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/** Loads android/<name> if it exists (these files hold private config). */
fun loadProperties(name: String): Properties? {
    val file = rootProject.file(name)
    if (!file.exists()) return null
    return Properties().apply { file.inputStream().use { load(it) } }
}

// Upload key for Play Store builds (never commit key.properties or the .jks).
val keystoreProperties = loadProperties("key.properties")

// AdMob app ID. Falls back to Google's test app ID so builds without
// admob.properties still start (a missing ID crashes the ads SDK).
val admobAppId = loadProperties("admob.properties")?.getProperty("admob.appId")
    ?: "ca-app-pub-3940256099942544~3347511713".also {
        logger.warn("android/admob.properties not found: using the AdMob TEST app ID.")
    }

android {
    namespace = "com.karavyasolutions.blockblastclassicpuzzle"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.karavyasolutions.blockblastclassicpuzzle"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (keystoreProperties != null) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                // Relative to android/, where the keystore is created.
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    lint {
        // Android lint crashes analysing webview_flutter_android (pulled in by
        // google_mobile_ads): a known lint bug, not an issue in this app.
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            // Extra R8 keep rules (see the file for why).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Signed with the upload key when android/key.properties exists;
            // otherwise with the debug key (fine for local testing, NOT for
            // the Play Store).
            signingConfig = if (keystoreProperties != null) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("android/key.properties not found: release is signed with the DEBUG key.")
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
