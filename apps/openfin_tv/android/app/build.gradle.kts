plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.openfin.openfin_tv"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.openfin.openfin_tv"
        // Target Android TV / Google TV / Amazon Fire TV (Fire OS 7+ / API 28+).
        minSdk = 28
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signing with debug keys for local sideloading (`adb install`) until
            // production store distribution signing is configured.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    lint {
        // Avoid AGP lintVitalAnalyzeRelease JDK 17 vs JDK 21 List.removeLast()
        // crash inside third-party plugin subprojects (webview_flutter_android).
        checkReleaseBuilds = false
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
