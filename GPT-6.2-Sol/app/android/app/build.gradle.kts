plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "de.themorpheus.morphhealth.local"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "de.themorpheus.morphhealth.local"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val workspaceKey = rootProject.file("../../.local/morphhealth-release.p12")
    if (workspaceKey.isFile) {
        signingConfigs.create("workspaceRelease") {
            storeFile = workspaceKey
            storePassword = "public-test-only"
            keyAlias = "morphhealth"
            keyPassword = "public-test-only"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("workspaceRelease")
        }
    }
}

flutter {
    source = "../.."
}
