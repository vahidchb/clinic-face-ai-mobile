pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        // mavenLocal first: on a developer machine it is usually empty
        // (harmless), but it lets a pre-populated local repo satisfy the
        // build without network access. The other repos are the fallbacks.
        mavenLocal()
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.9.1" apply false
    // Pinned to 2.0.21 (not the template's 2.1.0): KGP 2.1.0+ calls
    // StartParameterInternal.getIsolatedProjects() returning
    // BuildOption$Value, which does not exist in Gradle 8.12 — it
    // crashes every build with NoSuchMethodError. 2.0.21 is safe.
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
}

include(":app")
