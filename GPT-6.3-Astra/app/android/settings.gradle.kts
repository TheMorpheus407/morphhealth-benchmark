pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    // The Nix SDK is immutable. Compile its Gradle included build in this
    // project's own cache so Kotlin can write incremental build metadata.
    val tools = file("$flutterSdkPath/packages/flutter_tools/gradle")
    val localTools = file(".gradle/mh-flutter-tools")
    if (!tools.canWrite()) {
        val marker = localTools.resolve(".source")
        if (!marker.exists() || marker.readText() != tools.path) {
            localTools.deleteRecursively()
            localTools.mkdirs()
            listOf("src", "build.gradle.kts", "settings.gradle.kts").forEach {
                tools.resolve(it).copyRecursively(localTools.resolve(it))
            }
            marker.writeText(tools.path)
        }
        includeBuild(localTools.path)
    } else {
        includeBuild(tools.path)
    }

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
